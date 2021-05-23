// hold the renaming table to indicate the position of latest register data,
// acutally, only tag data is used, others are redundant right now
module ex_pipeline_reg
import riscv_pkg::*;
import apd_pkg::*; 
#(
)(
  input  logic                clk_i,
  input  logic                rst_ni,
  input  logic                flush_i,
  
  // from ISSUE
  input  fu_data_t            is_entry_i,
  input  logic                is_entry_valid_i,
  input  logic                fu_ready_i,
  // to EX
  output logic                ex_entry_valid_in_fun_o,
  output fu_data_t            ex_entry_in_fun_o
);

    // ---------------
    // pipeline registers
    // ---------------
    fu_data_t  ex_entry_d, ex_entry_q;
    logic ex_entry_valid_d, ex_entry_valid_q;
    assign ex_entry_d       = is_entry_i;
    assign ex_entry_valid_d = is_entry_valid_i;
    assign ex_entry_in_fun_o        = fu_ready_i ? ex_entry_d : ex_entry_q;
    assign ex_entry_valid_in_fun_o  = fu_ready_i ? ex_entry_valid_d : ex_entry_valid_q;
    always_ff @(posedge clk_i or negedge rst_ni) begin : ex_entry_ff
        if(~rst_ni) begin
            ex_entry_q          <= '0;
            ex_entry_valid_q    <= '0;
        end else if(flush_i) begin
            ex_entry_q          <= '0;
            ex_entry_valid_q    <= '0;
        end else if(is_entry_valid_i && fu_ready_i) begin
            ex_entry_q          <= ex_entry_d;
            ex_entry_valid_q    <= ex_entry_valid_d;
        end else if(fu_ready_i && !is_entry_valid_i) begin
            ex_entry_q          <= '0;
            ex_entry_valid_q    <= '0;
        end
    end
   

endmodule