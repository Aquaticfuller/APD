
module ex_stage import apd_pkg::*; #(
)(
    input  logic                    clk_i,
    input  logic                    rst_ni,
    input  logic                    flush_i,
   

    // from ISSUE
    input  id_per_issue_t       is2ex_entry_i,
    input  logic                is2ex_entry_valid_o,
    output logic                ex_ready_o
    
    // to regfile
);


endmodule