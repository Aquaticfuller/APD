// issue stage, single-issue, in-order backend
module is_stage import apd_pkg::*; #(
)(
    input  logic                    clk_i,
    input  logic                    rst_ni,
    input  logic                    flush_i,
    
    // from ID2IS FIFO
    output logic[apd_pkg::ISSUE_NUM-1:0]    id2is_fifo_pop_req_o,
    input  inst_id2is_t                     inst_entry_id2is_i,
    input  logic[apd_pkg::ISSUE_NUM-1:0]    fifo_empty_i,

    // to EX
    output id_per_issue_t       is2ex_entry_o,
    output logic                is2ex_entry_valid_o,
    input  logic                ex_ready_i
);
    
    localparam FRONTEND_ISSUE_NUM_WIDTH = apd_pkg::ISSUE_NUM ? $clog2(apd_pkg::ISSUE_NUM) : 1;
    
    // ----------------------
    // 1. pick inst from ID2IS FIFO
    // ----------------------
    logic[FRONTEND_ISSUE_NUM_WIDTH-1:0] id2is_ptr_d, id2is_ptr_d_plus1, id2is_ptr_q;
    logic id2is_valid;
    assign id2is_ptr_q_plus1 = id2is_ptr_q + 1;
    
    always_comb begin : id2is_ptr_d_comb
       id2is_fifo_pop_req_o       = '0;
       id2is_ptr_d = id2is_ptr_q;
       id2is_valid = 1'b0;
       if(inst_entry_id2is_i.issue_inst[id2is_ptr_q].valid && !fifo_empty_i[id2is_ptr_q]) begin // the instruction to issue is valid
           id2is_fifo_pop_req_o[id2is_ptr_q]   = 1'b1;
           id2is_ptr_d          = id2is_ptr_q_plus1;
           id2is_valid          = 1'b1;
       end else if(inst_entry_id2is_i.issue_inst[id2is_ptr_q_plus1].valid && !fifo_empty_i[id2is_ptr_q_plus1]) begin
           id2is_fifo_pop_req_o[id2is_ptr_q]       = 1'b1;
           id2is_fifo_pop_req_o[id2is_ptr_q_plus1] = 1'b1;
           id2is_ptr_d              = id2is_ptr_q;
           id2is_valid              = 1'b1;
       end
       
       if(flush_i) begin
           id2is_fifo_pop_req_o = '0;
       end
   end
   
   always_ff @(posedge clk_i or negedge rst_ni) begin : id2is_ptr_q_update_ff
      if(!rst_ni) begin
        id2is_ptr_q <= '0;
      end else if (flush_i) begin
        id2is_ptr_q <= '0;
      end else begin
        id2is_ptr_q <= id2is_ptr_d;
      end
  end
  
  // --------------------------------
  // 2. read regfile, issue instruction
  // --------------------------------
  
  // ----------
  // 3. Output
  // ----------
  assign is2ex_entry_o       = inst_entry_id2is_i.issue_inst[id2is_ptr_q];
  assign is2ex_entry_valid_o = inst_entry_id2is_i.issue_inst[id2is_ptr_q].valid && id2is_valid;

endmodule