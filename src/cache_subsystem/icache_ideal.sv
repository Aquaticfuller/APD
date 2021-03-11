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
  input  logic[ICACHE_LINE_WIDTH-1:0] icache_line_i,
  input  logic              wr_en_i
);

    logic[ICACHE_LINE_WIDTH-1:0] icache_q[bit[ICACHE_ROW_NUM-1:0]];
    logic                        valid_q;
    logic                        ready_q;

    logic rd_en;
    logic[riscv_pkg::VLEN-1:0] rd_addr;
    assign rd_en    = dreq_i.req;
    assign rd_addr  = dreq_i.vaddr;

    // -----------
    // Update I$
    // -----------
    always_ff @(posedge clk_i) begin : update_icache_ff
        if(wr_en_i) begin
            icache_q['0] <= icache_line_i; //TODO
        end
    end
    
    // -----------
    // Read I$
    // -----------
    always_ff @( posedge clk_i or negedge rst_ni) begin : icache_output_ff
        if(!rst_ni)begin
            valid_q <= '0;
            ready_q <= '0;
        end else begin
            valid_q <= rst_ni & ~flush_i;
            ready_q <= rst_ni & ~flush_i;
        end
    end
    always_comb begin : icache_output
        dreq_o.data  = icache_q[(rd_addr >> apd_pkg::LOG_BYTE_PER_LINE)];
    end
    assign dreq_o.valid = valid_q & dreq_i.req;
    assign dreq_o.ready = ready_q; // wordaround
    assign dreq_o.vaddr = {rd_addr[riscv_pkg::VLEN-1:2], 2'b0}; 
    
endmodule