
module inst_buffer import apd_pkg::*; 
#(parameter DEPTH = apd_pkg::IB_FIFO_DEPTH, parameter LINEWIDTH = apd_pkg::FETCH_WIDTH) // Depth is in 16-bit RVC instructions
(
    input  logic clk_i, 
    input  logic rst_ni,
    input  logic flush,                         //flush instructin buffer
    input  logic stall,                         //pipeline stall
    input  logic [LINEWIDTH-1:0]   line_in,     //instruction in
    input  logic                   line_ready,  //memory system is ready
    input  logic                   line_valid,  

    output logic                   ld_line,     //prefetch a line (split transaction)
    input  logic                   inst_re,
    output logic [31:0]            inst_out,
    output logic                   inst_valid
);

localparam DEPTHMSB = $clog2(DEPTH)-1;
localparam ENTRIESPERLINE = LINEWIDTH/16;

//inst buffer pointers
logic [DEPTHMSB:0]    rff_rd_ptr, rff_wr_ptr;
logic [DEPTHMSB+1:0]  rff_free_cnt, next_free_cnt;             //number of free entries (credit based flow control)

rvc_inst_t dff_inst_buf[0:DEPTH-1];

//synthesis translate_off
//buffer pointer assertions go here
`ifndef SYNTHESIS
`ifndef VERILATOR
chk_inst_re: assert property (@(posedge clk_i) disable iff (!rst_ni) (stall | flush) |-> !inst_re) else $error("%m: instruction buffer is not supposed to be read during pipeline stall and flush");

chk_free_cnt: assert property (@(posedge clk_i) disable iff (!rst_ni) rff_free_cnt <= DEPTH) else $error("%m: instruction buffer credit calculation overflow");

chk_overflow: assert property (@(posedge clk_i) disable iff (!rst_ni) line_valid |-> (rff_rd_ptr != rff_wr_ptr || rff_free_cnt == DEPTH)) else $error("%m: instruction buffer overflow");
`endif // VERILATOR
`endif // SYNTHESIS

//synthesis translate_on

logic [1:0] incr_rd_ptr;
logic is_top_rvc, rd_ptr_en;
always_comb begin
    //read instruction from buffer
    is_top_rvc     = apd_pkg::is_inst_rvc(dff_inst_buf[rff_rd_ptr][1:0]);
    inst_valid     = (rff_free_cnt <= DEPTH-2) | ((rff_free_cnt == DEPTH-1) & ~is_top_rvc); 
    incr_rd_ptr    = is_top_rvc ? 1 : 2;
    rd_ptr_en      = inst_valid & inst_re & ~stall;

    inst_out = { dff_inst_buf[rff_rd_ptr+1], dff_inst_buf[rff_rd_ptr] };
    //refill request
    //issue inst buffer refill request as long as there are free spaces
    ld_line = (rff_free_cnt >= ENTRIESPERLINE) & ~flush & ~stall & rst_ni;
    
    //buffer credit calculation
    next_free_cnt = rff_free_cnt - ((ld_line & line_ready) ? ENTRIESPERLINE : 0) + ((inst_valid & inst_re) ? incr_rd_ptr : 0 );
        
end

always_ff @(posedge clk_i or negedge rst_ni) begin : update_ptr_cnt_ff
    if (!rst_ni) begin
        rff_free_cnt    <= DEPTH;
        rff_rd_ptr      <= '0; 
        rff_wr_ptr      <= '0;
    end
    else if (flush) begin
        rff_free_cnt    <= DEPTH;
        rff_rd_ptr      <= '0; 
        rff_wr_ptr      <= '0;
    end
    else begin
        if (rd_ptr_en) 
                rff_rd_ptr <= rff_rd_ptr + incr_rd_ptr;

        if ((ld_line & line_ready) | rd_ptr_en)
                rff_free_cnt <= next_free_cnt;

        //even if the pipeline is stalled, we cannot lose data 
        if (line_valid)
                rff_wr_ptr <= rff_wr_ptr + ENTRIESPERLINE;
            
    end     
end

//refill response
always_ff @(posedge clk_i) begin : update_ib_ff
    if (line_valid) begin
        for (int i=0;i<ENTRIESPERLINE;i++) 
            dff_inst_buf[rff_wr_ptr+i] <= line_in[i*16 +: 16];
    end
end 

endmodule

