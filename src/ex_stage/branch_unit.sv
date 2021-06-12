
// Description: Branch target calculation and comparison

module branch_unit (
    // input  logic                      clk_i,
    // input  logic                      rst_ni,
    input  apd_pkg::fu_data_t      fu_data_i,
    input  logic [riscv_pkg::VLEN-1:0]    pc_i,                   // PC of instruction
    input  logic                      is_compressed_instr_i,
    input  logic                      fu_valid_i,             // any functional unit is valid, check that there is no accidental mis-predict
    input  logic                      branch_valid_i,
    input  logic                      branch_comp_res_i,      // branch comparison result from ALU
    output logic [riscv_pkg::VLEN-1:0]    branch_result_o,

    input  apd_pkg::bp_rob_t          branch_predict_i,       // this is the address we predicted
    output apd_pkg::bp_resolve_t      resolved_branch_o      // this is the actual address we are targeting
//    output logic                      resolve_branch_o,       // to ID to clear that we resolved the branch and we can
                                                              // accept new entries to the scoreboard
//    output apd_pkg::exception_t    branch_exception_o      // branch exception out
);
    logic [riscv_pkg::VLEN-1:0] target_address;
    logic [riscv_pkg::VLEN-1:0] jump_base;
    assign jump_base = (fu_data_i.operator == apd_pkg::JALR) ? fu_data_i.operand_a[riscv_pkg::VLEN-1:0] : pc_i;
    always_comb begin : target_address_comb
        target_address = $unsigned($signed(jump_base) + $signed(fu_data_i.imm[riscv_pkg::VLEN-1:0]));
        if (fu_data_i.operator == apd_pkg::JALR) target_address[0] = 1'b0;
    end

    logic [riscv_pkg::VLEN-1:0] next_pc;

    logic addr_mismatch_en;
    assign addr_mismatch_en = target_address != branch_predict_i.predict_address;

    logic bp_branch_taken;
    assign bp_branch_taken = branch_predict_i.cf == apd_pkg::Branch;

    logic is_branch_en;
    assign is_branch_en = apd_pkg::op_is_branch(fu_data_i.operator);

    logic [apd_pkg::BHT_NUM-1:0] bp_branch_taken_bht_choose;
    genvar i;
    generate
        for(i = 0; i < apd_pkg::BHT_NUM; i++) begin
            assign bp_branch_taken_bht_choose[i] = branch_predict_i.cf_can[i] == apd_pkg::Branch;
        end
    endgenerate


   // here we handle the various possibilities of mis-predicts
    always_comb begin : mispredict_handler
        // set the jump base, for JALR we need to look at the register, for all other control flow instructions we can take the current PC
        // automatic logic [riscv_pkg::VLEN-1:0] jump_base;
        // // TODO: The ALU can be used to calculate the branch target
        // jump_base = (fu_data_i.operator == apd_pkg::JALR) ? fu_data_i.operand_a[riscv_pkg::VLEN-1:0] : pc_i;

        // target_address                   = {riscv_pkg::VLEN{1'b0}};
//        resolve_branch_o                 = 1'b0;
        resolved_branch_o.target_address = {riscv_pkg::VLEN{1'b0}};
        resolved_branch_o.is_taken       = 1'b0;
        resolved_branch_o.valid          = branch_valid_i;
        resolved_branch_o.is_mispredict  = 1'b0;
        resolved_branch_o.cf_type        = branch_predict_i.cf;

        resolved_branch_o.use_bht        = branch_predict_i.use_bht;
        resolved_branch_o.addr_miss      = '0;
        resolved_branch_o.direction_miss = '0;
        for(int i = 0; i < apd_pkg::BHT_NUM; i++) begin
            resolved_branch_o.bht_miss[i] = branch_comp_res_i != bp_branch_taken_bht_choose[i];
        end
        resolved_branch_o.is_branch_en = is_branch_en;
        // calculate next PC, depending on whether the instruction is compressed or not this may be different
        // TODO(zarubaf): We already calculate this a couple of times, maybe re-use?
        next_pc                          = pc_i + ((is_compressed_instr_i) ? {{riscv_pkg::VLEN-2{1'b0}}, 2'h2} : {{riscv_pkg::VLEN-3{1'b0}}, 3'h4});
        // // calculate target address simple 64 bit addition
        // target_address                   = $unsigned($signed(jump_base) + $signed(fu_data_i.imm[riscv_pkg::VLEN-1:0]));
        // on a JALR we are supposed to reset the LSB to 0 (according to the specification)
        // if (fu_data_i.operator == apd_pkg::JALR) target_address[0] = 1'b0;
        // we need to put the branch target address into rd, this is the result of this unit
        branch_result_o = next_pc;
        resolved_branch_o.pc = pc_i;
        // There are only two sources of mispredicts:
        // 1. Branches
        // 2. Jumps to register addresses
        if (branch_valid_i) begin
            // write target address which goes to PC Gen
            resolved_branch_o.target_address = (branch_comp_res_i) ? target_address : next_pc;
            resolved_branch_o.is_taken = branch_comp_res_i;
            // check the outcome of the branch speculation
            if (
                    is_branch_en 
                &&  branch_comp_res_i != bp_branch_taken ? 1'b1 : bp_branch_taken && addr_mismatch_en
                ) begin
                // we mis-predicted the outcome
                // if the outcome doesn't match we've got a mis-predict
                resolved_branch_o.is_mispredict  = 1'b1;
                resolved_branch_o.cf_type = apd_pkg::Branch;

                resolved_branch_o.addr_miss      = addr_mismatch_en;
                resolved_branch_o.direction_miss = branch_comp_res_i != bp_branch_taken;
            end

            if (!is_branch_en // JALR, JAL
                // check if the address of the jump register is correct and that we actually predicted
                && (branch_predict_i.cf == apd_pkg::NoCF || addr_mismatch_en)) begin
                resolved_branch_o.is_mispredict  = 1'b1;
                // update BTB only if this wasn't a return 
                if (branch_predict_i.cf != apd_pkg::Return) resolved_branch_o.cf_type = apd_pkg::JumpR;

                resolved_branch_o.addr_miss      = addr_mismatch_en;
                resolved_branch_o.direction_miss = branch_predict_i.cf == apd_pkg::NoCF;
            end
            
            // if(fu_data_i.operator != apd_pkg::JALR && !apd_pkg::op_is_branch(fu_data_i.operator) // JAL
            //     && (branch_predict_i.cf == apd_pkg::NoCF || addr_mismatch_en)) begin
            //     resolved_branch_o.is_mispredict  = 1'b1;
            // end
            
            // to resolve the branch in ID
//            resolve_branch_o = 1'b1;
        end
    end
    // use ALU exception signal for storing instruction fetch exceptions if
    // the target address is not aligned to a 2 byte boundary
//    always_comb begin : exception_handling
//        branch_exception_o.cause = riscv_pkg::INSTR_ADDR_MISALIGNED;
//        branch_exception_o.valid = 1'b0;
//        branch_exception_o.tval  = {{riscv_pkg::XLEN-riscv_pkg::VLEN{pc_i[riscv_pkg::VLEN-1]}}, pc_i};
//        // only throw exception if this is indeed a branch
//        if (branch_valid_i && target_address[0] != 1'b0) branch_exception_o.valid = 1'b1;
//    end
endmodule
