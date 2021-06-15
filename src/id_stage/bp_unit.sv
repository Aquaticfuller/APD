// solve branch prediction at id stage
module bp_unit
import riscv_pkg::*;
import apd_pkg::*;
#()
(
    input  logic         instr_valid_i,
    input  bp_rob_t      bp_decoder_i,
    input  ib_entry_bp_t bp_fetch_i,
    input  bpc_prediction_t bpc_predict_i,
    input  bht_prediction_t pag_predict_i,
    input  logic [BHT_NUM-1:0] choose_bht_i,
    input  ib_entry_bp_performed_t bp_performed_at_if_i,
    input  logic         bp_performed_at_if_error_i,

    input  ras_t [2-1:0]            ras_i,
    input  logic[REG_ADDR_SIZE-1:0] rs1_i,
    input  logic[REG_ADDR_SIZE-1:0] rd_i,

    input  logic [riscv_pkg::VLEN-1:0] pc_i,
    input  xlen_t                      imm_i,
    input  logic                       rvc_en_i,

    output bp_rob_t     bp_o,
    output logic        bp_flush_o,
    output logic        bp_flushed_at_if_o,
    output [riscv_pkg::VLEN-1:0] bp_addr_o,

    output logic        is_call_o,
    output logic        is_ret_o,
    output logic        is_jal_o,

    output bp_at_if_perf_counter_t bp_at_if_perf_o
);
    logic is_unconditional_jump_en;
    logic is_jal_en;
    logic is_conditional_jump_en;
    logic is_ret, is_call;
    ras_t ras_chosen;
    logic use_ras;

    logic [riscv_pkg::VLEN-1:0] jal_pc_or_next_pc; // use to calculate jal pc or next pc
    logic [riscv_pkg::VLEN-1:0] imm_or_pc4;
    // --------------
    // bp at id stage
    // --------------
    assign is_unconditional_jump_en = bp_decoder_i.cf inside { Jump, JumpR };
    assign is_jal_en                = bp_decoder_i.cf inside { Jump };
    assign is_jal_o                 = is_jal_en;
    assign is_conditional_jump_en   = bp_decoder_i.cf inside { Branch };
    assign is_ret   =   bp_decoder_i.cf inside { JumpR } 
                    &&  rs1_i inside {5'd1, 5'd5}
                    &&  rs1_i != rd_i;
    assign is_call  =   is_unconditional_jump_en 
                    &&  rs1_i inside {5'd1, 5'd5};
    
    assign ras_chosen = bpc_predict_i.valid ? (bpc_predict_i.use_ras[0] ? ras_i[0] : ras_i[1]) : ras_i[0];
    assign use_ras  = is_ret && ras_chosen.valid 
                    && (bpc_predict_i.valid ? bpc_predict_i.use_ras[0] || bpc_predict_i.use_ras[1] : 1);

    assign imm_or_pc4         = is_jal_en ? imm_i[riscv_pkg::VLEN-1:0] : (rvc_en_i ? {{riscv_pkg::VLEN-2{1'b0}}, 2'h2} : {{riscv_pkg::VLEN-3{1'b0}}, 3'h4});
    assign jal_pc_or_next_pc  = pc_i + imm_or_pc4;

    always_comb begin : bp_o_comb
        // gag bht
        bp_o.cf_can[0] =          // have the jump direction: ret
                              use_ras ? Return // is is_ret, use ras
                            : is_jal_en ? bp_decoder_i.cf
                              // predict the jump direction: branch / have the jump direction: unconditional jump 
                            : (((bp_fetch_i.predict_taken && bp_fetch_i.bht_valid) || is_unconditional_jump_en) && bp_fetch_i.btb_valid) ? bp_decoder_i.cf
                              // not have/predict the jump direction, but know it is a branch and have btb valid, static predict: taken
                            // : is_conditional_jump_en && bp_fetch_i.btb_valid ? bp_decoder_i.cf
                              // it is not a jump / no btb predition jump
                            : NoCF;
        bp_o.use_bht[0] = choose_bht_i[0];
        // pag bht
        bp_o.cf_can[1] =          use_ras ? Return // is is_ret, use ras
                                : is_jal_en ? bp_decoder_i.cf
                                  // predict the jump direction: branch / have the jump direction: unconditional jump 
                                : (((pag_predict_i.taken && pag_predict_i.valid) || is_unconditional_jump_en) && bp_fetch_i.btb_valid) ? bp_decoder_i.cf
                                  // not have/predict the jump direction, but know it is a branch and have btb valid, static predict: taken
                                // : is_conditional_jump_en && bp_fetch_i.btb_valid ? bp_decoder_i.cf
                                // it is not a jump / no btb predition jump
                                : NoCF;
        bp_o.use_bht[1] = choose_bht_i[1];
        bp_o.use_ras    =     { use_ras &  (bpc_predict_i.valid & ~bpc_predict_i.use_ras[0] & bpc_predict_i.use_ras[1]),
                                use_ras & (~bpc_predict_i.valid | (bpc_predict_i.valid & bpc_predict_i.use_ras[0]))
                              };
        bp_o.predict_address = is_jal_en ? jal_pc_or_next_pc : (use_ras ? ras_chosen.ra : bp_fetch_i.predict_address);
        bp_o.cf = choose_bht_i[0] ? bp_o.cf_can[0] : bp_o.cf_can[1];
    end

    // ---------------
    // bp at if stage
    // ---------------
    logic if_bp_at_if_same; // if_bp performed && same as id, id no need bp_flush
    logic if_bp_at_if_different; // if_bp performed && different against id, need to bp_flush even if id predict not taken
    
    assign if_bp_at_if_same = instr_valid_i && bp_performed_at_if_i.valid
                           && (
                                 (bp_performed_at_if_i.taken && !(bp_o.cf inside {NoCF})) 
                              || (!bp_performed_at_if_i.taken && (bp_o.cf inside {NoCF}))
                           )
                           && (bp_performed_at_if_i.predict_address == bp_o.predict_address);
                           
    assign if_bp_at_if_different =  instr_valid_i && (bp_performed_at_if_i.valid
                                    && ((
                                          ( bp_performed_at_if_i.taken &&  (bp_o.cf inside {NoCF})) 
                                        || (!bp_performed_at_if_i.taken && !(bp_o.cf inside {NoCF}))
                                    )
                                    || (bp_performed_at_if_i.predict_address != bp_o.predict_address))
                                || bp_performed_at_if_error_i);

    // ---------------
    // control output
    // ---------------
    assign bp_flush_o   = (instr_valid_i && !(bp_o.cf inside {NoCF}) && !if_bp_at_if_same)
                        || if_bp_at_if_different;
    assign bp_flushed_at_if_o = instr_valid_i && !(bp_o.cf inside {NoCF}) && if_bp_at_if_same;
    assign bp_addr_o    = if_bp_at_if_different ? ((bp_o.cf inside {NoCF} /*|| bp_performed_at_if_error_i*/) ? jal_pc_or_next_pc 
                                                                                                         : bp_o.predict_address) 
                                                : bp_o.predict_address;
    assign is_call_o    = is_call;
    assign is_ret_o     = is_ret;

    assign bp_at_if_perf_o = bp_at_if_perf_counter_t'{
        valid                        : 1'b1,
        bp_at_if_same_as_bp_at_id    : if_bp_at_if_same,
        bp_at_if_diff_with_bp_at_id  : if_bp_at_if_different,
        bp_at_if_extra_cycle         : if_bp_at_if_different && bp_o.cf inside {NoCF}
    };

endmodule