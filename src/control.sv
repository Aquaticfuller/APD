module control import apd_pkg::*; (
    input  logic            clk_i,
    input  logic            rst_ni,
    
    input  bp_resolve_t     resolved_branch_i,

    input  logic                csr_flush_i, // exception or csr flush when some csrs are writed
    input  logic [riscv_pkg::VLEN-1:0] csr_flush_pc_i,

    input  logic                bp_flush_i,
    input  logic [riscv_pkg::VLEN-1:0] bp_addr_i,

    output logic            flush_fr_o,
    output logic            flush_id_o,
    output logic            flush_idfifo_o,
    output logic            flush_is_o,
    output logic            flush_ex_o,
    output logic            flush_cache_o,
    output logic            flush_rom_o,
    output logic            flush_mmu_o,
    output logic            flush_prof_o,

    output logic [riscv_pkg::VLEN-1:0]      flush_pc_o // to frontend
);
    logic flush_csr_d, flush_csr_q;         // exception flush the whole pipeline
    logic flush_misbp_d, flush_misbp_q;     // branch mis-prediction flush the whole pipeline
    logic flush_bp_d, flush_bp_q;           // branch prediction flush front end
    logic [riscv_pkg::VLEN-1:0] flush_pc_d, flush_pc_q;
    
    assign flush_csr_d      = csr_flush_i;
    assign flush_misbp_d    = resolved_branch_i.is_mispredict && resolved_branch_i.valid;
    assign flush_bp_d       = bp_flush_i;

    assign flush_pc_d = flush_csr_d     ? csr_flush_pc_i
                      : flush_misbp_d   ? resolved_branch_i.target_address
                      : bp_addr_i;

    assign flush_pc_o = flush_pc_q;
    
    always_comb begin : flush_o_comb
        flush_fr_o          = 1'b0;
        flush_id_o          = 1'b0;
        flush_idfifo_o      = 1'b0;
        flush_is_o          = 1'b0;
        flush_ex_o          = 1'b0;
        flush_cache_o       = 1'b0;
        flush_rom_o         = 1'b0;
        flush_mmu_o         = 1'b0;
        flush_prof_o        = 1'b0;
        if(flush_csr_q | flush_misbp_q) begin
            flush_fr_o          = 1'b1;
            flush_id_o          = 1'b1;
            flush_idfifo_o      = 1'b1;
            flush_is_o          = 1'b1;
            flush_ex_o          = 1'b1;
            flush_cache_o       = 1'b1;
            flush_rom_o         = 1'b1;
            flush_mmu_o         = 1'b1;
            flush_prof_o        = 1'b1;
        end else if(flush_bp_q) begin
            flush_fr_o          = 1'b1;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : flush_ff
        if(~rst_ni) begin
            flush_csr_q     <= '0;
            flush_misbp_q   <= '0;
            flush_bp_q      <= '0;
            flush_pc_q      <= '0;
        end else begin
            flush_csr_q     <= flush_csr_d;
            flush_misbp_q   <= flush_misbp_d;
            flush_bp_q      <= flush_bp_d;
            flush_pc_q      <= flush_pc_d;
        end
    end
    
endmodule