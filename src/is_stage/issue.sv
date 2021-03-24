// record what is in the ex stage ,resolve the data dependency
module issue import apd_pkg::*; #(
)(
  input  clk_i,
  input  rst_ni,
  input  flush_i,
  
  // from is pick
  input  id_per_issue_t       pick_entry_i,
  input  logic                pick_entry_valid_i,
  output logic                is_ready_o,
  
  // to/from ex
  output fu_data_t            is2ex_o,
  output logic                is2ex_valid_o,
  input  logic                ex_ready_i
);
    // fifo info
    issue_entry_t the_inst_at_is;
    issue_entry_t the_inst_at_ex;
    logic fifo_full, fifo_empty;
    logic fifo_push, fifo_pop;
    
    // issue control
    logic issue_en;
    logic rs1_pending_en, rs2_pending_en;
    assign rs1_pending_en = pick_entry_i.sbe.rs1 == the_inst_at_ex.rd;
    assign rs2_pending_en = pick_entry_i.sbe.rs2 == the_inst_at_ex.rd;
    assign issue_en = pick_entry_valid_i 
                      && !rs1_pending_en 
                      && !rs2_pending_en 
                      && !fifo_full 
                      && !flush_i;
    
    
    // instruction in ex fifo
    assign fifo_push = issue_en && ex_ready_i;
    assign fifo_pop  = ex_ready_i && !fifo_empty && !flush;
    assign the_inst_at_is.fu  = pick_entry_i.sbe.fu;
    assign the_inst_at_is.op  = pick_entry_i.sbe.op;
    assign the_inst_at_is.rd  = pick_entry_i.sbe.rd;
    assign the_inst_at_is.rs1 = pick_entry_i.sbe.rs1;
    assign the_inst_at_is.rs2 = pick_entry_i.sbe.rs2;
    assign the_inst_at_is.imm = pick_entry_i.sbe.result;
    
    
    fifo #(
        .FALL_THROUGH   ( 1'b0          ),
        .dtype          ( issue_entry_t ),
        .DEPTH          ( 2             )
    ) fifo_the_inst_at_ex_u (
        .clk_i          ( clk_i             ),
        .rst_ni         ( rst_ni            ),
        .flush_i        ( flush_i           ),
        .gate_clock_en  ( 1'b1            ),
        .full_o         ( fifo_full         ),
        .empty_o        ( fifo_empty        ),
        .data_i         ( the_inst_at_is    ),
        .push_i         ( fifo_push         ),
        .data_o         ( the_inst_at_ex    ),
        .pop_i          ( fifo_pop          )
    );
    
    // read regfile
    
    
    assign is2ex_o.fu  = the_inst_at_is.fu;
    assign is2ex_o.imm = the_inst_at_is.imm;
    assign is2ex_o.operator = the_inst_at_is.op;
    assign is2ex_o.operand_a = the_inst_at_is.rs1; // TODO
    assign is2ex_o.operand_b = the_inst_at_is.rs2; // TODO
    
    regfile #(
        .DATA_WIDTH     ( riscv_pkg::XLEN ),
        .NR_READ_PORTS  ( 2               ),
        .NR_WRITE_PORTS ( BACK_END_ISSUE_NUM ),
        .ZERO_REG_ZERO  ( 1               )
    ) regfile_instance (
        .clk_i      ( clk_i         ),
        .rst_ni     ( rst_ni        ),
        .raddr_i    ( raddr_i       ),
        .rdata_o    ( rdata_o       ),
        .waddr_i    ( waddr_i       ),
        .wdata_i(wdata_i),
        .we_i(we_i)
    );
    
    // output
    assign is2ex_valid_o = issue_en;
    
    assign is_ready_o = ex_ready_i || fifo_empty;
    
    
endmodule
