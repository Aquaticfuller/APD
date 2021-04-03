// This ideal I$ is a temporary workaround

module rom_ideal 
import apd_pkg::*;
#(
    parameter ROM_LINE_WIDTH = ApdDefaultConfig.ICacheWidth,
    parameter ROM_ROW_NUM    = ApdDefaultConfig.ICacheLineNum
)
(
  input  logic              clk_i,
  input  logic              rst_ni,
  input  logic              flush_i,
  
  // inst reqs
  input  icache_req_f2ic_t    fr2ic_i,
  output icache_req_ic2f_t    ic2fr_o,
  
  // data reqs
  input  dcache_req_lsu2dc_t     lsu2dc_i,
  output dcache_req_dc2lsu_t     dc2lsu_o // its vaddr not used yet
  
);

    logic[ROM_LINE_WIDTH-1:0] rom_q[bit[36-1:0]];
    logic                     rom_valid_q;
    logic                     rom_ready_q;


    // -----------
    // Update ROM
    // -----------

    always_ff @(posedge clk_i or negedge rst_ni) begin
        for(int i = 0; i < 8; i++)
            if (lsu2dc_i.byte_mask[i])
                rom_q[lsu2dc_i.vaddr >> apd_pkg::LOG_BYTE_PER_LINE][i*8 +: 8]  = lsu2dc_i.data[i*8 +: 8];
    end
    
    // -----------
    // Read ROM
    // -----------
    always_ff @( posedge clk_i or negedge rst_ni) begin : rom_output_ff
        if(!rst_ni)begin
            rom_valid_q <= '0;
            rom_ready_q <= '0;
        end else begin
            rom_valid_q <= rst_ni && !flush_i;
            rom_ready_q <= rst_ni && !flush_i;
        end
    end
    
    // ic2frontend
    always_comb begin : irom_output
        ic2fr_o.data  = rom_q[(fr2ic_i.vaddr >> apd_pkg::LOG_BYTE_PER_LINE)];
    end
    assign ic2fr_o.valid = rom_valid_q && fr2ic_i.req;
    assign ic2fr_o.ready = rom_ready_q; // wordaround, TODO
    assign ic2fr_o.vaddr = {fr2ic_i.vaddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}}; 
    
    // dc2lsu
    always_comb begin : drom_output
        dc2lsu_o.data  = rom_q[(lsu2dc_i.vaddr >> apd_pkg::LOG_BYTE_PER_LINE)];
    end
    assign dc2lsu_o.valid = rom_valid_q && lsu2dc_i.valid && !lsu2dc_i.rw_req; // it is a valid load
    assign dc2lsu_o.ready = rom_ready_q; // TODO
    assign dc2lsu_o.vaddr = {lsu2dc_i.vaddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}}; 
    
endmodule