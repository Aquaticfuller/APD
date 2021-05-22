// hold the renaming table to indicate the position of latest register data
module rename
import riscv_pkg::*;
import apd_pkg::*; 
#(
)(
  input  logic                clk_i,
  input  logic                rst_ni,
  input  logic                flush_i,
  
  // from is dispatch
  input  fu_data_t            dispatch_entry_i,
  input  logic                dispatch_entry_valid_i,
  output logic                rob_ready_o,
  
  // to ex
  output fu_data_t            is2ex_o,
  output logic                is2ex_valid_o,
  input  logic                ex_ready_i,
  
  // from ex for wb
  input ex2wb_t               ex2wb_i,
  
  // from ex
  input  logic                complete_valid_i
);

    // renameing_table_entry_t 

endmodule