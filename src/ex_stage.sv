
module ex_stage 
import riscv_pkg::*;
import apd_pkg::*; 
#(
)(
    input  logic                    clk_i,
    input  logic                    rst_ni,
    input  logic                    flush_i,
   

    // from ISSUE
    input  fu_data_t            is_entry_i,
    input  logic                is_entry_valid_i,
    output logic                ex_ready_o,
    
    // to COMMIT
    input  logic                ma_ready_i,
    
    // to ISSUE for write back
    output ex2wb_t              ex2wb_o,
    
    // to ISSUE for commit
    output logic                commit_valid_o,
    
    // to control for flush
    output bp_resolve_t         resolved_branch_o,
    output logic                resolved_branch_valid_o,

    output logic                csr_flush_o, // exception or csr flush when some csrs are writed
    output logic [riscv_pkg::VLEN-1:0] csr_flush_pc_o,
    
    // to/from memory
    output dcache_req_lsu2dc_t     lsu2dc_o,
    input  dcache_req_dc2lsu_t     dc2lsu_i, // its vaddr not used yet
    
    // for CSR
    input  logic[riscv_pkg::VLEN-1:0] boot_addr_i, // Address from which to start booting, mtvec is set to the same address
    input  logic[riscv_pkg::XLEN-1:0] hart_id_i   // Hart id in a multicore environment (reflected in a CSR)
);

    // ---------------
    // Function units
    // ---------------
    logic alu_branch_res; // branch comparison result
    riscv_pkg::xlen_t alu_result, mult_result, lsu_result, csr_result; 
    logic mult_valid;
    logic mult_ready;
    logic lsu_valid; // load valid
    logic lsu_ready;
    logic [riscv_pkg::VLEN-1:0] branch_result_rd; 
    logic need_wb;
    
    // pipeline register
    fu_data_t  ex_entry_d, ex_entry_q, ex_entry_in_fun;
    logic ex_entry_valid_d, ex_entry_valid_q, ex_entry_valid_in_fun;
    assign ex_entry_d       = is_entry_i;
    assign ex_entry_valid_d = is_entry_valid_i;
    assign ex_entry_in_fun          = ex_ready_o ? ex_entry_d : ex_entry_q;
    assign ex_entry_valid_in_fun    = ex_ready_o ? ex_entry_valid_d : ex_entry_valid_q;
    always_ff @(posedge clk_i or negedge rst_ni) begin : ex_entry_ff
        if(~rst_ni) begin
            ex_entry_q          <= '0;
            ex_entry_valid_q    <= '0;
        end else if(flush_i) begin
            ex_entry_q          <= '0;
            ex_entry_valid_q    <= '0;
        end else if(is_entry_valid_i && ex_ready_o) begin
            ex_entry_q          <= ex_entry_d;
            ex_entry_valid_q    <= ex_entry_valid_d;
        end else if(ex_ready_o && !is_entry_valid_i) begin
            ex_entry_q          <= '0;
            ex_entry_valid_q    <= '0;
        end
    end
    
    assign ex_ready_o = mult_ready && lsu_ready;
    
    assign commit_valid_o = !flush_i && ((ex_entry_in_fun.fu inside { MULT }) ? mult_valid : is_entry_valid_i);

    assign ex2wb_o.wb_valid = need_wb && commit_valid_o && ex_entry_in_fun.rd_en;
    assign ex2wb_o.wb_rd    = ex_entry_in_fun.rd;
    assign ex2wb_o.wb_rd_en = ex_entry_in_fun.rd_en;
    assign ex2wb_o.pc       = ex_entry_in_fun.pc;
    assign ex2wb_o.ex_rd_q      = ex_entry_q.rd;
    assign ex2wb_o.ex_rd_en_q   = ex_entry_q.rd_en;
    
    always_comb begin : wb_mux_comb
        need_wb = 1'b0;
        case(ex_entry_in_fun.fu)
            LOAD:begin
                    ex2wb_o.wb_data  = lsu_result;
                    need_wb = lsu_valid;
                 end
            ALU: begin
                    ex2wb_o.wb_data  = alu_result;
                    need_wb = 1'b1;
                 end
            MULT: begin
                    ex2wb_o.wb_data  = mult_result;
                    need_wb = mult_valid;
                end
            CTRL_FLOW: begin
                    if(ex_entry_in_fun.rd_en) begin // for jal, jalr // write pc+4/2 into rd
                        ex2wb_o.wb_data  = branch_result_rd;
                        need_wb = 1'b1;
                    end
                end
            CSR: begin
               ex2wb_o.wb_data  = csr_result;
               need_wb = 1'b1;
            end
            default:;
        endcase
    end
   
    
    // --------------------------------------
    // ALU latency 1 cycle, all combinational
    // --------------------------------------
    fu_data_t alu_data;
    assign alu_data = (is_entry_i.fu_valid.alu_valid || is_entry_i.fu_valid.branch_valid) && is_entry_valid_i ? is_entry_i  : '0;
    alu alu_u (
        .clk_i,
        .rst_ni,
        .fu_data_i          ( alu_data          ),
        .result_o           ( alu_result        ),
        .alu_branch_res_o   ( alu_branch_res    )
    );
    
    // ------------------------------------
    // MUL DIV dynamic latency, handshake 
    // ------------------------------------
    fu_data_t mult_data;
    assign mult_data  = is_entry_i.fu_valid.mult_valid && is_entry_valid_i ? is_entry_i  : '0;
    mult mult_u (
        .clk_i      ( clk_i             ),
        .rst_ni     ( rst_ni            ),
        .flush_i    ( flush_i           ),
        .fu_data_i  ( mult_data         ),
        .mult_valid_i( is_entry_i.fu_valid.mult_valid ),
        .result_o   ( mult_result),
        .mult_valid_o( mult_valid       ),
        .mult_ready_o( mult_ready       )
    );
    
    // -----------
    // Branch Unit, branch, jump
    // -----------
    assign resolved_branch_valid_o = is_entry_valid_i && ex_ready_o;;
    branch_unit branch_unit_u (
        .clk_i          ( clk_i             ),
        .rst_ni         ( rst_ni            ),
        .fu_data_i      ( is_entry_i        ),
        .pc_i           ( is_entry_i.pc     ),
        .is_compressed_instr_i( is_entry_i.is_rvc ),
        .fu_valid_i     ( '1                ), // TODO
        .branch_valid_i ( is_entry_i.fu_valid.branch_valid),
        .branch_comp_res_i( alu_branch_res  ),
        
        .branch_result_o( branch_result_rd  ),
        .branch_predict_i(is_entry_i.bp     ),
        .resolved_branch_o(resolved_branch_o)
    );
    
    // ----------------
    // Load Store Unit
    // ----------------
    fu_data_t lsu_data;
    assign lsu_data  = is_entry_i.fu_valid.lsu_valid && is_entry_valid_i ? is_entry_i  : '0;
    
    // 1. address generation unit
    logic [riscv_pkg::VLEN-1:0]   lsu_vaddr;
    logic                         lsu_overflow;
    agu agu_u (
        .operand_a      ( lsu_data.operand_a    ),
        .imm            ( lsu_data.imm          ),
        .vaddr_o        ( lsu_vaddr             ),
        .overflow_o     ( lsu_overflow          )
    );
    

    // 2. load store unit
    logic       lsu_rw_en;
    logic       lsu_valid_en;
    ls_length_t lsu_req_length;
    logic       lsu_load_signed_en;
    
    
    assign lsu_rw_en    = (lsu_data.fu == STORE);
    assign lsu_valid_en = lsu_data.fu_valid.lsu_valid;
    always_comb begin: lsu_input_comb
       unique case(lsu_data.operator)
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
    assign lsu_load_signed_en = ~(lsu_data.operator inside {LWU, LHU, LBU});
    

    load_store_unit #(
        .DATAWIDTH  ( riscv_pkg::XLEN                       ),
        .LINEWIDTH  ( apd_pkg::ApdDefaultConfig.DCacheWidth ),
        .VADDRWIDTH ( riscv_pkg::VLEN                       ),
        .PADDRWIDTH ( riscv_pkg::PLEN                       )
    ) load_store_unit_instance (
        .clk_i              ( clk_i                 ),
        .rst_ni             ( rst_ni                ),
        // to / from ex
        .rw_en_i            ( lsu_rw_en             ),
        .rw_valid_i         ( lsu_valid_en          ),
        .req_length_i       ( lsu_req_length        ), // L8, L16, L32, L64
        .load_signed_i      ( lsu_load_signed_en    ),
        .dm_addr_i          ( lsu_vaddr             ),
        .data_i             ( lsu_data.operand_b    ),
        .result_o           ( lsu_result            ),
        .load_finish_o      ( lsu_valid             ),
        .lsu_ready_o        ( lsu_ready             ),
        // to / from mem
        .lsu2dc_o           ( lsu2dc_o              ),
        .dc2lsu_i           ( dc2lsu_i              )
    );
    
    // --------
    // CSR 
    // --------
    fu_data_t csr_data;
    assign csr_data  = is_entry_i.fu_valid.csr_valid && is_entry_valid_i ? is_entry_i  : '0;
    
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
   
   
    logic                  flush_o;
    logic                  halt_csr_o; // halt requested
    
    exception_t            csr_exception_o; // attempts to access a CSR without appropriate privilege
    // level or to write  a read-only register also
    // raises illegal instruction exceptions.
    // Interrupts/Exceptions
    logic  [riscv_pkg::VLEN-1:0] epc_o; // the exception PC to PC Gen; the correct CSR (mepc; sepc) is set accordingly
    logic                  eret_o; // Return from exception; set the PC of epc_o
    logic  [riscv_pkg::VLEN-1:0] trap_vector_base_o; // base of exception vector; correct CSR is (mtvec; stvec)
    riscv_pkg::priv_lvl_t      priv_lvl_o; // Current privilege level the CPU is in
    // Decoder
    irq_ctrl_t             irq_ctrl_o; // interrupt management to id stage
    // MMU
    logic                  en_translation_o; // enable VA translation
    logic                  en_ld_st_translation_o; // enable VA translation for load and stores
    riscv_pkg::priv_lvl_t      ld_st_priv_lvl_o; // Privilege level at which load and stores should happen
    logic                  sum_o;
    logic                  mxr_o;
    logic[riscv_pkg::PPNW-1:0] satp_ppn_o;
    logic [16-1:0] asid_o;
    // Virtualization Support
    logic                  tvm_o; // trap virtual memory
    logic                  tw_o; // timeout wait
    logic                  tsr_o; // trap sret
    // Caches
    logic                  icache_en_o; // L1 ICache Enable
    logic                  dcache_en_o; // L1 DCache Enable
    // Performance Counter
    logic  [4:0]           perf_addr_o; // read/write address to performance counter module (up to 29 aux counters possible in riscv encoding.h)
    logic[riscv_pkg::XLEN-1:0] perf_data_o; // write data to performance counter module
    logic                  perf_we_o;
    // PMPs
    riscv_pkg::pmpcfg_t [15:0] pmpcfg_o; // PMP configuration containing pmpcfg for max 16 PMPs
    logic [15:0][riscv_pkg::PLEN-3:0] pmpaddr_o; // PMP addresses
   
   
   
   csr_regfile #(
       .AsidWidth       ( riscv_pkg::ASIDW ),
       .NrCommitPorts   ( 2  ),
       .NrPMPEntries    ( 8  )
   ) csr_regfile_u (
       .clk_i           ( clk_i             ),
       .rst_ni          ( rst_ni            ),
       .time_irq_i      ( '0                ), 
       .flush_o         ( flush_o           ), // TODO
       .halt_csr_o      ( halt_csr_o        ), // TODO, wfi
       .commit_ack_i    ( commit_valid_o    ),
       .boot_addr_i     ( boot_addr_i       ),
       .hart_id_i       ( hart_id_i         ),
       .ex_i            ( csr_data.ex       ), 
       .csr_op_i        ( csr_data.operator ),
       .csr_addr_i      ( csr_data.operand_b[11:0]),
       .csr_wdata_i     ( csr_data.operand_a),
       .csr_rdata_o     ( csr_result        ),
       .pc_i            ( csr_data.pc       ),
       .csr_exception_o ( csr_exception_o   ),
       .epc_o           ( epc_o             ),
       .eret_o          ( eret_o            ),
       .trap_vector_base_o(trap_vector_base_o),
       .priv_lvl_o      ( priv_lvl_o        ),
       .irq_ctrl_o      ( irq_ctrl_o        ),
       .en_translation_o( en_translation_o  ),
       .en_ld_st_translation_o(en_ld_st_translation_o),
       .ld_st_priv_lvl_o( ld_st_priv_lvl_o  ),
       .sum_o           ( sum_o             ),
       .mxr_o           ( mxr_o             ),
       .satp_ppn_o      ( satp_ppn_o        ),
       .asid_o          ( asid_o            ),
       .irq_i           ( '0                ), 
       .ipi_i           ( '0                ),
       .tvm_o           ( tvm_o             ),
       .tw_o            ( tw_o              ),
       .tsr_o           ( tsr_o             ),
       .icache_en_o     ( icache_en_o       ),
       .dcache_en_o     ( dcache_en_o       ),
       .perf_addr_o     ( perf_addr_o       ),
       .perf_data_o     ( perf_data_o       ),
       .perf_data_i     ( '0                ), // TODO, performance counter input
       .perf_we_o       ( perf_we_o         ),
       .pmpcfg_o        ( pmpcfg_o          ),
       .pmpaddr_o       ( pmpaddr_o         )
   );

// CSR flush
assign csr_flush_o      = eret_o || (is_entry_i.fu_valid.csr_valid && is_entry_i.ex.valid); // exception or csr flush when some csrs are writed
assign csr_flush_pc_o   = eret_o ? epc_o : trap_vector_base_o;

always @(*) begin
    if(csr_flush_o) begin
        $display("exception, tvec = %x", csr_flush_pc_o);
    end
end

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