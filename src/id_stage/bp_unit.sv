// solve branch prediction at id stage
module bp_unit
import riscv_pkg::*;
import apd_pkg::*;
#()
(
    input logic         instr_valid_i,
    input bp_rob_t      bp_decoder_i,
    input ib_entry_bp_t bp_fetch_i,

    output bp_rob_t     bp_o,
    output logic        bp_flush_o,
    output [riscv_pkg::VLEN-1:0] bp_addr_o
);
    assign bp_o = '{
        //TODO, jump is uncondiantial, so no need to use bht, but now for btb update, temporarily use bht
        cf              : bp_fetch_i.predict_taken && bp_fetch_i.valid ? bp_decoder_i.cf : NoCF, 
        predict_address : bp_fetch_i.predict_address
    };
    assign bp_flush_o   = !bp_o.cf inside {NoCF} && instr_valid_i;
    assign bp_addr_o    =  bp_o.predict_address;
endmodule