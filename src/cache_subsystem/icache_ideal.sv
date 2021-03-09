// This ideal I$ is a temporary workaround

module icache_ideal 
import apd_pkg::*;
#(
    parameter ICACHE_LINE_WIDTH = ApdDefaultConfig.ICacheWidth,
    parameter ICACHE_ROW_NUM    = ApdDefaultConfig.ICacheLineNum,
    parameter ICACHE_WAY_NUM    = ApdDefaultConfig.ICacheWayNum
)
(
  input  logic              clk_i,
  input  logic              rst_ni,
  input  logic              flush_i,
  
  // Data reqs
  input  icache_req_f2ic_t    dreq_i,
  output icache_req_ic2f_t    dreq_o,
  
  // Data in
  input  logic[ICACHE_LINE_WIDTH * ICACHE_ROW_NUM-1:0] icache_d,
  input  logic              wr_en_i
);

    logic[ICACHE_LINE_WIDTH * ICACHE_ROW_NUM-1:0] icache_q;
    
    logic rd_en;
    logic[riscv_pkg::VLEN-1:0] rd_addr;
    assign rd_en    = dreq_i.req;
    assign rd_addr  = dreq_i.vaddr;

    // -----------
    // Update I$
    // -----------
    always_ff @(posedge clk_i or negedge rst_ni) begin : update_icache_ff
        if(~rst_ni) begin
            icache_q <= '0;
        end else begin
            if(wr_en_i) begin
                icache_q <= icache_d;
            end
        end
    end
    
    // -----------
    // Read I$
    // -----------
    assign dreq_o.data  = icache_q[(rd_addr >> 2) +: ICACHE_LINE_WIDTH];
    assign dreq_o.valid = rst_ni & ~flush_i;
    assign dreq_o.ready = 1'b1; // wordaround
    assign dreq_o.vaddr = {rd_addr[riscv_pkg::VLEN-1-2:0], 2'b0}; 

endmodule