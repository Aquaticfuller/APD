
module id_stage 
import riscv_pkg::*;
import apd_pkg::*;
#(
)(
    input  logic                clk_i,
    input  logic                rst_ni,
    input  logic                flush_i,
    
    // from IF
    input  inst_f2d_t           inst_entry_f2d_i,
    output logic                inst_entry_d2f_ready_o,
    // to ISSUE
    output inst_id2is_t         issue_entry_id2issue_o,
    output logic                id2is_valid_o, // enable when it is a data that want to push into the fifo
    input  logic                issue_entry_id2issue_ready_i,

    // from CSR
    input  riscv_pkg::priv_lvl_t priv_lvl_i,
    input  irq_ctrl_t            irq_ctrl_i,
    input  logic                 tvm_i,

    // to control for bp flush fetch
    output logic                 bp_flush_o,
    output logic [riscv_pkg::VLEN-1:0] bp_addr_o,
    
    // From ROB to push and pop RAS
    input rob2ras_commit_t                  rob2ras_commit_i,
    // From ROB, for branch mispredict // for PAg
    input  bp_resolve_t                     resolved_branch_i
);
    logic [apd_pkg::ISSUE_NUM-1:0][31:0]    inst_c2i; // instruction compressed inst to I inst
    logic [apd_pkg::ISSUE_NUM-1:0]          is_illegal_c2i;
    
    scoreboard_entry_t [apd_pkg::ISSUE_NUM-1:0] inst_decoded, inst_bp_solved;
    logic              [apd_pkg::ISSUE_NUM-1:0] is_control_flow_inst;

    logic           update_en; // enable if this cycle has at least 1 valid inst, and this stage registers have space to store it
    
    // ---------------
    // 1. rvc -> rvi
    // ---------------
    genvar i;
    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            decoder_compressed decoder_compressed_u (
                .instr_i            ( inst_entry_f2d_i.issue_inst[i].inst       ),
                .instr_o            ( inst_c2i[i]                               ),
                .is_illegal_instr_o ( is_illegal_c2i[i]                         )
            );
        end
    endgenerate
    // ---------------
    // 2. rvi decoder
    // ---------------
    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            decoder decoder_u (
                .pc_i               ( inst_entry_f2d_i.issue_inst[i].addr       ),
                .is_compressed_i    ( inst_entry_f2d_i.issue_inst[i].is_rvc     ),
                .compressed_instr_i ( inst_entry_f2d_i.issue_inst[i].inst[15:0] ),
                .is_illegal_i       ( is_illegal_c2i[i]                         ),
                .instruction_i      ( inst_c2i[i]                               ),
                .branch_predict_i   ( inst_entry_f2d_i.issue_inst[i].bp         ), // TODO
                .ex_i               ( inst_entry_f2d_i.issue_inst[i].ex         ), // TODO
                .irq_i              ( '0                                        ), // TODO
                .irq_ctrl_i         ( irq_ctrl_i                                ), 
                .priv_lvl_i         ( priv_lvl_i                                ), 
                .debug_mode_i       ( '0                                        ), // TODO
                .tvm_i              ( tvm_i                                     ), // trap vm TODO
                .tw_i               ( '0                                        ), // WFI TODO
                .tsr_i              ( '0                                        ), // TODO
                .instruction_o      ( inst_decoded[i]                           ),
                .is_control_flow_instr_o ( is_control_flow_inst[i]              ) // enable when have: branch, jal, jalr
            );
        end
    endgenerate
    
    // ------------------------
    // branch predictor chooser
    // ------------------------
    bpc_update_t        bpc_update;
    logic [BHT_NUM-1:0] choose_bht;
    bpc_prediction_t [ISSUE_NUM-1:0] bpc_predict;
    assign bpc_update = bpc_update_t'{
        valid       : rob2ras_commit_i.valid && rob2ras_commit_i.is_ret,
        pc          : rob2ras_commit_i.pc,
        mis_predict : rob2ras_commit_i.mis_predict,
        use_ras     : rob2ras_commit_i.use_ras
    };
    
    bp_chooser #(
        .NR_ENTRIES(32)
    ) bp_chooser_u
    (
        // ras / btb
        .clk_i              ( clk_i             ),
        .rst_ni             ( rst_ni            ),
        .bp_flush_i         ( '0                ),
        .vpc_i              ( { inst_entry_f2d_i.issue_inst[1].addr, 
                                inst_entry_f2d_i.issue_inst[0].addr } ),
        .bpc_update_i       ( bpc_update        ),

        .is_ret             ( rob2ras_commit_i.valid && rob2ras_commit_i.is_ret ),
        .is_call            ( rob2ras_commit_i.valid && rob2ras_commit_i.is_call),

        .bpc_prediction_o   ( bpc_predict       ),
        
        // bht: gag/pag
        .resolved_branch_i  ( resolved_branch_i ),
        .choose_bht_o       ( choose_bht        )
    );

    // ---------------
    // branch predictor frontend solve unit
    //----------------
    bp_rob_t [ISSUE_NUM-1:0] bp_id_solve;
    ras_t                    ras_prediction_commit, ras_prediction_id;
    logic    [ISSUE_NUM-1:0] bp_flush;
    logic    [ISSUE_NUM-1:0] bp_flushed_at_if;
    logic    [ISSUE_NUM-1:0][riscv_pkg::VLEN-1:0] bp_addr;
    logic    [ISSUE_NUM-1:0] is_call_id, is_ret_id, is_jal_id;
    bht_prediction_t [apd_pkg::ISSUE_NUM-1:0]  pag_predict;
    bp_at_if_perf_counter_t [ISSUE_NUM-1:0] bp_at_if_perf;
    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            bp_unit bp_unit_u
            (
                .instr_valid_i  ( inst_entry_f2d_i.issue_inst[i].valid),
                .bp_decoder_i   ( inst_decoded[i].bp                ),
                .bp_fetch_i     ( inst_entry_f2d_i.issue_inst[i].bp ),
                .bpc_predict_i  ( bpc_predict[i]                    ),
                .pag_predict_i  ( pag_predict[i]                    ),
                .choose_bht_i   ( choose_bht                        ),
                .bp_performed_at_if_i ( inst_entry_f2d_i.issue_inst[i].bp_performed ),
                .bp_performed_at_if_error_i ( inst_entry_f2d_i.issue_inst[i].error_found_at_if ),

                .ras_i          ( {ras_prediction_id, ras_prediction_commit} ),
                .rs1_i          ( inst_decoded[i].rs1               ),
                .rd_i           ( inst_decoded[i].rd                ),

                .pc_i           ( inst_decoded[i].pc                ),
                .imm_i          ( inst_decoded[i].result            ),
                .rvc_en_i       ( inst_decoded[i].is_compressed     ),

                .bp_o           ( bp_id_solve[i]                    ),
                .bp_flush_o     ( bp_flush[i]                       ),
                .bp_flushed_at_if_o ( bp_flushed_at_if[i]           ),
                .bp_addr_o      ( bp_addr[i]                        ),

                .is_call_o      ( is_call_id[i]                     ),
                .is_ret_o       ( is_ret_id[i]                      ),
                .is_jal_o       ( is_jal_id[i]                      ),

                .bp_at_if_perf_o ( bp_at_if_perf[i]                 )
            );
        end
    endgenerate

    xlen_t [ISSUE_NUM-1:0] bp_at_if_same_as_bp_at_id, bp_at_if_diff_with_bp_at_id, bp_at_if_extra_cycle;
    generate
        for(i = 0; i < ISSUE_NUM; i++) begin
            always_ff @( posedge clk_i or negedge rst_ni ) begin
                if(!rst_ni) begin
                    bp_at_if_same_as_bp_at_id[i]    <= '0;
                    bp_at_if_diff_with_bp_at_id[i]  <= '0;
                    bp_at_if_extra_cycle[i]         <= '0;
                end else if(issue_entry_d.issue_inst[i].valid && update_en) begin
                    if(bp_at_if_perf[i].bp_at_if_same_as_bp_at_id) 
                        bp_at_if_same_as_bp_at_id[i] <= bp_at_if_same_as_bp_at_id + 1;
                    if(bp_at_if_perf[i].bp_at_if_diff_with_bp_at_id) 
                        bp_at_if_diff_with_bp_at_id[i] <= bp_at_if_diff_with_bp_at_id + 1;
                    if(bp_at_if_perf[i].bp_at_if_extra_cycle) 
                        bp_at_if_extra_cycle[i] <= bp_at_if_extra_cycle + 1;
                end
            end
        end
    endgenerate
        
    final begin
      for(int i = 0; i < ISSUE_NUM; i++) begin
        $display("for issue %d", i);
        $display("bp_at_if_same_as_bp_at_id     = %d", bp_at_if_same_as_bp_at_id[i]);
        $display("bp_at_if_diff_with_bp_at_id   = %d", bp_at_if_diff_with_bp_at_id[i]);
        $display("bp_at_if_extra_cycle          = %d", bp_at_if_extra_cycle[i]);
      end
    end

    assign bp_flush_o   = (bp_flush[0] || (bp_flush[1] && (!bp_flushed_at_if[0] || is_jal_id[1])) ) && update_en;
    assign bp_addr_o    = bp_flush[0] ? bp_addr[0] : bp_addr[1];

    // --------------------
    // PAg bht
    // --------------------
    // branch history table - PAg:  Per address history reg, global history table, 2 bit saturation counter
    bht_update_t bht_update;
    assign bht_update = bht_update_t'{
        valid           :   resolved_branch_i.valid,
                        //  && (resolved_branch_i.cf_type inside { Branch }),
        pc              : resolved_branch_i.pc,
        taken           : resolved_branch_i.is_taken
    };
    bht_2bit_pag #(
        .PA_ENTRIES (  1024   ),
        .GH_ENTRIES (  4096   )
    ) bht_2bit_pag_u
    (
        .clk_i              ( clk_i            ),
        .rst_ni             ( rst_ni           ),
        .bht_flush_i        ( 1'b0             ),
        .vpc_i              ( {inst_decoded[1].pc, inst_decoded[0].pc} ),
        .bht_update_i       ( bht_update        ),

        .bht_prediction_o   ( pag_predict       )
    );

    // --------------------
    // RAS
    // --------------------
    logic push_ras_commit, pop_ras_commit;
    assign push_ras_commit =  rob2ras_commit_i.valid && rob2ras_commit_i.is_call;
    assign pop_ras_commit  =  rob2ras_commit_i.valid && rob2ras_commit_i.is_ret
                    && rob2ras_commit_i.target_address == ras_prediction_commit.ra;
    ras #(
        .DEPTH  (apd_pkg::ApdDefaultConfig.RASDepth)
    ) ras_commit_u (
        .clk_i            ( clk_i            ),
        .rst_ni           ( rst_ni           ),
        .ras_flush_i      ( 1'b0             ), // TODO, recently no bp_flush needed
        .push_i           ( push_ras_commit  ),
        .pop_i            ( pop_ras_commit   ),
        .data_i           ( rob2ras_commit_i.target_address ),
        .data_o           ( ras_prediction_commit )
    );

    logic push_ras_id, pop_ras_id;
    logic [riscv_pkg::VLEN-1:0] push_addr_id; 
    assign push_ras_id  = (inst_entry_f2d_i.issue_inst[1].valid && is_call_id[1] && inst_entry_f2d_i.issue_inst[1].bp.btb_valid)
                        ||(inst_entry_f2d_i.issue_inst[0].valid && is_call_id[0] && inst_entry_f2d_i.issue_inst[0].bp.btb_valid);
    assign pop_ras_id   = (inst_entry_f2d_i.issue_inst[1].valid && is_ret_id[1])
                        ||(inst_entry_f2d_i.issue_inst[0].valid && is_ret_id[0]);
    assign push_addr_id = (inst_entry_f2d_i.issue_inst[1].valid && is_call_id[1] && inst_entry_f2d_i.issue_inst[1].bp.btb_valid) 
                        ? inst_entry_f2d_i.issue_inst[1].bp.predict_address : inst_entry_f2d_i.issue_inst[0].bp.predict_address;
    ras #(
        .DEPTH  (apd_pkg::ApdDefaultConfig.RASDepth)
    ) ras_id_u (
        .clk_i            ( clk_i            ),
        .rst_ni           ( rst_ni           ),
        .ras_flush_i      ( flush_i          ), // TODO, recently no bp_flush needed
        .push_i           ( push_ras_id      ),
        .pop_i            ( pop_ras_id       ),
        .data_i           ( push_addr_id     ),
        .data_o           ( ras_prediction_id   )
    );

    // ---------------
    // Pipeline register
    // ---------------
    inst_id2is_t    issue_entry_d, issue_entry_q;
    logic           push_done_d, push_done_q;
    
    assign update_en                = inst_entry_f2d_i.issue_inst[0].valid && issue_entry_id2issue_ready_i;
    assign inst_entry_d2f_ready_o   = update_en && !flush_i;

    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            always_comb begin : inst_bp_solved_comb
                inst_bp_solved[i]       = inst_decoded[i];
                inst_bp_solved[i].bp    = bp_id_solve[i];
            end
        end
    endgenerate

    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            assign issue_entry_d.issue_inst[i].sbe              = update_en ? inst_bp_solved[i] : issue_entry_q.issue_inst[i].sbe;
            assign issue_entry_d.issue_inst[i].is_ctrl_flow     = update_en ? is_control_flow_inst[i] : issue_entry_q.issue_inst[i].is_ctrl_flow;
            if(i == 0) begin
                assign issue_entry_d.issue_inst[i].valid        = !flush_i && (update_en ? inst_entry_f2d_i.issue_inst[i].valid 
                                                                                         : issue_entry_q.issue_inst[i].valid);
            end else begin
                assign issue_entry_d.issue_inst[i].valid        = !flush_i && (update_en ? inst_entry_f2d_i.issue_inst[i].valid && (issue_entry_d.issue_inst[0].sbe.bp.cf inside { NoCF } || bp_flushed_at_if[0]) && !bp_flush[0] 
                                                                                         : issue_entry_q.issue_inst[i].valid);
            end
        end
    endgenerate
    
    always_ff @(posedge clk_i or negedge rst_ni) begin : issue_entry_q_update
       if(!rst_ni) begin
            issue_entry_q                <= '0;
       end else begin
            issue_entry_q               <= issue_entry_d;
       end
   end
   
   assign push_done_d = !update_en && ( push_done_q || (issue_entry_id2issue_ready_i && id2is_valid_o));
   
   always_ff @(posedge clk_i or negedge rst_ni) begin : push_done_q_update
       if(!rst_ni) begin
            push_done_q               <= '0;
       end else begin
            push_done_q               <= push_done_d;
       end
   end
   
   // ----------------------------------------------
   // FSM to ensure the pushed entries are latest
   // ----------------------------------------------
   enum {IDLE, BUSY} ib_state_d, ib_state_q; // state 0: idle, 1: fetching a line
   
   // --------------
   // Output
   // --------------
   assign issue_entry_id2issue_o    = issue_entry_q;
   
   // TODO, use the ready signal to ensure that the dual instructions can be put into both fifo at the same time
   assign id2is_valid_o             = issue_entry_q.issue_inst[0].valid && issue_entry_id2issue_ready_i && !push_done_q;
   
endmodule