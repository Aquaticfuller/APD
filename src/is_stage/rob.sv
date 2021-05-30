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
  input  rob_data_t           dispatch_entry_i,
  input  logic                dispatch_entry_valid_i,
  output logic                rob_ready_o,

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
  output rob2rf_commit_t      rob2rf_commit_o,
  output rob2rf_renaming_t    rob2rf_renaming_o,
  input  logic                renaming_ready_i,
  // to control for branch flush
  output bp_resolve_t         resolved_branch_o,
  // to frontend ras for branch predictor
  output rob2ras_commit_t     rob2ras_commit_o
);

    genvar i;
    rob_entry_t [ROB_ENTRY_NUM-1:0] rob_entry_q;
    rob_entry_t                     rob_entry_new_d;
    rob_entry_t [FU_NUM-1:0]        rob_entry_complete_d;
    logic [ROB_ENTRY_NUM_INDEX-1:0] free_ptr;
    logic [ROB_ENTRY_NUM_INDEX-1:0] oldest_ptr;
    logic [ROB_ENTRY_NUM_INDEX:0]   free_cnt_q, free_cnt_d, free_cnt_diff;
    logic [ROB_ENTRY_NUM-1:0]       issue_valid;
    logic                           issue_valid_comb;
    logic [ROB_ENTRY_NUM_INDEX-1:0] issue_index;
    logic commit_valid;
    logic rob_empty_en, rob_full_en;
    logic free_ptr_inc_en;
    logic oldest_ptr_inc_en;

    logic commit_a_csr_instr_en; 
    logic commit_a_csr_instr_finish_en; 

    logic commit_a_lsu_instr_en;
    logic commit_a_lsu_instr_finish_en;

    // control signals
    assign rob_ready_o  = !rob_full_en && renaming_ready_i;
    assign rob_empty_en = free_cnt_q == ROB_ENTRY_NUM;
    assign rob_full_en  = free_cnt_q == '0;

    // ---------------------
    // 1. Dispatch
    // ---------------------
    // common data bus forwarding
    rob_entry_rs_t rs1_forwarding, rs2_forwarding;
    always_comb begin : cdb_forwarding
        rs1_forwarding = '{
            present : dispatch_entry_i.operand_a.present ? 1'b1 
                                                         : rob_entry_q[dispatch_entry_i.operand_a.tag].rd.present,
            tag     : dispatch_entry_i.operand_a.tag,
            operand : dispatch_entry_i.operand_a.present ? dispatch_entry_i.operand_a.value
                                                         : rob_entry_q[dispatch_entry_i.operand_a.tag].rd.result,
                                                    
            rs      : dispatch_entry_i.rs1
        };
        rs2_forwarding = '{
            present : dispatch_entry_i.operand_b.present ? 1'b1 
                                                         : rob_entry_q[dispatch_entry_i.operand_b.tag].rd.present,
            tag     : dispatch_entry_i.operand_b.tag,
            operand : dispatch_entry_i.operand_b.present ? dispatch_entry_i.operand_b.value
                                                         : rob_entry_q[dispatch_entry_i.operand_b.tag].rd.result,
                                                    
            rs      : dispatch_entry_i.rs2
        };

        for(int j = 0; j < FU_NUM; j++) begin
            if(ex2wb_i[j].valid) begin 
                for(int k = 0; k < ROB_ENTRY_NUM; k++) begin
                    if(
                        !dispatch_entry_i.operand_a.present
                        && (dispatch_entry_i.operand_a.tag == ex2wb_i[j].tag)
                    ) begin
                        rs1_forwarding.present = 1'b1;
                        rs1_forwarding.operand = ex2wb_i[j].data;
                    end
                    if(
                        !dispatch_entry_i.operand_b.present
                        && (dispatch_entry_i.operand_b.tag == ex2wb_i[j].tag)
                    ) begin
                        rs2_forwarding.present = 1'b1;
                        rs2_forwarding.operand = ex2wb_i[j].data;
                    end
                end
            end
        end
    end
    // write to free ptr rob entry
    assign rob_entry_new_d = '{
        dispatched : 1'b1,
        issued     : 1'b0, // TODO
        opcode     : rob_entry_opcode_t'{
                        fu      : dispatch_entry_i.fu,
                        pc      : dispatch_entry_i.pc,
                        operator: dispatch_entry_i.operator,
                        is_rvc  : dispatch_entry_i.is_rvc,
                        bp      : dispatch_entry_i.bp,
                        imm     : dispatch_entry_i.imm,
                        rd_en   : dispatch_entry_i.rd_en
                    },
        rs1        : rob_entry_rs_t'{
                        present : rs1_forwarding.present,
                        tag     : rs1_forwarding.tag,
                        operand : rs1_forwarding.operand,

                        rs      : dispatch_entry_i.rs1
                    },
        rs2         : rob_entry_rs_t'{
                        present : rs2_forwarding.present,
                        tag     : rs2_forwarding.tag,
                        operand : rs2_forwarding.operand,

                        rs      : dispatch_entry_i.rs2
                    },
        rd          : rob_entry_rd_t'{
                        completed : dispatch_entry_i.ex.valid, // do not issue instr with exception to ex, direct complete
                        present   : 1'b0, 
                        rd        : dispatch_entry_i.rd,
                        result    : '0, // TODO
                        exception : dispatch_entry_i.ex, // TODO
                        resolved_branch: '0
                    }
    };
    // change renaming table for rd
    assign rob2rf_renaming_o = '{
        valid   : dispatch_entry_valid_i & rob_ready_o,
        rd      : dispatch_entry_i.rd,
        tag     : free_ptr,
        pc      : dispatch_entry_i.pc
    };

    // ---------------------
    // 2. Issue to EX stage
    // ---------------------
    logic [ROB_ENTRY_NUM-1:0] issue_fu_ready;
    generate
        for(i = 0; i < ROB_ENTRY_NUM; i++) begin
            always_comb begin : issue_fu_ready_comb
                issue_fu_ready[i] = 1'b0;
                case(rob_entry_q[i].opcode.fu)
                    ALU         :   issue_fu_ready[i] = ex_ready_i.alu_ready;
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
            assign issue_valid[i] =  rob_entry_q[i].dispatched
                                  & ~rob_entry_q[i].issued
                                  &  rob_entry_q[i].rs1.present
                                  &  rob_entry_q[i].rs2.present
                                  &  issue_fu_ready[i]
                                  & ~(rob_entry_q[i].opcode.fu inside { LOAD, STORE });  
        end
    endgenerate
    
    assign issue_valid_comb = (|issue_valid) && !flush_i;

    // always_comb begin : issue_index_comb
    //     priority case(issue_valid)
    //         8'b???????1: begin issue_index = 0; end
    //         8'b??????1?: begin issue_index = 1; end
    //         8'b?????1??: begin issue_index = 2; end
    //         8'b????1???: begin issue_index = 3; end
    //         8'b???1????: begin issue_index = 4; end
    //         8'b??1?????: begin issue_index = 5; end
    //         8'b?1??????: begin issue_index = 6; end
    //         default:     begin issue_index = 7; end
    //     endcase
    // end
    logic [ROB_ENTRY_NUM-2:0][ROB_ENTRY_NUM_INDEX-1:0] oldest_ptr_plusn; // plus 1 ~ ROB_ENTRY_NUM-1
    generate
        for(i = 0; i < ROB_ENTRY_NUM-1; i++) begin
            assign oldest_ptr_plusn[i] = oldest_ptr + (i[ROB_ENTRY_NUM_INDEX-1:0]+1);
        end
    endgenerate
    always_comb begin : issue_index_comb
        if(issue_valid[oldest_ptr_plusn[0]]) begin
            issue_index = oldest_ptr_plusn[0];
        end else if(issue_valid[oldest_ptr_plusn[1]]) begin
            issue_index = oldest_ptr_plusn[1];
        end else if(issue_valid[oldest_ptr_plusn[2]]) begin
            issue_index = oldest_ptr_plusn[2];

        end else if(issue_valid[oldest_ptr_plusn[3]]) begin
            issue_index = oldest_ptr_plusn[3];
        end else if(issue_valid[oldest_ptr_plusn[4]]) begin
            issue_index = oldest_ptr_plusn[4];
        end else if(issue_valid[oldest_ptr_plusn[5]]) begin
            issue_index = oldest_ptr_plusn[5];
        end else if(issue_valid[oldest_ptr_plusn[6]]) begin
            issue_index = oldest_ptr_plusn[6];

        end else begin
            issue_index = oldest_ptr;
        end
    end

    // output to ex
    logic [FU_NUM-1:0] issue_fu_valid; // ALU 0, MULT 1, BRANCH 2, LSU 3, CSR 4
    always_comb begin : fu_select
        is2ex_valid_o  = '0;
        issue_fu_valid = '0;
        if (issue_valid_comb) begin
            unique case (rob_entry_q[issue_index].opcode.fu)
                ALU: begin
                    is2ex_valid_o.alu_valid    = 1'b1;
                    issue_fu_valid[0]          = 1'b1;
                end
                MULT: begin
                    is2ex_valid_o.mult_valid   = 1'b1;
                    issue_fu_valid[1]          = 1'b1;
                end
                CTRL_FLOW: begin
                    is2ex_valid_o.branch_valid = 1'b1;
                    issue_fu_valid[2]          = 1'b1;
                end
                LOAD, STORE: begin
                    // is2ex_valid_o.lsu_valid    = 1'b1;
                    // issue_fu_valid[3]          = 1'b1;
                end
                CSR: begin // -1: issue csr inster when commit it, and we set the last FU is always CSR
                    // is2ex_valid_o.csr_valid    = 1'b1;
                    // issue_fu_valid[4]          = 1'b1;
                end
                default:;
            endcase
        end

        if(commit_a_csr_instr_en) begin
            is2ex_valid_o.csr_valid    = 1'b1;
        end

        if(commit_a_lsu_instr_en) begin
            is2ex_valid_o.lsu_valid    = 1'b1;
        end
    end

    generate
        // -1: issue csr instr when commit it, and we set the last FU is always CSR
        // -2: issue lsu instr when commit it, and we set the second last FU is always LSU
        for(i = 0; i < FU_NUM - 2; i++) begin 
            always_comb begin : is2ex_o_comb
                is2ex_o[i] = '0;
                if(issue_fu_valid[i]) begin
                    is2ex_o[i].fu           = rob_entry_q[issue_index].opcode.fu;
                    is2ex_o[i].ex           = rob_entry_q[issue_index].rd.exception;
                    is2ex_o[i].pc           = rob_entry_q[issue_index].opcode.pc;
                    is2ex_o[i].operator     = rob_entry_q[issue_index].opcode.operator;
                    is2ex_o[i].operand_a    = rob_entry_q[issue_index].rs1.operand;
                    is2ex_o[i].operand_b    = rob_entry_q[issue_index].rs2.operand;
                    is2ex_o[i].is_rvc       = rob_entry_q[issue_index].opcode.is_rvc;
                    is2ex_o[i].bp           = rob_entry_q[issue_index].opcode.bp;
                    is2ex_o[i].imm          = rob_entry_q[issue_index].opcode.imm;
                    is2ex_o[i].tag          = issue_index;
                end
            end
        end
    endgenerate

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

    always_comb begin : is2ex_o_lsu_comb
        is2ex_o[FU_NUM-2] = '0;
        if(commit_a_lsu_instr_en) begin
            is2ex_o[FU_NUM-2].fu           = rob_entry_q[oldest_ptr].opcode.fu;
            is2ex_o[FU_NUM-2].ex           = rob_entry_q[oldest_ptr].rd.exception;
            is2ex_o[FU_NUM-2].pc           = rob_entry_q[oldest_ptr].opcode.pc;
            is2ex_o[FU_NUM-2].operator     = rob_entry_q[oldest_ptr].opcode.operator;
            is2ex_o[FU_NUM-2].operand_a    = rob_entry_q[oldest_ptr].rs1.operand;
            is2ex_o[FU_NUM-2].operand_b    = rob_entry_q[oldest_ptr].rs2.operand;
            is2ex_o[FU_NUM-2].is_rvc       = rob_entry_q[oldest_ptr].opcode.is_rvc;
            is2ex_o[FU_NUM-2].bp           = rob_entry_q[oldest_ptr].opcode.bp;
            is2ex_o[FU_NUM-2].imm          = rob_entry_q[oldest_ptr].opcode.imm;
            is2ex_o[FU_NUM-2].tag          = oldest_ptr;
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
    assign commit_a_lsu_instr_en = rob_entry_q[oldest_ptr].dispatched & ~flush_i &
                                    (
                                        rob_entry_q[oldest_ptr].opcode.fu inside { LOAD, STORE }    // lsu instr
                                    &   ~rob_entry_q[oldest_ptr].rd.exception.valid          // not issue instr with exception
                                    );
    assign commit_a_lsu_instr_finish_en = commit_a_lsu_instr_en & 
                                    (
                                        ( rob_entry_q[oldest_ptr].opcode.fu inside { STORE } & ex_ready_i.lsu_ready )
                                      | (
                                          rob_entry_q[oldest_ptr].opcode.fu inside { LOAD }  & ex2wb_i[FU_NUM-2].valid 
                                        & (ex2wb_i[FU_NUM-2].tag == oldest_ptr)
                                        )
                                    );

    // judge commit valid on oldest ptr
    assign commit_valid = rob_entry_q[oldest_ptr].dispatched 
                        & (rob_entry_q[oldest_ptr].issued | commit_a_csr_instr_finish_en | commit_a_lsu_instr_finish_en)
                        & rob_entry_q[oldest_ptr].rs1.present
                        & rob_entry_q[oldest_ptr].rs2.present
                        & (rob_entry_q[oldest_ptr].rd.completed | commit_a_csr_instr_finish_en | commit_a_lsu_instr_finish_en)
                        & (~rob_entry_q[oldest_ptr].rd.exception.valid | commit_a_csr_instr_finish_en | commit_a_lsu_instr_finish_en)
                        & ~flush_i;

    // output to register to write back, also do forwarding when CSR operation && LOAD operation need to write gpr
    always_comb begin : rob2regfile_comb
        rob2rf_commit_o   = '0;
        resolved_branch_o = '0;
        if((commit_valid && (!rob_empty_en))) begin
            rob2rf_commit_o = '{
                wb_valid    :  (        rob_entry_q[oldest_ptr].rd.present 
                                    || (
                                            commit_a_csr_instr_finish_en 
                                        &&  rob_entry_q[oldest_ptr].opcode.rd_en
                                        &&  !rob_entry_q[oldest_ptr].rd.exception.valid
                                        &&  !ex2wb_i[FU_NUM-1].ex.valid
                                        ) 
                                    || (
                                            commit_a_lsu_instr_finish_en
                                        &&  rob_entry_q[oldest_ptr].opcode.rd_en
                                        &&  !rob_entry_q[oldest_ptr].rd.exception.valid
                                        &&  !ex2wb_i[FU_NUM-2].ex.valid
                                        )
                                ) 
                            && !rob_entry_q[oldest_ptr].rd.exception.valid,
                wb_data     :  (    commit_a_csr_instr_finish_en ? ex2wb_i[FU_NUM-1].data 
                                :   commit_a_lsu_instr_finish_en ? ex2wb_i[FU_NUM-2].data 
                                :   rob_entry_q[oldest_ptr].rd.result
                                ),
                wb_rd       : rob_entry_q[oldest_ptr].rd.rd,

                pc          : rob_entry_q[oldest_ptr].opcode.pc,
                tag         : oldest_ptr
            };
            resolved_branch_o = rob_entry_q[oldest_ptr].rd.resolved_branch;
        end
    end

    // output to frontend RAS for branch predictor
    logic is_call;
    logic is_ret;
    assign is_call =    rob_entry_q[oldest_ptr].opcode.fu inside {CTRL_FLOW} 
                     && rob_entry_q[oldest_ptr].opcode.operator inside {JALR, ADD} // jalr or jal
                     && rob_entry_q[oldest_ptr].rd.rd inside {5'd1, 5'd5};      
    assign is_ret  =    rob_entry_q[oldest_ptr].opcode.operator inside {JALR} // only jalr
                     && rob_entry_q[oldest_ptr].rs1.rs inside {5'd1, 5'd5}
                     && rob_entry_q[oldest_ptr].rs1.rs != rob_entry_q[oldest_ptr].rd.rd;

    assign rob2ras_commit_o = rob2ras_commit_t'{
            valid           : commit_valid && !rob_empty_en,
            is_call         : is_call,
            is_ret          : is_ret,
            target_address  : is_call ? rob_entry_q[oldest_ptr].rd.result 
                                      : rob_entry_q[oldest_ptr].rs1.operand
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
            if(free_ptr_inc_en) begin
                rob_entry_q[free_ptr] <= rob_entry_new_d;
            end
            // 2. Issue
            if(issue_valid_comb && (!rob_empty_en)) begin
                rob_entry_q[issue_index].issued <= 1'b1;

                // TODO, this is a workqround, that complete a store when it commit, because stores don't need to wb, but can't handle store exception in this way
                // if(rob_entry_q[issue_index].opcode.fu inside {STORE}) begin
                //     rob_entry_q[issue_index].rd.completed <= 1'b1;
                // end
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
            if(oldest_ptr_inc_en) begin
                rob_entry_q[oldest_ptr].dispatched <= 1'b0;
            end
        end
    end

    // ---------------------
    // free/oldest ptr, free_cnt ff update
    // ---------------------
    assign free_ptr_inc_en      = dispatch_entry_valid_i && rob_ready_o;
    assign oldest_ptr_inc_en    = commit_valid && (!rob_empty_en);

    always_ff @(posedge clk_i or negedge rst_ni) begin : free_ptr_update
        if(!rst_ni) begin
            free_ptr    <= '0;
        end else if(flush_i) begin
            free_ptr    <= '0;
        end else if(free_ptr_inc_en) begin
            free_ptr    <= free_ptr + 1;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : oldest_ptr_update
        if(!rst_ni) begin
            oldest_ptr  <= '0;
        end else if(flush_i) begin
            oldest_ptr  <= '0;
        end else if(oldest_ptr_inc_en) begin
            oldest_ptr  <= oldest_ptr_plusn[0];
        end
    end

    assign free_cnt_diff = free_ptr_inc_en & oldest_ptr_inc_en ? '0
                         : (free_ptr_inc_en ? -1 : 1);
    assign free_cnt_d = free_cnt_q + free_cnt_diff;
    
    always_ff @(posedge clk_i or negedge rst_ni) begin : cnt_update
        if(!rst_ni) begin
            free_cnt_q    <= ROB_ENTRY_NUM;
        end else if(flush_i) begin
            free_cnt_q    <= ROB_ENTRY_NUM;
        end else if(free_ptr_inc_en || oldest_ptr_inc_en) begin
            free_cnt_q <= free_cnt_d;
        end
    end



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

    logic [riscv_pkg::VLEN-1:0] wb_pc;
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if(!rst_ni) begin
            wb_pc <= 'h80000000;
        end else if(oldest_ptr_inc_en) begin
            wb_pc <= rob_entry_q[oldest_ptr].opcode.pc;
        end
    end

endmodule