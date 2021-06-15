module rob
import riscv_pkg::*;
import apd_pkg::*; 
#(
)(
  input  logic                clk_i,
  input  logic                rst_ni,
  input  logic                flush_i,
  
  // DISPATCH
  // from is dispatch
  input  rob_data_t [BACK_END_ISSUE_NUM-1:0] dispatch_entry_i,
  input  logic      [BACK_END_ISSUE_NUM-1:0] dispatch_entry_valid_i,
  output logic      [BACK_END_ISSUE_NUM-1:0] rob_ready_o, // rob_ready_o[0]=1 means rob has 1 free entry, rob_ready_o[1]=1 means rob has 2 free entry...
  // to register file for renaming
  output rob2rf_renaming_t [BACK_END_ISSUE_NUM-1:0] rob2rf_renaming_o,
  input  logic                                      renaming_ready_i,

  // ISSUE
  // to ex stage
  output fu_data_t [FU_NUM-1:0] is2ex_o, // ALU, MULT, BRANCH, LSU, CSR
  output fu_valid_t             is2ex_valid_o,
  input  fu_ready_t             ex_ready_i,
  
  // COMPLETE
  // from ex stage for wb
  input ex2wb_t    [FU_NUM-1:0] ex2wb_i,

  // COMMIT
  // to register file
  output rob2rf_commit_t   [BACK_END_ISSUE_NUM-1:0] rob2rf_commit_o,
  // to control for branch flush
  output bp_resolve_t         resolved_branch_o,
  // to frontend ras for branch predictor
  output rob2ras_commit_t     rob2ras_commit_o,

  // to performance counter/csr counter
  output logic [BACK_END_ISSUE_NUM-1:0] commit_valid_o,
  output logic [BACK_END_ISSUE_NUM-1:0] bp_hit_o,
  output logic [BACK_END_ISSUE_NUM-1:0] bp_miss_o,
  output rob2perf_commit_t              rob2perf_commit_o
);

    genvar i, j;
    rob_entry_t [ROB_ENTRY_NUM-1:0] rob_entry_q;
    rob_entry_t [BACK_END_ISSUE_NUM-1:0] rob_entry_new_d;
    rob_entry_t [FU_NUM-1:0]        rob_entry_complete_d;
    logic [ROB_ENTRY_NUM_INDEX-1:0] free_ptr, free_ptr_d;
    logic [ROB_ENTRY_NUM_INDEX-1:0] oldest_ptr, oldest_ptr_d;
    logic [ROB_ENTRY_NUM_INDEX:0]   free_cnt_q, free_cnt_d, free_cnt_diff;
    logic [BACK_END_ISSUE_NUM-1:0]  dispatch_valid;

    logic [ROB_ENTRY_NUM-1:0]       issue_valid;
    logic [ROB_ENTRY_NUM-1:0]       issue_valid_reordered; // reorder the make the oldest inster on the top
    logic [ROB2EX_ISSUE_NUM-1:0]    issue_valid_comb;
    logic [ROB2EX_ISSUE_NUM-1:0][ROB_ENTRY_NUM_INDEX-1:0] issue_index;
    logic [ROB2EX_ISSUE_NUM-1:0][FU_NUM-1:0]              issue_fu_select;
    logic [FU_NUM-1:0]                                    issue_fu_valid; // ALU 0, MULT 1, BRANCH 2, LSU 3, CSR 4
    
    logic [BACK_END_ISSUE_NUM-1:0]  commit_valid;
    logic rob_empty_en, rob_full_en;
    logic free_ptr_inc_en;
    logic oldest_ptr_inc_en;

    logic commit_a_csr_instr_en; 
    logic commit_a_csr_instr_finish_en; 

    logic commit_a_lsu_instr_en;
    logic commit_a_lsu_instr_finish_en;

    logic commit_a_misbp_instr_en;

    // control signals
    assign rob_ready_o[0]  = !rob_full_en && renaming_ready_i;
    generate
        if(BACK_END_ISSUE_NUM > 1) begin
            for(i = 1; i < BACK_END_ISSUE_NUM; i++) begin
                assign rob_ready_o[i]  = (free_cnt_q > i) && renaming_ready_i;
            end
        end
    endgenerate
    // assign rob_ready_o  = !rob_full_en && renaming_ready_i;
    assign rob_empty_en = free_cnt_q == ROB_ENTRY_NUM[ROB_ENTRY_NUM_INDEX:0];
    assign rob_full_en  = free_cnt_q == '0;

    logic [ROB_ENTRY_NUM-1:0][ROB_ENTRY_NUM_INDEX-1:0] oldest_ptr_plusn; // plus 0 ~ ROB_ENTRY_NUM-1
    logic [BACK_END_ISSUE_NUM-1:0][ROB_ENTRY_NUM_INDEX-1:0] free_ptr_plusn; // plus 0 ~ BACK_END_ISSUE_NUM-1 // for verilator, or it would operate weirdly
    
    generate
        for(i = 0; i < ROB_ENTRY_NUM; i++) begin
            assign oldest_ptr_plusn[i] = oldest_ptr + (i[ROB_ENTRY_NUM_INDEX-1:0]);
        end
    endgenerate
    
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign free_ptr_plusn[i] = free_ptr + (i[ROB_ENTRY_NUM_INDEX-1:0]);
        end
    endgenerate

    // ---------------------
    // 1. Dispatch
    // ---------------------
    // dispatch valid into rob_entry_q
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign dispatch_valid[i] = dispatch_entry_valid_i[i] && rob_ready_o[i];
        end
    endgenerate

    assign free_ptr_d = free_ptr + (dispatch_valid[0] && dispatch_valid[1] ? 2 : (dispatch_valid[0] ? 1 : 0));
    
    // common data bus forwarding
    rob_entry_rs_t [BACK_END_ISSUE_NUM-1:0] rs1_forwarding, rs2_forwarding;
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            always_comb begin : cdb_forwarding
                rs1_forwarding[i] = '{
                    present : dispatch_entry_i[i].operand_a.present ? 1'b1 
                                                                    : rob_entry_q[dispatch_entry_i[i].operand_a.tag].rd.present,
                    tag     : dispatch_entry_i[i].operand_a.tag,
                    operand : dispatch_entry_i[i].operand_a.present ? dispatch_entry_i[i].operand_a.value
                                                                    : rob_entry_q[dispatch_entry_i[i].operand_a.tag].rd.result,
                                                            
                    rs      : dispatch_entry_i[i].rs1
                };
                rs2_forwarding[i] = '{
                    present : dispatch_entry_i[i].operand_b.present ? 1'b1 
                                                                    : rob_entry_q[dispatch_entry_i[i].operand_b.tag].rd.present,
                    tag     : dispatch_entry_i[i].operand_b.tag,
                    operand : dispatch_entry_i[i].operand_b.present ? dispatch_entry_i[i].operand_b.value
                                                                    : rob_entry_q[dispatch_entry_i[i].operand_b.tag].rd.result,
                                                            
                    rs      : dispatch_entry_i[i].rs2
                };

                for(int j = 0; j < FU_NUM; j++) begin
                    if(ex2wb_i[j].valid) begin 
                        for(int k = 0; k < ROB_ENTRY_NUM; k++) begin
                            if(
                                !dispatch_entry_i[i].operand_a.present
                                && (dispatch_entry_i[i].operand_a.tag == ex2wb_i[j].tag)
                            ) begin
                                rs1_forwarding[i].present = 1'b1;
                                rs1_forwarding[i].operand = ex2wb_i[j].data;
                            end
                            if(
                                !dispatch_entry_i[i].operand_b.present
                                && (dispatch_entry_i[i].operand_b.tag == ex2wb_i[j].tag)
                            ) begin
                                rs2_forwarding[i].present = 1'b1;
                                rs2_forwarding[i].operand = ex2wb_i[j].data;
                            end
                        end
                    end
                end

                if(i > 0) begin // for the second instr in dual-issue, do rename forwarding when instr1 rs depends on instr0 rd
                    for(int j = 0; j < i; j++) begin
                        if(    dispatch_entry_i[i].rs1 == dispatch_entry_i[j].rd
                            && dispatch_entry_i[j].rd != '0) begin
                            rs1_forwarding[i].present = 1'b0;
                            rs1_forwarding[i].tag     = free_ptr_plusn[j];
                        end
                        if(    dispatch_entry_i[i].rs2 == dispatch_entry_i[j].rd
                            && dispatch_entry_i[j].rd != '0) begin
                            rs2_forwarding[i].present = 1'b0;
                            rs2_forwarding[i].tag     = free_ptr_plusn[j];
                        end
                    end
                end
            end
        end
    endgenerate
    
    // write to free ptr rob entry
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign rob_entry_new_d[i] = rob_entry_t'{
                dispatched : 1'b1,
                issued     : 1'b0, // TODO
                opcode     : rob_entry_opcode_t'{
                                fu      : dispatch_entry_i[i].fu,
                                pc      : dispatch_entry_i[i].pc,
                                operator: dispatch_entry_i[i].operator,
                                is_rvc  : dispatch_entry_i[i].is_rvc,
                                bp      : dispatch_entry_i[i].bp,
                                imm     : dispatch_entry_i[i].imm,
                                rd_en   : dispatch_entry_i[i].rd_en
                            },
                rs1        : rob_entry_rs_t'{
                                present : rs1_forwarding[i].present,
                                tag     : rs1_forwarding[i].tag,
                                operand : rs1_forwarding[i].operand,

                                rs      : dispatch_entry_i[i].rs1
                            },
                rs2         : rob_entry_rs_t'{
                                present : rs2_forwarding[i].present,
                                tag     : rs2_forwarding[i].tag,
                                operand : rs2_forwarding[i].operand,

                                rs      : dispatch_entry_i[i].rs2
                            },
                rd          : rob_entry_rd_t'{
                                completed : dispatch_entry_i[i].ex.valid, // do not issue instr with exception to ex, direct complete
                                present   : 1'b0, 
                                rd        : dispatch_entry_i[i].rd,
                                result    : '0, // TODO
                                exception : dispatch_entry_i[i].ex, // TODO
                                resolved_branch: '0
                            }
            };
        end
    endgenerate

    // change renaming table for rd
    logic [BACK_END_ISSUE_NUM-1:0] renaming_not_covered; // for muti-issue, if more than 1 instr share the same rd, rename as the last one
    always_comb begin : renaming_not_covered_comb
        renaming_not_covered = '1;
        for(int i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            for(int j = i + 1; j < BACK_END_ISSUE_NUM; j++) begin
                if( dispatch_entry_i[i].rd == dispatch_entry_i[j].rd 
                    && dispatch_entry_i[j].rd_en
                    && dispatch_valid[j]
                    ) begin
                    renaming_not_covered[i] = 0;
                end
            end
        end 
    end

    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign rob2rf_renaming_o[i] = rob2rf_renaming_t'{
                valid   : dispatch_valid[i] & renaming_not_covered[i],
                rd      : dispatch_entry_i[i].rd,
                tag     : free_ptr_plusn[i],
                pc      : dispatch_entry_i[i].pc
            };
        end
    endgenerate
    

    // ---------------------
    // 2. Issue to EX stage
    // ---------------------
    logic [ROB_ENTRY_NUM-1:0] issue_fu_ready;
    generate
        for(i = 0; i < ROB_ENTRY_NUM; i++) begin
            always_comb begin : issue_fu_ready_comb
                issue_fu_ready[i] = 1'b0;
                case(rob_entry_q[i].opcode.fu)
                    ALU         :   issue_fu_ready[i] = |ex_ready_i.alu_ready;
                    MULT        :   issue_fu_ready[i] = ex_ready_i.mult_ready;
                    CTRL_FLOW   :   issue_fu_ready[i] = ex_ready_i.branch_ready;
                    LOAD, STORE :   issue_fu_ready[i] = ex_ready_i.lsu_ready;
                    CSR         :   issue_fu_ready[i] = 1'b0; //ex_ready_i.csr_ready; // issue csr operation at commit stage
                    default     :   issue_fu_ready[i] = 1'b1;
                endcase
            end
        end
    endgenerate

    // issue index select
    generate
        for(i = 0; i < ROB_ENTRY_NUM; i++) begin
            assign issue_valid[i]   =  rob_entry_q[i].dispatched
                                    & ~rob_entry_q[i].issued
                                    &  rob_entry_q[i].rs1.present
                                    &  rob_entry_q[i].rs2.present
                                    &  issue_fu_ready[i]
                                    & ~(rob_entry_q[i].opcode.fu inside { LOAD, STORE });  
        end
    endgenerate


    generate
        for(i = 0; i < ROB_ENTRY_NUM; i++) begin
            assign issue_valid_reordered[i] = issue_valid[oldest_ptr_plusn[i]] & !flush_i;
        end
    endgenerate
    
    // assign issue_valid_comb = (|issue_valid) && !flush_i;

    // generate
    //     if(ROB_ENTRY_NUM == 4) begin
    //         always_comb begin : issue_index_comb
    //             if(issue_valid[oldest_ptr_plusn[1]]) begin
    //                 issue_index = oldest_ptr_plusn[1];
    //             end else if(issue_valid[oldest_ptr_plusn[2]]) begin
    //                 issue_index = oldest_ptr_plusn[2];
    //             end else if(issue_valid[oldest_ptr_plusn[3]]) begin
    //                 issue_index = oldest_ptr_plusn[3];
    //             end else begin
    //                 issue_index = oldest_ptr;
    //             end
    //         end
    //     end else begin
    //         always_comb begin : issue_index_comb
    //             if(issue_valid[oldest_ptr_plusn[1]]) begin
    //                 issue_index = oldest_ptr_plusn[1];
    //             end else if(issue_valid[oldest_ptr_plusn[2]]) begin
    //                 issue_index = oldest_ptr_plusn[2];
    //             end else if(issue_valid[oldest_ptr_plusn[3]]) begin
    //                 issue_index = oldest_ptr_plusn[3];

    //             end else if(issue_valid[oldest_ptr_plusn[4]]) begin
    //                 issue_index = oldest_ptr_plusn[4];
    //             end else if(issue_valid[oldest_ptr_plusn[5]]) begin
    //                 issue_index = oldest_ptr_plusn[5];
    //             end else if(issue_valid[oldest_ptr_plusn[6]]) begin
    //                 issue_index = oldest_ptr_plusn[6];
    //             end else if(issue_valid[oldest_ptr_plusn[7]]) begin
    //                 issue_index = oldest_ptr_plusn[7];

    //             end else begin
    //                 issue_index = oldest_ptr;
    //             end
    //         end
    //     end
    // endgenerate
    // -------------------------------------------
    // auto generated mux by rob_issue_gen.c
    // -------------------------------------------
    
    rob_issue_select rob_issue_select_u
    (
        .issue_valid_reordered  ( issue_valid_reordered ),
        .oldest_ptr_plusn       ( oldest_ptr_plusn      ),

        .issue_valid_comb       ( issue_valid_comb      ),
        .issue_index            ( issue_index           )
    );


    // output to ex
    generate
        for(i = 0; i < ROB2EX_ISSUE_NUM; i++) begin
            always_comb begin : fu_select
                issue_fu_select[i] = '0;
                if (issue_valid_comb[i]) begin
                    unique case (rob_entry_q[issue_index[i]].opcode.fu)
                        ALU: begin
                            issue_fu_select[i][0]         = 1'b1;
                            for(int j = 0; j < i; j++) begin
                                if(issue_fu_select[j][0]) begin
                                    issue_fu_select[i][0] = 1'b0;
                                    issue_fu_select[i][1] = 1'b1;
                                    for(int k = j; k <i; k++) begin
                                        if(issue_fu_select[j][1]) begin
                                            issue_fu_select[i][1] = 1'b0;
                                        end
                                    end
                                end
                            end
                        end
                        MULT: begin
                            issue_fu_select[i][ALU_NUM]         = 1'b1;
                            for(int j = 0; j < i; j++) begin
                                if(issue_fu_select[j][ALU_NUM]) begin
                                    issue_fu_select[i][ALU_NUM] = 1'b0;
                                end
                            end
                        end
                        CTRL_FLOW: begin
                            issue_fu_select[i][ALU_NUM+1]        = 1'b1;
                            for(int j = 0; j < i; j++) begin
                                if(issue_fu_select[j][ALU_NUM+1]) begin
                                    issue_fu_select[i][ALU_NUM+1] = 1'b0;
                                end
                            end
                        end
                        LOAD, STORE: begin
                        end
                        CSR: begin // -1: issue csr inster when commit it, and we set the last FU is always CSR
                        end
                        default:;
                    endcase
                end
            end
        end
    endgenerate

    always_comb begin : trans
        is2ex_valid_o = '0;
        for(int i = 0; i < ALU_NUM; i++) begin
            if(issue_fu_valid[i]) is2ex_valid_o.alu_valid[i]        = 1'b1;
        end
        if(issue_fu_valid[ALU_NUM]) is2ex_valid_o.mult_valid        = 1'b1;
        if(issue_fu_valid[ALU_NUM+1]) is2ex_valid_o.branch_valid    = 1'b1;
        if(issue_fu_valid[FU_NUM-2]) is2ex_valid_o.lsu_valid        = 1'b1;
        if(issue_fu_valid[FU_NUM-1]) is2ex_valid_o.csr_valid        = 1'b1;
    end

    generate
        always_comb begin : fu_select
            issue_fu_valid = '0;
            for(int i = 0; i < FU_NUM-2; i++) begin
                for(int j = 0; j < ROB2EX_ISSUE_NUM; j++) begin
                    if(issue_fu_select[j][i]) begin
                        issue_fu_valid[i] = 1'b1;
                    end
                end
            end

            if(commit_a_csr_instr_en) begin
                issue_fu_valid[FU_NUM-1]    = 1'b1;
            end

            if(commit_a_lsu_instr_en) begin
                issue_fu_valid[FU_NUM-2]    = 1'b1;
            end
        end
    endgenerate


        // -1: issue csr instr when commit it, and we set the last FU is always CSR
        // -2: issue lsu instr when commit it, and we set the second last FU is always LSU
    always_comb begin : is2ex_o_comb
        for(int i = 0; i < FU_NUM - 2; i++) begin 
            is2ex_o[i] = '0;
            for(int j = ROB2EX_ISSUE_NUM-1; j >= 0; j--) begin
                if(issue_fu_select[j][i]) begin
                    is2ex_o[i].fu           = rob_entry_q[issue_index[j]].opcode.fu;
                    is2ex_o[i].ex           = rob_entry_q[issue_index[j]].rd.exception;
                    is2ex_o[i].pc           = rob_entry_q[issue_index[j]].opcode.pc;
                    is2ex_o[i].operator     = rob_entry_q[issue_index[j]].opcode.operator;
                    is2ex_o[i].operand_a    = rob_entry_q[issue_index[j]].rs1.operand;
                    is2ex_o[i].operand_b    = rob_entry_q[issue_index[j]].rs2.operand;
                    is2ex_o[i].is_rvc       = rob_entry_q[issue_index[j]].opcode.is_rvc;
                    is2ex_o[i].bp           = rob_entry_q[issue_index[j]].opcode.bp;
                    is2ex_o[i].imm          = rob_entry_q[issue_index[j]].opcode.imm;
                    is2ex_o[i].tag          = issue_index[j];
                end
            end
        end
    end

    always_comb begin : is2ex_o_csr_comb
        is2ex_o[FU_NUM-1] = '0;
        if(commit_a_csr_instr_en) begin
            is2ex_o[FU_NUM-1].fu           = rob_entry_q[oldest_ptr].opcode.fu;
            is2ex_o[FU_NUM-1].ex           = rob_entry_q[oldest_ptr].rd.exception;
            is2ex_o[FU_NUM-1].pc           = rob_entry_q[oldest_ptr].opcode.pc;
            is2ex_o[FU_NUM-1].operator     = rob_entry_q[oldest_ptr].opcode.operator;
            is2ex_o[FU_NUM-1].operand_a    = rob_entry_q[oldest_ptr].rs1.operand;
            is2ex_o[FU_NUM-1].operand_b    = rob_entry_q[oldest_ptr].rs2.operand;
            is2ex_o[FU_NUM-1].is_rvc       = rob_entry_q[oldest_ptr].opcode.is_rvc;
            is2ex_o[FU_NUM-1].bp           = rob_entry_q[oldest_ptr].opcode.bp;
            is2ex_o[FU_NUM-1].imm          = rob_entry_q[oldest_ptr].opcode.imm;
            is2ex_o[FU_NUM-1].tag          = oldest_ptr;
        end
    end

    logic [ROB_ENTRY_NUM_INDEX-1:0] lsu_instr_commit_ptr, nonlsu_instr_commit_ptr;
    always_comb begin : is2ex_o_lsu_comb
        is2ex_o[FU_NUM-2] = '0;
        if(commit_a_lsu_instr_en) begin
            is2ex_o[FU_NUM-2].fu           = rob_entry_q[lsu_instr_commit_ptr].opcode.fu;
            is2ex_o[FU_NUM-2].ex           = rob_entry_q[lsu_instr_commit_ptr].rd.exception;
            is2ex_o[FU_NUM-2].pc           = rob_entry_q[lsu_instr_commit_ptr].opcode.pc;
            is2ex_o[FU_NUM-2].operator     = rob_entry_q[lsu_instr_commit_ptr].opcode.operator;
            is2ex_o[FU_NUM-2].operand_a    = rob_entry_q[lsu_instr_commit_ptr].rs1.operand;
            is2ex_o[FU_NUM-2].operand_b    = rob_entry_q[lsu_instr_commit_ptr].rs2.operand;
            is2ex_o[FU_NUM-2].is_rvc       = rob_entry_q[lsu_instr_commit_ptr].opcode.is_rvc;
            is2ex_o[FU_NUM-2].bp           = rob_entry_q[lsu_instr_commit_ptr].opcode.bp;
            is2ex_o[FU_NUM-2].imm          = rob_entry_q[lsu_instr_commit_ptr].opcode.imm;
            is2ex_o[FU_NUM-2].tag          = lsu_instr_commit_ptr;
        end
    end
    // ---------------------
    // 3. Complete to ex2wb_i.tag ptr
    // ---------------------
    generate
    for(i = 0; i < FU_NUM; i++) begin    // ALU, MULT, BRANCH, LSU, CSR
        always_comb begin: rob_entry_complete_d_comb
            rob_entry_complete_d[i]                     = rob_entry_q[ex2wb_i[i].tag];

            rob_entry_complete_d[i].issued = 1'b1; // TODO, for 1 cycle combine logic case, need to check

            rob_entry_complete_d[i].rd.completed        = 1'b1;
            rob_entry_complete_d[i].rd.present          = rob_entry_q[ex2wb_i[i].tag].opcode.rd_en;
            rob_entry_complete_d[i].rd.result           = ex2wb_i[i].data;
            rob_entry_complete_d[i].rd.resolved_branch  = ex2wb_i[i].resolved_branch;
            if(!rob_entry_q[ex2wb_i[i].tag].rd.exception.valid) begin
                rob_entry_complete_d[i].rd.exception    = ex2wb_i[i].ex;
            end
            // TODO, handle exception
        end
    end
    endgenerate
    // ---------------------
    // 4. Commit to oldest ptr, wb to regfile. Operate CSR instr and exceptions. Operate LSU instr and exceptions
    // ---------------------
    // operate a csr instr when commit it
    assign commit_a_csr_instr_en = rob_entry_q[oldest_ptr].dispatched & ~flush_i &
                                    (
                                        rob_entry_q[oldest_ptr].opcode.fu inside { CSR }    // csr instr
                                    |   rob_entry_q[oldest_ptr].rd.exception.valid          // instr with exception
                                    );
    assign commit_a_csr_instr_finish_en = commit_a_csr_instr_en & ex_ready_i.csr_ready;

    // operate a lsu instr when commit it
    // logic a_dispatched;
    // logic a_fu;
    // logic a_ex;
    // logic[38:0] a_pc;
    // assign a_dispatched = rob_entry_q[0].dispatched;
    // assign a_fu = rob_entry_q[0].opcode.fu inside { LOAD, STORE };
    // assign a_ex = ~rob_entry_q[0].rd.exception.valid;
    // assign a_pc = rob_entry_q[0].opcode.pc;
    logic commit_a_nonlsu_with_lsu_instr_en;
    logic nonlsu_after_lsu_instr_en;
    logic [BACK_END_ISSUE_NUM-1:0] is_lsu_instr_en;
    logic [$clog2(BACK_END_ISSUE_NUM)-1:0] is_lsu_instr_idx;
    always_comb begin
        is_lsu_instr_en = '0;
        for(int i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            is_lsu_instr_en[i] = (
                                        rob_entry_q[oldest_ptr_plusn[i]].opcode.fu inside { LOAD, STORE }    // lsu instr
                                    &   ~rob_entry_q[oldest_ptr_plusn[i]].rd.exception.valid          // not issue instr with exception
                                    );
        end
    end
    assign lsu_instr_commit_ptr     = is_lsu_instr_en[0] ? oldest_ptr_plusn[0] : oldest_ptr_plusn[1];
    assign nonlsu_instr_commit_ptr  = is_lsu_instr_en[0] ? oldest_ptr_plusn[1] : oldest_ptr_plusn[0];
    assign nonlsu_after_lsu_instr_en = is_lsu_instr_en[0];
    assign is_lsu_instr_idx         = is_lsu_instr_en[0] ? 0 : 1;

    assign commit_a_lsu_instr_en = rob_entry_q[lsu_instr_commit_ptr].dispatched & ~flush_i 
                                 & is_lsu_instr_en[is_lsu_instr_idx]
                                 & (is_lsu_instr_en[0] ? 1 : commit_valid[0] & ~commit_a_misbp_instr_en & ~commit_a_csr_instr_en);

    assign commit_a_lsu_instr_finish_en = commit_a_lsu_instr_en & 
                                    (
                                        ( rob_entry_q[lsu_instr_commit_ptr].opcode.fu inside { STORE } & ex_ready_i.lsu_ready )
                                      | (
                                          rob_entry_q[lsu_instr_commit_ptr].opcode.fu inside { LOAD }  & ex2wb_i[FU_NUM-2].valid 
                                        & (ex2wb_i[FU_NUM-2].tag == lsu_instr_commit_ptr)
                                        )
                                    );
    assign commit_a_nonlsu_with_lsu_instr_en = (commit_a_lsu_instr_finish_en || !nonlsu_after_lsu_instr_en) && 
                                    (
                                        !(rob_entry_q[nonlsu_instr_commit_ptr].opcode.fu inside { STORE, LOAD })
                                    );
    // the earliest instr to commit is a mis-predicted branch
    assign commit_a_misbp_instr_en  = commit_valid[0] 
                                    && rob_entry_q[oldest_ptr].rd.resolved_branch.valid
                                    && rob_entry_q[oldest_ptr].rd.resolved_branch.is_mispredict;

    // judge commit valid on oldest ptr
    assign commit_valid[0] = rob_entry_q[oldest_ptr].dispatched 
                                    & (rob_entry_q[oldest_ptr].issued | commit_a_csr_instr_finish_en | (commit_a_lsu_instr_finish_en & is_lsu_instr_en[0]) )
                                    & rob_entry_q[oldest_ptr].rs1.present
                                    & rob_entry_q[oldest_ptr].rs2.present
                                    & (rob_entry_q[oldest_ptr].rd.completed | commit_a_csr_instr_finish_en | (commit_a_lsu_instr_finish_en & is_lsu_instr_en[0]))
                                    & (~rob_entry_q[oldest_ptr].rd.exception.valid | commit_a_csr_instr_finish_en | (commit_a_lsu_instr_finish_en & is_lsu_instr_en[0]))
                                    & ~flush_i;
    generate
        for(i = 1; i < BACK_END_ISSUE_NUM; i++) begin // do not commit if the earlier instr to commit is a CSR or LSU or mispredicted BRANCH/JUMP
            assign commit_valid[i] = rob_entry_q[oldest_ptr_plusn[i]].dispatched 
                                    & (rob_entry_q[oldest_ptr_plusn[i]].issued | (commit_a_lsu_instr_finish_en & ~is_lsu_instr_en[0] & is_lsu_instr_en[1]) )
                                    & rob_entry_q[oldest_ptr_plusn[i]].rs1.present
                                    & rob_entry_q[oldest_ptr_plusn[i]].rs2.present
                                    & (rob_entry_q[oldest_ptr_plusn[i]].rd.completed | (commit_a_lsu_instr_finish_en & ~is_lsu_instr_en[0] & is_lsu_instr_en[1]) )
                                    & ~(    rob_entry_q[oldest_ptr_plusn[i]].rd.exception.valid 
                                        |   commit_a_csr_instr_en 
                                        |   (commit_a_lsu_instr_en & is_lsu_instr_en[0] & ~commit_a_nonlsu_with_lsu_instr_en) 
                                        |   (commit_a_lsu_instr_finish_en ? ~(~is_lsu_instr_en[0] & is_lsu_instr_en[i]) : 0) 
                                        |   commit_a_misbp_instr_en
                                        )
                                    & ~flush_i
                                    & commit_valid[0];
        end
    endgenerate

    generate
        if(ROB_ENTRY_NUM > 2 ) begin
            assign oldest_ptr_d = commit_valid[0] && commit_valid[1] ? oldest_ptr_plusn[2] : (commit_valid[0] ? oldest_ptr_plusn[1] : oldest_ptr);
        end else begin
            assign oldest_ptr_d = commit_valid[0] && commit_valid[1] ? oldest_ptr_plusn[0] : (commit_valid[0] ? oldest_ptr_plusn[1] : oldest_ptr);
        end
    endgenerate

    // output to register to write back, also do forwarding when CSR operation && LOAD operation need to write gpr

    always_comb begin : rob2regfile_comb
        resolved_branch_o    = '0;
        for(int i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            rob2rf_commit_o[i]   = '0;
            if((commit_valid[i] && (!rob_empty_en))) begin
                rob2rf_commit_o[i] = rob2rf_commit_t'{
                    wb_valid    :  (        rob_entry_q[oldest_ptr_plusn[i]].rd.present 
                                        || (
                                                commit_a_csr_instr_finish_en
                                            &&  rob_entry_q[oldest_ptr_plusn[i]].opcode.rd_en
                                            &&  !rob_entry_q[oldest_ptr_plusn[i]].rd.exception.valid
                                            &&  !ex2wb_i[FU_NUM-1].ex.valid
                                            ) 
                                        || (
                                                commit_a_lsu_instr_finish_en && is_lsu_instr_en[i] && ((i>0) ? is_lsu_instr_en[0] == 0 : 1)
                                            &&  rob_entry_q[oldest_ptr_plusn[i]].opcode.rd_en
                                            &&  !rob_entry_q[oldest_ptr_plusn[i]].rd.exception.valid
                                            &&  !ex2wb_i[FU_NUM-2].ex.valid
                                            )
                                    ) 
                                && !rob_entry_q[oldest_ptr_plusn[i]].rd.exception.valid,
                    wb_data     :  (    commit_a_csr_instr_finish_en ? ex2wb_i[FU_NUM-1].data 
                                    :   (commit_a_lsu_instr_finish_en && is_lsu_instr_en[i] && ((i>0) ? is_lsu_instr_en[0] == 0 : 1)) ? ex2wb_i[FU_NUM-2].data 
                                    :   rob_entry_q[oldest_ptr_plusn[i]].rd.result
                                    ),
                    wb_rd       : rob_entry_q[oldest_ptr_plusn[i]].rd.rd,

                    pc          : rob_entry_q[oldest_ptr_plusn[i]].opcode.pc,
                    tag         : oldest_ptr_plusn[i]
                };
                resolved_branch_o = rob_entry_q[oldest_ptr_plusn[i]].rd.resolved_branch;
            end
        end
    end


    // output to frontend RAS for branch predictor
    logic is_call;
    logic is_ret;
    logic [ROB_ENTRY_NUM_INDEX-1:0] jump_ptr;
    assign jump_ptr = commit_valid[1] ? oldest_ptr_plusn[1] : oldest_ptr;
    assign is_call =    rob_entry_q[jump_ptr].opcode.fu inside {CTRL_FLOW} 
                     && rob_entry_q[jump_ptr].opcode.operator inside {JALR, ADD} // jalr or jal
                     && rob_entry_q[jump_ptr].rd.rd inside {5'd1, 5'd5};      
    assign is_ret  =    rob_entry_q[jump_ptr].opcode.operator inside {JALR} // only jalr
                     && rob_entry_q[jump_ptr].rs1.rs inside {5'd1, 5'd5}
                     && rob_entry_q[jump_ptr].rs1.rs != rob_entry_q[jump_ptr].rd.rd;

    assign rob2ras_commit_o = rob2ras_commit_t'{
            valid           : commit_valid[0] && !rob_empty_en,
            is_call         : is_call,
            is_ret          : is_ret,
            target_address  : is_call ? rob_entry_q[jump_ptr].rd.result 
                                      : rob_entry_q[jump_ptr].rs1.operand,
            pc              : rob_entry_q[jump_ptr].opcode.pc,
            use_ras         : rob_entry_q[jump_ptr].opcode.bp.use_ras,
            mis_predict     : rob_entry_q[jump_ptr].rd.resolved_branch.is_mispredict
    };

    // ---------------------
    // rob_entry_q ff update
    // ---------------------
    always_ff @(posedge clk_i or negedge rst_ni) begin : rob_entry_q_update
        if(!rst_ni) begin
            rob_entry_q <= '0;
        end else if (flush_i) begin
            for(int i = 0; i < ROB_ENTRY_NUM; i++) begin
                rob_entry_q[i].dispatched <= 1'b0;
            end
        end else begin
            // 1. Dispatch
            for(int i = 0; i < BACK_END_ISSUE_NUM; i++) begin
                if(dispatch_valid[i]) begin
                    rob_entry_q[free_ptr_plusn[i]] <= rob_entry_new_d[i];
                end
            end
            // if(free_ptr_inc_en) begin
            //     rob_entry_q[free_ptr] <= rob_entry_new_d;
            // end
            // 2. Issue
            for(int i = 0; i < ROB2EX_ISSUE_NUM; i++) begin
                if((|issue_fu_select[i]) && (!rob_empty_en)) begin
                    rob_entry_q[issue_index[i]].issued <= 1'b1;
                end
            end
            
            // 3. Complete
            for(int j = 0; j < FU_NUM; j++) begin 
                if(ex2wb_i[j].valid && (!rob_empty_en)) begin 
                    if(j != FU_NUM-1) begin // because we operate CSR inster when commit, so no need to write in rob, but still need to do data forwarding
                        rob_entry_q[ex2wb_i[j].tag] <= rob_entry_complete_d[j];
                    end
                    
                    // common data bus forwarding
                    for(int k = 0; k < ROB_ENTRY_NUM; k++) begin
                        if(
                             rob_entry_q[k].dispatched
                         && !rob_entry_q[k].issued
                        ) begin
                            if(
                                !rob_entry_q[k].rs1.present
                              && (rob_entry_q[k].rs1.tag == ex2wb_i[j].tag)
                            ) begin
                                rob_entry_q[k].rs1.present <= 1'b1;
                                rob_entry_q[k].rs1.operand <= ex2wb_i[j].data;
                            end
                            if(
                                !rob_entry_q[k].rs2.present
                              && (rob_entry_q[k].rs2.tag == ex2wb_i[j].tag)
                            ) begin
                                rob_entry_q[k].rs2.present <= 1'b1;
                                rob_entry_q[k].rs2.operand <= ex2wb_i[j].data;
                            end
                        end
                    end
                end
            end
            // 4. Commit
            for(int i = 0; i < BACK_END_ISSUE_NUM; i++) begin
                if(commit_valid[i] && (!rob_empty_en)) begin
                    rob_entry_q[oldest_ptr_plusn[i]].dispatched <= 1'b0;
                end
            end
        end
    end

    // ---------------------
    // free/oldest ptr, free_cnt ff update
    // ---------------------
    assign free_ptr_inc_en      = dispatch_valid[0];
    assign oldest_ptr_inc_en    = commit_valid[0] && (!rob_empty_en);

    always_ff @(posedge clk_i or negedge rst_ni) begin : free_ptr_update
        if(!rst_ni) begin
            free_ptr    <= '0;
        end else if(flush_i) begin
            free_ptr    <= '0;
        end else if(free_ptr_inc_en) begin
            free_ptr    <= free_ptr_d;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : oldest_ptr_update
        if(!rst_ni) begin
            oldest_ptr  <= '0;
        end else if(flush_i) begin
            oldest_ptr  <= '0;
        end else if(oldest_ptr_inc_en) begin
            oldest_ptr  <= oldest_ptr_d;
        end
    end

    // assign free_cnt_diff = free_ptr_inc_en & oldest_ptr_inc_en ? '0
    //                      : (free_ptr_inc_en ? -1 : 1);

    always_comb begin : free_cnt_diff_comb
        case({commit_valid[0], commit_valid[1], dispatch_valid[0], dispatch_valid[1]})
            4'b0001,
            4'b0010,
            4'b0111,
            4'b1011: free_cnt_diff = -1;
            4'b0011: free_cnt_diff = -2;
            4'b0100,
            4'b1000,
            4'b1101,
            4'b1110: free_cnt_diff = 1;
            4'b1100: free_cnt_diff = 2;
            default: free_cnt_diff = 0;
        endcase
    end

    assign free_cnt_d       = free_cnt_q + free_cnt_diff;
    
    always_ff @(posedge clk_i or negedge rst_ni) begin : cnt_update
        if(!rst_ni) begin
            free_cnt_q    <= ROB_ENTRY_NUM;
        end else if(flush_i) begin
            free_cnt_q    <= ROB_ENTRY_NUM;
        end else if(free_ptr_inc_en || oldest_ptr_inc_en) begin
            free_cnt_q <= free_cnt_d;
        end
    end


    // ---------------------
    // performance counter
    // ---------------------
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign commit_valid_o[i] = commit_valid[i];

            assign bp_hit_o[i]    =  commit_valid[i] 
                                && rob_entry_q[oldest_ptr_plusn[i]].rd.resolved_branch.valid
                                && !rob_entry_q[oldest_ptr_plusn[i]].rd.resolved_branch.is_mispredict;
            assign bp_miss_o[i]   =  commit_valid[i] 
                                && rob_entry_q[oldest_ptr_plusn[i]].rd.resolved_branch.valid
                                && rob_entry_q[oldest_ptr_plusn[i]].rd.resolved_branch.is_mispredict;
        end
    endgenerate

    assign rob2perf_commit_o = rob2perf_commit_t'{
        valid           : resolved_branch_o.valid,
        is_call         : is_call,
        is_ret          : is_ret,
        pc              : rob_entry_q[jump_ptr].opcode.pc,
        target_address  : is_call ? rob_entry_q[jump_ptr].rd.result 
                                  : rob_entry_q[jump_ptr].rs1.operand,
        use_ras         : rob_entry_q[jump_ptr].opcode.bp.use_ras,
        mis_predict     : rob_entry_q[jump_ptr].rd.resolved_branch.is_mispredict,

        ras_miss        :  (|rob_entry_q[jump_ptr].opcode.bp.use_ras) & (resolved_branch_o.addr_miss | resolved_branch_o.direction_miss),
        btb_miss        : ~(|rob_entry_q[jump_ptr].opcode.bp.use_ras) & resolved_branch_o.addr_miss,
        bht_miss        : ~(|rob_entry_q[jump_ptr].opcode.bp.use_ras) & resolved_branch_o.direction_miss
    };

    //synthesis translate_off
    //buffer pointer assertions go here
    `ifndef SYNTHESIS
    `ifndef VERILATOR
    // chk_inst_re_i: assert property (@(posedge clk_i) disable iff (!rst_ni) (flush_i) |-> !ex_ready_i) else $error("%m: reorder buffer is not supposed to be read during pipeline stall_i and flush_i");
    chk_free_cnt: assert property (@(posedge clk_i) disable iff (!rst_ni) free_cnt_q <= ROB_ENTRY_NUM) else $error("%m: reorder buffer credit calculation overflow");
    chk_overflow1: assert property (@(posedge clk_i) disable iff (!rst_ni) (free_ptr_inc_en) |-> ((free_ptr != oldest_ptr) || (free_cnt_q == ROB_ENTRY_NUM))) else $error("%m: reorder buffer overflow1, free_ptr=%h, oldest_ptr=%h, free_cnt_q=%h", free_ptr, oldest_ptr, free_cnt_q);
    chk_overflow2: assert property (@(posedge clk_i) disable iff (!rst_ni) (oldest_ptr_inc_en & ~free_ptr_inc_en) |-> ((free_ptr != oldest_ptr) || (free_cnt_q == 0))) else $error("%m: reorder buffer overflow2, free_ptr=%h, oldest_ptr=%h, free_cnt_q=%h", free_ptr, oldest_ptr, free_cnt_q);
    `endif // VERILATOR
    `endif // SYNTHESIS
    
    //synthesis translate_on

    logic [BACK_END_ISSUE_NUM-1:0][riscv_pkg::VLEN-1:0] wb_pc;
    logic [BACK_END_ISSUE_NUM-1:0]                      commit_valid_q;
    generate
         for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            always_ff @(posedge clk_i or negedge rst_ni) begin
                if(!rst_ni) begin
                    wb_pc[i] <= 'h80000000;
                    commit_valid_q[i] <= 0;
                end else if(commit_valid[i]) begin
                    wb_pc[i] <= rob_entry_q[oldest_ptr_plusn[i]].opcode.pc;
                    commit_valid_q[i] <= 1;
                end else begin
                    commit_valid_q[i] <= 0;
                end
            end
         end
    endgenerate

endmodule