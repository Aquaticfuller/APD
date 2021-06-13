
module frontend 
import riscv_pkg::*;
import apd_pkg::*; #(
    parameter apd_pkg::apd_cfg_t ApdCfg = apd_pkg::ApdDefaultConfig
) (
    input  logic                            clk_i,
    input  logic                            rst_ni,
    input  logic                            flush_i,
    input  logic [riscv_pkg::VLEN-1:0]      flush_pc_i, // TODO
    input  logic                            flush_bp_i,
    // global input
    input  logic [riscv_pkg::VLEN-1:0]      boot_addr_i,

    // To MMU
    output icache_req_f2mmu_t               f2mmu_o,
    input  icache_req_mmu2f_t               mmu2f_i,

    // Instruction Fetch
    output icache_req_f2ic_t                f2ic_o,
    input  icache_req_ic2f_t                ic2f_i,

    // To ID
    output inst_f2d_t                       inst_entry_f2d_o,
    input  logic                            inst_entry_d2f_ready_i,

    // From ROB, for branch mispredict
    input  bp_resolve_t                     resolved_branch_i
);

    logic                   ic_line_req;
    logic                   ib_ready;
    logic                   inst_wr;
    // -------------------
    // Next PC mux
    // -------------------
    // next PC (NPC) can come from (in order of precedence):
    // 0. Default assignment/replay instruction
    // 1. Branch Predict taken
    // 2. Control flow change request (misprediction flush)
    // 3. Return from environment call
    // 4. Exception/Interrupt
    logic npc_rst_en_q;
    // logic [riscv_pkg::VLEN-1:0] npc_d, npc_q;
    logic [riscv_pkg::VLEN-1:0] fetch_addr_d, fetch_addr_q; 

    // always_comb begin : npc_mux
    //     if(npc_rst_en_q) begin
    //         npc_d           = boot_addr_i;
    //     end else begin
    //         npc_d           = npc_q;
    //     end

    //     // if(if_ready)

    // end

    // bp performed at if
    logic [$clog2(INSTR_PER_FETCH):0]               bp_at_if_idx_plus1;
    logic [$clog2(INSTR_PER_FETCH)-1:0]             bp_at_if_idx;
    logic [$clog2(INSTR_PER_FETCH):0]               bp_at_if_idx_predict_line;
    ib_entry_bp_performed_t [INSTR_PER_FETCH-1:0]   bp_at_if;
    logic                                           bp_at_if_valid_comb;
    logic                                           bp_at_if_flush_pc_en;
    logic                                           bp_old_addr_d, bp_old_addr_q;
    logic [$clog2(ICACHE_LINE_WIDTH)-1:0]           bp_at_if_shift_d, bp_at_if_shift_q;
    assign bp_at_if_flush_pc_en = bp_at_if_valid_comb && !bp_old_addr_q && ic2f_i.valid
                                && (bp_at_if_idx_plus1 <= ENTRIESPERLINE) && !flush_i;
    
    always_comb begin : if_bp_comb
        bp_old_addr_d = 0;
        if(bp_at_if_flush_pc_en) begin // bp at if stage
            bp_old_addr_d = 1;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : if_bp_ff
        if(!rst_ni) begin
            bp_old_addr_q <= 0;
            bp_at_if_shift_q <= '0;
        end else begin
            if(flush_i) begin
                bp_old_addr_q <= 0;
                bp_at_if_shift_q <= '0;
            end else if (ic2f_i.valid) begin
                bp_old_addr_q <= bp_old_addr_d;
                bp_at_if_shift_q <= bp_at_if_shift_d;
            end
        end
    end


    logic if_ready;
    assign if_ready = ic2f_i.ready & ib_ready;
    assign inst_wr  = '1; // TODO 
    always_comb begin : fetch_addr
        if(npc_rst_en_q) begin
            fetch_addr_d    = boot_addr_i;
        end else begin
            fetch_addr_d    = fetch_addr_q;
            if(if_ready & f2ic_o.req) begin
                fetch_addr_d    = fetch_addr_d + apd_pkg::BYTE_PER_LINE; // pc + 64 for next cache line
            end

            if(bp_at_if_flush_pc_en) begin // bp at if stage
                fetch_addr_d  = bp_at_if[bp_at_if_idx].predict_address;
            end
        end
    end
    

    always_ff @(posedge clk_i or negedge rst_ni) begin : npc_mux_ff
        if(!rst_ni) begin
            npc_rst_en_q <= 1'b1;
            // npc_q        <= '0;
            fetch_addr_q <= boot_addr_i;
        end else begin
            if(flush_i) begin
                npc_rst_en_q <= 1'b0;
                // npc_q        <= flush_pc_i;
                fetch_addr_q <= flush_pc_i;
            end else begin
                npc_rst_en_q <= 1'b0;
                // npc_q        <= npc_d;
                fetch_addr_q <= fetch_addr_d;
            end
        end
    end

    // ----------
    // vm logic
    // ----------
    logic                   mmu_valid_d, mmu_valid_q;
    icache_req_mmu2f_t      mmu2f_d, mmu2f_q;
    icache_req_mmu2f_t      mmu2f_in_fuc;
    assign mmu2f_in_fuc = mmu_valid_q ? mmu2f_q : mmu2f_i;

    always_comb begin : mmu_valid_comb
        mmu_valid_d     = mmu_valid_q;
        mmu2f_d         = mmu2f_q;

        if(mmu2f_i.fetch_valid) begin
            mmu2f_d         = mmu2f_i;
            mmu_valid_d     = '1;
        end
        
        if(if_ready & f2ic_o.req) begin // new vaddr
            mmu2f_d         = '0;
            mmu_valid_d     = '0;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : mmu_valid_ff
        if(!rst_ni) begin
            mmu_valid_q  <= '0;
            mmu2f_q      <= '0;
        end else begin
            if(flush_i) begin
                mmu_valid_q  <= '0;
                mmu2f_q      <= '0;
            end else begin
                mmu_valid_q  <= mmu_valid_d;
                mmu2f_q      <= mmu2f_d;
            end
        end
    end

    // ---------------------
    // Instruction Buffer
    // ---------------------
    inst_f2d_t              inst_from_ib;
    logic                   inst_valid; // 1 valid inst can make it valid

    // fetch exception
    exception_t             fetch_exception;
    assign fetch_exception = '{
        cause   : mmu2f_in_fuc.fetch_exception.cause,
        tval    : mmu2f_in_fuc.fetch_exception.tval,
        valid   : mmu2f_in_fuc.fetch_exception.valid && mmu2f_in_fuc.fetch_valid
    };

    // bp
    btb_output_t [apd_pkg::INSTR_PER_FETCH-1:0]     btb_prediction; //TODO
    btb_update_t                                    btb_update;

    bht_prediction_t [apd_pkg::INSTR_PER_FETCH-1:0] bht_prediction; //TODO
    bht_update_t                                    bht_update;

    ib_entry_bp_t [apd_pkg::INSTR_PER_FETCH-1:0]    fetch_bp;

    genvar i;
    generate
        for (i = 0; i < INSTR_PER_FETCH; i++) begin
            assign fetch_bp[i] = '{
                btb_valid       : btb_prediction[i].valid,
                bht_valid       : bht_prediction[i].valid,
                predict_taken   : bht_prediction[i].taken,
                predict_address : btb_prediction[i].target_address
            };
        end
        
    endgenerate

    apd_pkg::idx_per_ic_line_t flush_order_nextcnt;
    logic [apd_pkg::FETCH_WIDTH-1:0]    line_bp_select;
    logic [apd_pkg::INSTR_PER_FETCH-1:0][riscv_pkg::VLEN-1:0] line_addr_bp_select;
    logic [VLEN-1:0]            bp_at_if_line_start_pc;
    assign bp_at_if_line_start_pc = bp_at_if[bp_at_if_idx].predict_address;

    inst_buffer #(
        .DEPTH      (apd_pkg::IB_FIFO_DEPTH ), 
        .LINEWIDTH  (apd_pkg::FETCH_WIDTH   )
    ) inst_buffer_u
    (
        .clk_i          ( clk_i         ), 
        .rst_ni         ( rst_ni        ),
        .flush_i        ( flush_i       ),                         //flush instructin buffer
        .flush_order_i  ( flush_pc_i[$clog2(ENTRIESPERLINE):1]  ),
        .flush_order_nextcnt_o ( flush_order_nextcnt ),
        // following: TODO
        .stall_i         ( '0            ),                         //pipeline stall
        .line_i          ( fetch_exception.valid ? '0 : bp_old_addr_q && !flush_i ? line_bp_select : ic2f_i.data   ),     //instruction in
        .line_valid_cnt_i ( bp_at_if_flush_pc_en ? bp_at_if_idx_plus1 : bp_old_addr_q && !flush_i ? bp_at_if_idx_predict_line : ENTRIESPERLINE[$clog2(INSTR_PER_FETCH):0]),
        .ex_i            ( fetch_exception ),
        .bp_i            ( fetch_bp      ),
        .bp_performed_at_if_i ( bp_at_if ),
        .line_addr_i     ( line_addr_bp_select ),
        .line_ready_i    ( ic2f_i.ready  ),  //memory system is ready
        .line_valid_i    ( ic2f_i.valid  ),
        .mmu_valid_i     ( mmu2f_in_fuc.fetch_valid ),
    
        .line_req_o      ( ic_line_req   ),     //prefetch a line (split transaction)
        .inst_ib2d_o     ( inst_from_ib  ),
        .inst_valid_o    ( inst_valid    ),
        
        .id_ready_i      ( inst_entry_d2f_ready_i ), // TODO, from ID
        .inst_wr_i       ( inst_wr       ),
        .ib_ready_o      ( ib_ready      )
    );
    `ifndef SYNTHESIS
    `ifndef VERILATOR
        chk_flush_order_i_bitwidth: assert property (@(posedge clk_i) (rst_ni) |-> $clog2(ENTRIESPERLINE) >= 1) else $error("%m: flush_order_i bit width less than 0");
    `endif
    `endif
    
    // ---------------------
    // FR to ID output
    // ---------------------
    assign inst_entry_f2d_o = inst_from_ib;
    
    // ---------------------
    // Address translation
    // ---------------------
    assign f2mmu_o = '{
        fetch_req  : ic_line_req,
        fetch_vaddr: fetch_addr_q
    };

    // ---------------------
    // Instr Fetch
    // ---------------------
    // assign f2ic_o.paddr = fetch_addr_q;
    // assign f2ic_o.req   = ic_line_req;
    assign f2ic_o = '{
        paddr   : mmu2f_in_fuc.fetch_paddr,
        req     : ic_line_req && mmu2f_in_fuc.fetch_valid
    }; // TODO, exception from mmu

    // ---------------------
    // BTB
    // ---------------------
    assign btb_update = '{
        valid           :   resolved_branch_i.valid
                         && resolved_branch_i.is_mispredict
                         && !(resolved_branch_i.cf_type inside { NoCF }),
                        //  && (resolved_branch_i.cf_type inside { Branch, JumpR, Jump }),
        pc              : resolved_branch_i.pc,
        target_address  : resolved_branch_i.target_address
    };

    btb #(
        .NR_ENTRIES (apd_pkg::ApdDefaultConfig.BTBEntries)
    ) btb_u
    (
        .clk_i          ( clk_i                 ),
        .rst_ni         ( rst_ni                ),
        .btb_flush_i    ( 1'b0                  ), // TODO, recently no bp_flush needed
        .vpc_i          ( fetch_addr_q & {{(VLEN-BTB_OFFSET_LEN){1'b1}}, {BTB_OFFSET_LEN{1'b0}}} ), // TODO
        .btb_update_i   ( btb_update            ), // TODO, from ex
        // .taken_i        ( bht_update.taken      ),
        // .taken_valid_i  ( bht_update.valid      ),

        .btb_prediction_o ( btb_prediction      )
    );

    // ----------------------
    // BHT
    // ----------------------
    assign bht_update = '{
        valid           :   resolved_branch_i.valid,
                        //  && (resolved_branch_i.cf_type inside { Branch, JumpR, Jump }),
        pc              : resolved_branch_i.pc,
        taken           : resolved_branch_i.is_taken
    };

    bht_1bit #(
    //   .NR_ENTRIES (apd_pkg::ApdDefaultConfig.BHTEntries)
    .PA_ENTRIES         ( 1024 ),
    .GH_ENTRIES         ( 1024 )
    ) bht_u (
      .clk_i            ( clk_i            ),
      .rst_ni           ( rst_ni           ),
      .bht_flush_i      ( 1'b0             ), // TODO, recently no bp_flush needed
      .vpc_i            ( fetch_addr_q & {{(VLEN-BTB_OFFSET_LEN){1'b1}}, {BTB_OFFSET_LEN{1'b0}}} ),
      .bht_update_i     ( bht_update       ),
      .bht_prediction_o ( bht_prediction   )
    );

    // ---------------
    // BP at IF stage
    // ---------------
    apd_pkg::idx_per_ic_line_t [INSTR_PER_FETCH-1:0] flush_order_bp;
    always_comb begin : bp_at_if_comb
        bp_at_if_idx_plus1  = ENTRIESPERLINE;
        bp_at_if_idx        = '0;
        bp_at_if            = '0;
        bp_at_if_valid_comb = '0;
        for(int i = 0; i < INSTR_PER_FETCH; i++) begin
            flush_order_bp[i] = i[$clog2(ENTRIESPERLINE)-1:0];
            if(     bht_prediction[i].valid 
                &&  bht_prediction[i].taken
                &&  btb_prediction[i].valid
                &&  flush_order_bp[i] >= flush_order_nextcnt) begin
                    if(ic2f_i.data[i*16+:2] == 2'b11) begin //rvi
                        bp_at_if_idx_plus1 = i + 2;
                    end else begin // rvc
                        bp_at_if_idx_plus1 = i + 1;
                    end
                    bp_at_if_idx       = i;
                    bp_at_if[i]  = ib_entry_bp_performed_t'{
                        valid           : bp_at_if_flush_pc_en,
                        taken           : 1,
                        predict_address : btb_prediction[i].target_address
                    };
                    bp_at_if_valid_comb = !bp_old_addr_q;
                    break;
            end
        end
    end

    // always_ff @( posedge clk_i or negedge rst_ni ) begin : bp_at_if_idx_predict_line_ff
    //     bp_at_if_idx_predict_line <= ENTRIESPERLINE[$clog2(INSTR_PER_FETCH):0] - bp_at_if_idx_plus1;
    // end
    assign bp_at_if_idx_predict_line = ENTRIESPERLINE[$clog2(INSTR_PER_FETCH):0] - bp_at_if_shift_q[$clog2(INSTR_PER_FETCH):0];

    logic [apd_pkg::INSTR_PER_FETCH-1:0][$clog2(INSTR_PER_FETCH)-1:0] bp_at_if_shift_addr_idx;
    assign bp_at_if_shift_d = bp_at_if_flush_pc_en ? {4'b0, bp_at_if[bp_at_if_idx].predict_address[$clog2(ENTRIESPERLINE):1]} : 0;
    always_comb begin : line_bp_select_comb
        line_bp_select = '0;
        line_bp_select = ic2f_i.data >> (bp_at_if_shift_q << 4);
    end
    always_comb begin : line_addr_bp_select_comb
        for(int i = 0; i < INSTR_PER_FETCH; i++) begin
            bp_at_if_shift_addr_idx[i] = i[$clog2(INSTR_PER_FETCH)-1:0] + bp_at_if_shift_q[$clog2(INSTR_PER_FETCH)-1:0];
            line_addr_bp_select[i] = {  {fetch_addr_q[riscv_pkg::VLEN-1:$clog2(apd_pkg::ApdDefaultConfig.ICacheWidth / 8)]}, 
                                        {bp_at_if_shift_addr_idx[i][$clog2(INSTR_PER_FETCH)-1:0]}, 
                                        {1'b0} };
        end
    end
endmodule