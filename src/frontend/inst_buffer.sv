
module inst_buffer import apd_pkg::*; 
#(  
    parameter DEPTH = apd_pkg::IB_FIFO_DEPTH, 
    parameter LINEWIDTH = apd_pkg::FETCH_WIDTH,
    parameter OFFSET_WIDTH = $clog2(apd_pkg::ApdDefaultConfig.ICacheWidth / 8)
    ) // Depth is in 16-bit RVC instructions
(
    input  logic                    clk_i, 
    input  logic                    rst_ni,
    input  logic                    flush,                         //flush instructin buffer
    input  logic                    stall,                         //pipeline stall
    input  logic [LINEWIDTH-1:0]    line_i,     //instruction in
    input  logic [riscv_pkg::VLEN-1:0]  line_addr_i,
    input  logic                    line_ready_i,  //memory system is ready
    input  logic                    line_valid_i,  

    output logic                    line_req_o,     //prefetch a line (split transaction)
    
    output logic [31:0]             inst_o,
    output logic                    inst_valid_o,
    
    input  logic                    inst_re_i,  // id read a inst
    input  logic                    inst_wr_i,  // can load a line from ic
    output logic                    ib_ready_o  // ib is idle, if can change the fetch addr to start a new line fetch
);
    
    localparam DEPTHMSB = $clog2(DEPTH)-1;
    localparam ENTRIESPERLINE = LINEWIDTH/16;
    
    //inst buffer pointers
    logic [DEPTHMSB:0]    rff_rd_ptr, rff_wr_ptr;
    logic [DEPTHMSB+1:0]  rff_free_cnt, next_free_cnt;             //number of free entries (credit based flow control)
    
    ib_entry_t [DEPTH-1:0]dff_inst_buf;
    
    //synthesis translate_off
    //buffer pointer assertions go here
    `ifndef SYNTHESIS
    `ifndef VERILATOR
    chk_inst_re_i: assert property (@(posedge clk_i) disable iff (!rst_ni) (stall | flush) |-> !inst_re_i) else $error("%m: instruction buffer is not supposed to be read during pipeline stall and flush");
    
    chk_free_cnt: assert property (@(posedge clk_i) disable iff (!rst_ni) rff_free_cnt <= DEPTH) else $error("%m: instruction buffer credit calculation overflow");
    
    chk_overflow: assert property (@(posedge clk_i) disable iff (!rst_ni) line_valid_i |-> (rff_rd_ptr != rff_wr_ptr || rff_free_cnt == DEPTH)) else $error("%m: instruction buffer overflow");
    `endif // VERILATOR
    `endif // SYNTHESIS
    
    //synthesis translate_on
    
    logic [1:0] incr_rd_ptr;
    logic is_top_rvc, rd_ptr_en;
    logic ib_notfull;
    always_comb begin
        //read instruction from buffer
        is_top_rvc     = apd_pkg::is_inst_rvc(dff_inst_buf[rff_rd_ptr].entry[1:0]);
        inst_valid_o     = (rff_free_cnt <= DEPTH-2) | ((rff_free_cnt == DEPTH-1) & ~is_top_rvc); 
        incr_rd_ptr    = is_top_rvc ? 1 : 2;
        rd_ptr_en      = inst_valid_o & inst_re_i & ~stall;
    
        inst_o = { dff_inst_buf[rff_rd_ptr+1].entry, dff_inst_buf[rff_rd_ptr].entry };
        //refill request
        //issue inst buffer refill request as long as there are free spaces
        ib_notfull = (rff_free_cnt >= ENTRIESPERLINE);
        line_req_o = ib_notfull & ~flush & ~stall & rst_ni & inst_wr_i;
        
        //buffer credit calculation
        next_free_cnt = rff_free_cnt - ((line_req_o & line_ready_i & ib_ready_o) ? ENTRIESPERLINE : 0) + ((inst_valid_o & inst_re_i) ? incr_rd_ptr : 0 );
            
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
    
            if ((line_req_o & line_ready_i) | rd_ptr_en)
                    rff_free_cnt <= next_free_cnt;
    
            //even if the pipeline is stalled, we cannot lose data 
            if (line_valid_i & ib_ready_o)
                    rff_wr_ptr <= rff_wr_ptr + ENTRIESPERLINE;
                
        end     
    end
    
    always_ff @(posedge clk_i) begin : update_ib_ff
        if (line_valid_i) begin
            for (int i=0;i<ENTRIESPERLINE;i++) begin
                dff_inst_buf[rff_wr_ptr+i].entry <= line_i[i*16 +: 16];
                dff_inst_buf[rff_wr_ptr+i].addr  <= { {line_addr_i[riscv_pkg::VLEN-1:OFFSET_WIDTH]}, {i[$clog2(ENTRIESPERLINE)-1:0]}, {1'b0}};
            end
        end
    end 
    
    // ----------
    // ib state
    // ----------
    enum {IDLE, BUSY} ib_state_d, ib_state_q; // state 0: idle, 1: fetching a line
    always_comb begin : ib_state_d_comb
        ib_state_d = ib_state_q;
        case(ib_state_q)
            IDLE: begin
                if(line_req_o && !line_valid_i)begin
                    ib_state_d = BUSY;
                end
            end
            BUSY: begin
                if(line_valid_i)begin
                    ib_state_d = IDLE;
                end
            end
            default: ib_state_d = IDLE;
        endcase
    end // ib_state_d_comb
    
    always_comb begin : ib_state_output_comb
        case(ib_state_q)
            IDLE: begin
                ib_ready_o = 1'b1;
            end
            BUSY: begin
                ib_ready_o = 1'b0;
            end
            default: ib_ready_o = 1'b0;
        endcase
    end // ib_state_output_comb
    
    always_ff @(posedge clk_i or negedge rst_ni) begin :ib_state_q_update_ff 
        if(!rst_ni)begin
            ib_state_q <= IDLE;
        end else begin
            ib_state_q <= ib_state_d;
        end
    end // ib_state_q_update_ff
    
endmodule

