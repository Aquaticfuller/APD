// solve branch prediction at id stage
module bp_unit
import riscv_pkg::*;
import apd_pkg::*;
#()
(
    input logic         instr_valid_i,
    input bp_rob_t      bp_decoder_i,
    input ib_entry_bp_t bp_fetch_i,

    input ras_t         ras_i,
    input logic[REG_ADDR_SIZE-1:0] rs1_i,
    input logic[REG_ADDR_SIZE-1:0] rd_i,

    output bp_rob_t     bp_o,
    output logic        bp_flush_o,
    output [riscv_pkg::VLEN-1:0] bp_addr_o
);
    logic is_unconditional_jump_en;
    logic is_ret;
    logic use_ras;
    
    assign is_unconditional_jump_en = bp_decoder_i.cf inside { Jump, JumpR };
    assign is_ret   =   bp_decoder_i.cf inside { JumpR } 
                    &&  rs1_i inside {5'd1, 5'd5}
                    &&  rs1_i != rd_i;
    
    assign use_ras  = is_ret && ras_i.valid;

    assign bp_o = '{
        cf              :     use_ras ? Return 
                            : (((bp_fetch_i.predict_taken && bp_fetch_i.bht_valid) || is_unconditional_jump_en) 
                              && bp_fetch_i.btb_valid) ? bp_decoder_i.cf : NoCF, 
        predict_address : use_ras ? ras_i.ra : bp_fetch_i.predict_address
    };
    assign bp_flush_o   = !bp_o.cf inside {NoCF} && instr_valid_i;
    assign bp_addr_o    =  bp_o.predict_address;
endmodule