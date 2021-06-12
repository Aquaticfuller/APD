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
    output fu_data_t [FU_NUM-1:0] is2ex_o, // ALU, MULT, BRANCH, LSU, CSR
    output fu_valid_t             is2ex_valid_o,
    input  fu_ready_t             ex_ready_i,
    
    // from EX to write back
    input  ex2wb_t   [FU_NUM-1:0] ex2wb_i,

    // commit to control
    output bp_resolve_t           resolved_branch_o,

    // commit to fetch for push and pop RAS
    output rob2ras_commit_t       rob2ras_commit_o,

    // to performance counter/csr counter
    output logic [BACK_END_ISSUE_NUM-1:0] commit_valid_o,
    output logic [BACK_END_ISSUE_NUM-1:0] bp_hit_o,
    output logic [BACK_END_ISSUE_NUM-1:0] bp_miss_o,
    output rob2perf_commit_t              rob2perf_commit_o
);
    
    localparam FRONTEND_ISSUE_NUM_WIDTH = (apd_pkg::ISSUE_NUM > 1) ? $clog2(apd_pkg::ISSUE_NUM) : 1;
    
    id_per_issue_t [BACK_END_ISSUE_NUM-1:0] pick_entry;
    logic          [BACK_END_ISSUE_NUM-1:0] pick_entry_valid;
    logic          [BACK_END_ISSUE_NUM-1:0] is_ready;
    // ----------------------
    // 1. pick inst from ID2IS FIFO
    // ----------------------
//    logic[FRONTEND_ISSUE_NUM_WIDTH-1:0] id2is_ptr_d, id2is_ptr_d_plus1, id2is_ptr_q;
//    logic id2is_valid;
//    assign id2is_ptr_q_plus1 = id2is_ptr_q + 1;
//    
//    always_comb begin : id2is_ptr_d_comb
//       id2is_fifo_pop_req_o       = '0;
//       id2is_ptr_d = id2is_ptr_q;
//       id2is_valid = 1'b0;
//       if(inst_entry_id2is_i.issue_inst[id2is_ptr_q].valid && !fifo_empty_i[id2is_ptr_q] && is_ready) begin // the instruction to issue is valid
//           id2is_fifo_pop_req_o[id2is_ptr_q]   = 1'b1;
//           id2is_ptr_d          = id2is_ptr_q_plus1;
//           id2is_valid          = 1'b1;
//       end else if(inst_entry_id2is_i.issue_inst[id2is_ptr_q_plus1].valid && !fifo_empty_i[id2is_ptr_q_plus1] && is_ready) begin
//           id2is_fifo_pop_req_o[id2is_ptr_q]       = 1'b1;
//           id2is_fifo_pop_req_o[id2is_ptr_q_plus1] = 1'b1;
//           id2is_ptr_d              = id2is_ptr_q;
//           id2is_valid              = 1'b1;
//       end
//       
//       if(flush_i) begin
//           id2is_fifo_pop_req_o = '0;
//       end
//   end
//   
//   always_ff @(posedge clk_i or negedge rst_ni) begin : id2is_ptr_q_update_ff
//      if(!rst_ni) begin
//        id2is_ptr_q <= '0;
//      end else if (flush_i) begin
//        id2is_ptr_q <= '0;
//      end else begin
//        id2is_ptr_q <= id2is_ptr_d;
//      end
//  end
  pick pick_u (
      .clk_i            ( clk_i                 ),
      .rst_ni           ( rst_ni                ),
      .flush_i          ( flush_i               ),
      .pick_ready_o     ( id2is_fifo_pop_req_o  ),
      .inst_entry_id2is_i(inst_entry_id2is_i    ),
      .fifo_empty_i     ( fifo_empty_i          ),
      .pick_entry_o     ( pick_entry            ),
      .pick_entry_valid_o(pick_entry_valid      ),
      .is_ready_i       ( is_ready              )
  );
  
  // --------------------------------
  // 2. read regfile, issue instruction // TODO, change it into dispatch 
  // --------------------------------
  logic [BACK_END_ISSUE_NUM-1:0] rob_ready;
  logic                          renaming_ready;
  rob_data_t[BACK_END_ISSUE_NUM-1:0] dispatch2rob;
  logic     [BACK_END_ISSUE_NUM-1:0] dispatch2rob_valid;
  rob2rf_commit_t   [BACK_END_ISSUE_NUM-1:0] rob2rf_commit;
  rob2rf_renaming_t [BACK_END_ISSUE_NUM-1:0] rob2rf_renaming;
  issue issue_u (
      .clk_i        ( clk_i             ),
      .rst_ni       ( rst_ni            ),
      .flush_i      ( flush_i           ),
      
      // from is pick
      .pick_entry_i ( pick_entry        ),
      .pick_entry_valid_i(pick_entry_valid ),
      .is_ready_o   ( is_ready          ),
      
      // to ex
      .is2ex_o      ( dispatch2rob      ),
      .is2ex_valid_o( dispatch2rob_valid),
      .ex_ready_i   ( rob_ready         ),
      
      // from rob for wb and renaming
      .rob2rf_commit_i ( rob2rf_commit  ),
      .rob2rf_renaming_i ( rob2rf_renaming),
      .renaming_ready_o ( renaming_ready)   
  );

    // --------------------------------
    // 3. reorder buffer
    // --------------------------------
    
    rob rob_u(
        .clk_i        ( clk_i               ),
        .rst_ni       ( rst_ni              ),
        .flush_i      ( flush_i             ),

        // DISPATCH
        // from is dispatch
        .dispatch_entry_i ( dispatch2rob    ),
        .dispatch_entry_valid_i ( dispatch2rob_valid ),
        .rob_ready_o  ( rob_ready           ), // TODO
        // to register file for renaming
        .rob2rf_renaming_o ( rob2rf_renaming),
        .renaming_ready_i ( renaming_ready  ),

        // ISSUE
        // to ex stage
        .is2ex_o      ( is2ex_o             ),
        .is2ex_valid_o( is2ex_valid_o       ),
        .ex_ready_i   ( ex_ready_i          ),

        // COMPLETE
        // from ex stage for complete
        .ex2wb_i      ( ex2wb_i             ),

        // COMMIT
        // to register file
        .rob2rf_commit_o ( rob2rf_commit    ),
        // to control for branch flush
        .resolved_branch_o ( resolved_branch_o ),
        // to frontend ras for branch predictor
        .rob2ras_commit_o ( rob2ras_commit_o ),

        // to performance counter/csr counter
        .commit_valid_o  ( commit_valid_o     ),
        .bp_hit_o        ( bp_hit_o           ),
        .bp_miss_o       ( bp_miss_o          ),
        .rob2perf_commit_o ( rob2perf_commit_o )
    );
endmodule