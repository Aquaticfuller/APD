
module ex_stage 
import riscv_pkg::*;
import apd_pkg::*; 
#(
)(
    input  logic                    clk_i,
    input  logic                    rst_ni,
    input  logic                    flush_i,
   

    // from ISSUE
    input  fu_data_t [FU_NUM-1:0] is_entry_i, // ALU, MULT, BRANCH, LSU, CSR
    input  fu_valid_t             is_entry_valid_i,
    output fu_ready_t             ex_ready_o,
    // to ISSUE for write back
    output ex2wb_t   [FU_NUM-1:0] ex2rob_o,
    
    // to CSR
    output fu_data_t            csr_data_o,
    input  riscv_pkg::xlen_t    csr_result_i,   // data from csr to write in gpr
    input  exception_t          csr_exception_i,
    
    // mmu interface
    output lsu_req_lsu2mmu_t    lsu2mmu_o,
    input  lsu_req_mmu2lsu_t    mmu2lsu_i,
    output logic                sfence_vma_en_o,
    input  logic                en_ld_st_translation_i,

    // to/from memory
    output dcache_req_lsu2dc_t     lsu2dc_o,
    output logic                   dc_fence_o,
    input  dcache_req_dc2lsu_t     dc2lsu_i, // its vaddr not used yet
    
    // for CSR
    input  logic[riscv_pkg::VLEN-1:0] boot_addr_i, // Address from which to start booting, mtvec is set to the same address
    input  logic[riscv_pkg::XLEN-1:0] hart_id_i   // Hart id in a multicore environment (reflected in a CSR)
);

    // ---------------
    // Function units
    // ---------------
    riscv_pkg::xlen_t mult_result, lsu_result, csr_result; 
    riscv_pkg::xlen_t [ALU_NUM-1:0] alu_result;
    logic mult_valid;
    logic mult_ready;
    logic lsu_valid; // load valid
    logic lsu_ready;
    logic [riscv_pkg::VLEN-1:0] branch_result_rd; 
    exception_t     lsu_exception;
    bp_resolve_t    resolved_branch;

    fu_data_t[ALU_NUM-1:0] alu_data_pipe;
    logic    [ALU_NUM-1:0] alu_data_pipe_valid;
    fu_data_t mult_data_pipe;
    logic     mult_data_pipe_valid;
    fu_data_t branch_data_pipe;
    logic     branch_data_pipe_valid;
    fu_data_t lsu_data_pipe;
    logic     lsu_data_pipe_valid;
    fu_data_t csr_data_pipe;
    logic     csr_data_pipe_valid;

    logic l1d_in_fence_en, l2_in_fence_en;
    logic fence_en, sfence_vma_en;
    
    
    // pipeline register
    // fu_data_t  ex_entry_d, ex_entry_q, ex_entry_in_fun;
    // logic ex_entry_valid_d, ex_entry_valid_q, ex_entry_valid_in_fun;
    // assign ex_entry_d       = is_entry_i;
    // assign ex_entry_valid_d = is_entry_valid_i;
    // assign ex_entry_in_fun          = ex_ready_o ? ex_entry_d : ex_entry_q;
    // assign ex_entry_valid_in_fun    = ex_ready_o ? ex_entry_valid_d : ex_entry_valid_q;
    // always_ff @(posedge clk_i or negedge rst_ni) begin : ex_entry_ff
    //     if(~rst_ni) begin
    //         ex_entry_q          <= '0;
    //         ex_entry_valid_q    <= '0;
    //     end else if(flush_i) begin
    //         ex_entry_q          <= '0;
    //         ex_entry_valid_q    <= '0;
    //     end else if(is_entry_valid_i && ex_ready_o) begin
    //         ex_entry_q          <= ex_entry_d;
    //         ex_entry_valid_q    <= ex_entry_valid_d;
    //     end else if(ex_ready_o && !is_entry_valid_i) begin
    //         ex_entry_q          <= '0;
    //         ex_entry_valid_q    <= '0;
    //     end
    // end
    
    assign ex_ready_o = '{
        // alu_ready       : 1'b1,
        default         : 1'b1,
        mult_ready      : mult_ready,
        branch_ready    : 1'b1,
        lsu_ready       : lsu_ready,
        csr_ready       : fence_en ? !l1d_in_fence_en : 1'b1
    };
    
    // -------------
    // output to ROB
    // -------------
    // ALU, MULT, BRANCH, LSU, CSR
    // alu
    genvar i;
    generate
        for(i = 0; i < ALU_NUM; i++) begin
            assign ex2rob_o[i] = ex2wb_t'{
                valid   : is_entry_valid_i.alu_valid[i],
                data    : alu_result[i],
                ex      : '0,
                resolved_branch : '0,
                tag     : alu_data_pipe[i].tag,
                pc      : alu_data_pipe[i].pc
            };
        end
    endgenerate
    
    // mult
    assign ex2rob_o[ALU_NUM] = ex2wb_t'{
        valid   : mult_valid,
        data    : mult_result,
        ex      : '0,
        resolved_branch : '0,
        tag     : mult_data_pipe.tag,
        pc      : mult_data_pipe.pc
    };
    // branch
    assign ex2rob_o[ALU_NUM+1] = ex2wb_t'{
        valid   : is_entry_valid_i.branch_valid,
        data    : branch_result_rd,
        ex      : '0,
        resolved_branch : resolved_branch,
        tag     : branch_data_pipe.tag,
        pc      : branch_data_pipe.pc
    };
    // lsu
    assign ex2rob_o[FU_NUM-2] = ex2wb_t'{
        valid   : (lsu_valid && lsu_data_pipe.fu inside { LOAD }) || lsu_exception.valid,
        data    : lsu_result,
        ex      : lsu_exception,
        resolved_branch : '0,
        tag     : lsu_data_pipe.tag,
        pc      : lsu_data_pipe.pc
    };
    // csr
    assign ex2rob_o[FU_NUM-1] = ex2wb_t'{
        valid   : is_entry_valid_i.csr_valid,
        data    : csr_result,
        ex      : csr_exception_i,
        resolved_branch : '0,
        tag     : csr_data_pipe.tag,
        pc      : csr_data_pipe.pc
    };
    // assign commit_valid = !flush_i && (
    //                                         ex_entry_in_fun.fu inside { MULT } ? mult_valid :
    //                                         ex_entry_in_fun.fu inside { LOAD } ? (lsu_valid || lsu_exception.valid) : is_entry_valid_i
    //                                     )
    //                                  && !(ex_entry_in_fun.fu inside { NONE } && (|ex_entry_in_fun.fu_valid == 0) && ex_entry_in_fun.ex.valid == 0);

    // assign ex2rob_o.valid = commit_valid;
    // assign ex2rob_o.pc    = ex_entry_in_fun.pc;
    // assign ex2rob_o.tag   = ex_entry_in_fun.tag;
    
    // always_comb begin : wb_we_mux_comb
    //     case(ex_entry_in_fun.fu)
    //         LOAD:begin
    //                 ex2rob_o.data  = lsu_result;
    //              end
    //         ALU: begin
    //                 ex2rob_o.data  = alu_result;
    //              end
    //         MULT: begin
    //                 ex2rob_o.data  = mult_result;
    //             end
    //         CTRL_FLOW: begin
    //                 if(ex_entry_in_fun.rd_en) begin // for jal, jalr // write pc+4/2 into rd
    //                     ex2rob_o.data  = branch_result_rd;
    //                 end
    //             end
    //         CSR: begin
    //            ex2rob_o.data  = csr_result;
    //         end
    //         default:;
    //     endcase
    // end

    // always_comb begin : wb_ex_mux_comb
    //     case(ex_entry_in_fun.fu)
    //         LOAD, 
    //         STORE:begin
    //                 ex2rob_o.ex  = lsu_exception;
    //              end
    //         CSR: begin
    //                 ex2rob_o.ex  = csr_exception_i;
    //             end
    //         default:begin
    //                 ex2rob_o.ex  = '0;
    //         end
    //     endcase
    // end
   
    
    // --------------------------------------
    // ALU latency 1 cycle, all combinational
    // --------------------------------------
    fu_data_t [ALU_NUM-1:0] alu_data_in_func;
    
    generate
        for(i = 0; i < ALU_NUM; i++) begin
            assign alu_data_in_func[i] = is_entry_valid_i.alu_valid[i] ? is_entry_i[i] : '0;

            ex_pipeline_reg alu_reg
            (
                .clk_i              ( clk_i         ),
                .rst_ni             ( rst_ni        ),
                .flush_i            ( flush_i       ),
            
                // from ISSUE
                .is_entry_i         ( is_entry_i[i]     ),
                .is_entry_valid_i   ( is_entry_valid_i.alu_valid[i]  ),
                .fu_ready_i         ( '1                ), // alu always ready
                // to EX
                .ex_entry_valid_in_fun_o ( alu_data_pipe_valid[i] ),
                .ex_entry_in_fun_o  ( alu_data_pipe[i]     )
            );

            alu alu_u (
                .fu_data_i          ( alu_data_in_func[i] ),
                .result_o           ( alu_result[i]        )
            );
        end
    endgenerate

    
    // ------------------------------------
    // MUL DIV dynamic latency, handshake 
    // ------------------------------------
    fu_data_t mult_data_in_func;
    assign mult_data_in_func = is_entry_valid_i.mult_valid ? is_entry_i[ALU_NUM] : '0;
    ex_pipeline_reg mult_reg
    (
        .clk_i              ( clk_i         ),
        .rst_ni             ( rst_ni        ),
        .flush_i            ( flush_i       ),
    
        // from ISSUE
        .is_entry_i         ( is_entry_i[ALU_NUM]     ),
        .is_entry_valid_i   ( is_entry_valid_i.mult_valid  ),
        .fu_ready_i         ( mult_ready        ), 
        // to EX
        .ex_entry_valid_in_fun_o ( mult_data_pipe_valid ),
        .ex_entry_in_fun_o  ( mult_data_pipe    )
    );

    mult mult_u (
        .clk_i      ( clk_i             ),
        .rst_ni     ( rst_ni            ),
        .flush_i    ( flush_i           ),
        .fu_data_i  ( mult_data_in_func ),
        .mult_valid_i( is_entry_valid_i.mult_valid ),
        .result_o   ( mult_result       ),
        .mult_valid_o( mult_valid       ),
        .mult_ready_o( mult_ready       )
    );
    
    // -----------
    // Branch Unit, branch, jump. latency 1 cycle, all combinational
    // -----------
    logic     branch_res; // branch comparison result

    fu_data_t branch_data_in_func;
    assign branch_data_in_func = is_entry_i[ALU_NUM+1];

    ex_pipeline_reg branch_reg
    (
        .clk_i              ( clk_i         ),
        .rst_ni             ( rst_ni        ),
        .flush_i            ( flush_i       ),
    
        // from ISSUE
        .is_entry_i         ( is_entry_i[ALU_NUM+1] ),
        .is_entry_valid_i   ( is_entry_valid_i.branch_valid ),
        .fu_ready_i         ( '1            ), // branch unit always ready
        // to EX
        .ex_entry_valid_in_fun_o ( branch_data_pipe_valid ),
        .ex_entry_in_fun_o  ( branch_data_pipe )
    );
    
    branch_compare branch_compare_u (
        .fu_data_i          ( branch_data_in_func ),
        .alu_branch_res_o   ( branch_res        )
    );
    branch_unit branch_unit_u (
        .fu_data_i      ( branch_data_in_func   ),
        .pc_i           ( branch_data_in_func.pc ),
        .is_compressed_instr_i( branch_data_in_func.is_rvc ),
        .fu_valid_i     ( '1                ), // TODO
        .branch_valid_i ( is_entry_valid_i.branch_valid ),
        .branch_comp_res_i( branch_res          ),
        
        .branch_result_o ( branch_result_rd     ),
        .branch_predict_i ( branch_data_in_func.bp ),
        .resolved_branch_o ( resolved_branch    ) // TODO, move result to rob
    );
    
    // ----------------
    // Load Store Unit dynamic latency, handshake 
    // ----------------
    fu_data_t   lsu_data_in_func;
    assign lsu_data_in_func = is_entry_valid_i.lsu_valid ? is_entry_i[FU_NUM-2] : '0;

    ex_pipeline_reg lsu_reg
    (
        .clk_i              ( clk_i         ),
        .rst_ni             ( rst_ni        ),
        .flush_i            ( flush_i       ),
    
        // from ISSUE
        .is_entry_i         ( is_entry_i[FU_NUM-2] ),
        .is_entry_valid_i   ( is_entry_valid_i.lsu_valid ),
        .fu_ready_i         ( lsu_ready     ), 
        // to EX
        .ex_entry_valid_in_fun_o ( lsu_data_pipe_valid ),
        .ex_entry_in_fun_o  ( lsu_data_pipe )
    );


    // 1. address generation unit
    logic [riscv_pkg::VLEN-1:0]   lsu_vaddr;
    logic                         lsu_overflow;
    agu agu_u (
        .operand_a      ( lsu_data_in_func.operand_a    ),
        .imm            ( lsu_data_in_func.imm          ),
        .vaddr_o        ( lsu_vaddr             ),
        .overflow_o     ( lsu_overflow          )
    );

    // 2. load store unit
    logic       lsu_rw_en;
    logic       lsu_valid_en;
    ls_length_t lsu_req_length;
    logic       lsu_load_signed_en;
    // logic       fence_en, sfence_vma_en;
    
    assign lsu_rw_en    = (lsu_data_in_func.fu == STORE);
    assign lsu_valid_en = is_entry_valid_i.lsu_valid;
    always_comb begin: lsu_input_comb
       unique case(lsu_data_in_func.operator)
            LD, SD:         
                lsu_req_length = L64;
            LW, LWU, SW:
                lsu_req_length = L32;
            LH, LHU, SH:
                lsu_req_length = L16;
            default : //LB, SB, LBU:
                lsu_req_length = L8;
       endcase 
    end
    assign lsu_load_signed_en = ~(lsu_data_in_func.operator inside {LWU, LHU, LBU});
    

    load_store_unit #(
        .DATAWIDTH  ( riscv_pkg::XLEN                       ),
        .LINEWIDTH  ( apd_pkg::ApdDefaultConfig.DCacheWidth ),
        .VADDRWIDTH ( riscv_pkg::VLEN                       ),
        .PADDRWIDTH ( riscv_pkg::PLEN                       )
    ) load_store_unit_u (
        .clk_i              ( clk_i                 ),
        .rst_ni             ( rst_ni                ),
        // to / from ex
        .rw_en_i            ( lsu_rw_en             ),
        .req_valid_i        ( lsu_valid_en          ),
        .req_length_i       ( lsu_req_length        ), // L8, L16, L32, L64
        .load_signed_i      ( lsu_load_signed_en    ),
        .dm_addr_i          ( lsu_vaddr             ),
        .data_i             ( lsu_data_in_func.operand_b ),
        .fence_en_i         ( fence_en              ),
        .result_o           ( lsu_result            ),
        .lsu_exception_o    ( lsu_exception         ),
        .load_finish_o      ( lsu_valid             ),
        .lsu_ready_o        ( lsu_ready             ),
        .l1d_in_fence_en_o  ( l1d_in_fence_en       ),
        .l2_in_fence_en_o   ( l2_in_fence_en        ),
        // mmu interface
        .lsu2mmu_o          ( lsu2mmu_o             ),
        .mmu2lsu_i          ( mmu2lsu_i             ),
        .en_ld_st_translation_i ( en_ld_st_translation_i ),
        // to / from mem
        .lsu2dc_o           ( lsu2dc_o              ),
        .dc2lsu_i           ( dc2lsu_i              )
    );
    assign dc_fence_o   = lsu2dc_o.fence;

    // --------
    // CSR, csr read & write, latency 1 cycle
    // --------
    fu_data_t   csr_data_in_func;
    assign csr_data_in_func = is_entry_valid_i.csr_valid ? is_entry_i[FU_NUM-1] : '0;
    ex_pipeline_reg csr_reg
    (
        .clk_i              ( clk_i         ),
        .rst_ni             ( rst_ni        ),
        .flush_i            ( flush_i       ),
    
        // from ISSUE
        .is_entry_i         ( is_entry_i[FU_NUM-1] ),
        .is_entry_valid_i   ( is_entry_valid_i.csr_valid ),
        .fu_ready_i         ( '1            ), // csr regfile is always ready 
        // to EX
        .ex_entry_valid_in_fun_o ( csr_data_pipe_valid ),
        .ex_entry_in_fun_o  ( csr_data_pipe )
    );

    // assign csr_data     = lsu_exception.valid ? '{fu_valid: '{csr_valid: 1'b1, default: '0}, ex: lsu_exception, pc: lsu_data.pc, default: '0} 
    //                     : (is_entry_i.fu_valid.csr_valid && is_entry_valid_i && ex_ready_o ? is_entry_i  : '0);
    assign csr_data_o   = csr_data_in_func;
    assign csr_result   = csr_result_i;

    generate
        if(UNCACHED) begin
            assign fence_en      = 0;
        end else begin
            assign fence_en      = csr_data_in_func.operator inside {FENCE};
        end
    endgenerate
    
    assign sfence_vma_en = csr_data_in_func.operator inside {SFENCE_VMA};
    assign sfence_vma_en_o = sfence_vma_en;


    // always @(*) begin
    //     if(csr_data.ex.valid && csr_data.ex.cause == INSTR_PAGE_FAULT)begin
    //         $display("INSTR_PAGE_FAULT, pc: 0x%x", csr_data.pc);
    //     end
    //     if(csr_data.ex.valid && csr_data.ex.cause == LOAD_PAGE_FAULT)begin
    //         $display("LOAD_PAGE_FAULT, pc: 0x%x", csr_data.pc);
    //     end
    //     if(csr_data.ex.valid && csr_data.ex.cause == STORE_PAGE_FAULT)begin
    //         $display("STORE_PAGE_FAULT, pc: 0x%x", csr_data.pc);
    //     end
    // end
//    logic [63:0] mcycle;
//    always_ff @(posedge clk_i or negedge rst_ni) begin
//       if(!rst_ni) begin
//            mcycle <= '0;
//       end else begin
//            mcycle <= mcycle + 1;
//       end
//   end
//   
//   always_comb begin: read_mcycle_comb
//       csr_result = '0;
//       if( csr_data.fu == CSR 
//           && csr_data.operator == CSR_READ
//           && csr_data.operand_b[11:0] == CSR_MCYCLE
//       ) begin
//           csr_result = mcycle;
//       end
//   end
   
   




//    csr_buffer csr_buffer_u (
//        .clk_i              ( clk_i                 ),
//        .rst_ni             ( rst_ni                ),
//        .flush_i            ( flush_i               ),
//        .fu_data_i(fu_data_i),
//        .csr_ready_o(csr_ready_o),
//        .csr_valid_i(csr_valid_i),
//        .csr_result_o(csr_result_o),
//        .csr_commit_i(csr_commit_i),
//        .csr_addr_o(csr_addr_o)
//    );
endmodule