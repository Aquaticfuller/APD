// record what is in the ex stage ,resolve the data dependency
module issue import apd_pkg::*; #(
)(
  input  logic                clk_i,
  input  logic                rst_ni,
  input  logic                flush_i,
  
  // from is pick
  input  id_per_issue_t       pick_entry_i,
  input  logic                pick_entry_valid_i,
  output logic                is_ready_o,
  
  // to ex
  output rob_data_t           is2ex_o,
  output logic                is2ex_valid_o,
  input  logic                ex_ready_i,
  
  // from ex for wb and renaming
  input  rob2rf_commit_t      rob2rf_commit_i,
  input  rob2rf_renaming_t    rob2rf_renaming_i,
  output logic                renaming_ready_o
);
    // data hazard
    logic the_inst_at_is_rd_en;
    logic operand_a_pc_en, operand_a_zimm_en, operand_b_imm_en;
    
    assign operand_a_pc_en      = pick_entry_i.sbe.use_pc;
    assign operand_a_zimm_en    = pick_entry_i.sbe.use_zimm;
    assign operand_b_imm_en     = pick_entry_i.sbe.use_imm && (pick_entry_i.sbe.fu != STORE) && (pick_entry_i.sbe.fu != CTRL_FLOW);
    

    assign the_inst_at_is_rd_en  =  !op_is_branch (pick_entry_i.sbe.op)
                                 && !(pick_entry_i.sbe.fu inside { STORE, NONE } );
    
    rob_data_t is2ex_d;
    logic issue_valid_d;
  
    // issue control
    assign issue_valid_d = pick_entry_valid_i 
                      && !flush_i;
    

    
    // logic [riscv_pkg::VLEN-1:0] wb_pc;
    // always_ff @(posedge clk_i or negedge rst_ni) begin
    //     if(!rst_ni) begin
    //         wb_pc <= 'h80000000;
    //     end else if(commit_valid_i) begin
    //         wb_pc <= ex2wb_i.pc;
    //     end
    // end

    // --------------
    // register file
    // --------------
    // read
    renameing_table_entry_t [1:0] rdata;
    renameing_table_entry_t operand_a_regfile, operand_b_regfile;
    logic [1:0][4:0]  raddr_pack;
    assign raddr_pack = {pick_entry_i.sbe.rs2[4:0], pick_entry_i.sbe.rs1[4:0]};
    assign operand_a_regfile = rdata[0];
    assign operand_b_regfile = rdata[1];
    
    //write
    logic [BACK_END_ISSUE_NUM-1:0][4:0] waddr;
    logic [BACK_END_ISSUE_NUM-1:0]      we;
    assign waddr = rob2rf_commit_i.wb_rd;
    assign we    = rob2rf_commit_i.wb_valid; //the_inst_at_ex.rd_en && wb_valid_i && !fifo_empty;
    
    regfile #(
        .DATA_WIDTH     ( riscv_pkg::XLEN ),
        .NR_READ_PORTS  ( 2               ),
        .NR_WRITE_PORTS ( BACK_END_ISSUE_NUM ),
        .ZERO_REG_ZERO  ( 1               )
    ) regfile_u (
        .clk_i          ( clk_i         ),
        .rst_ni         ( rst_ni        ),
        // read port
        .raddr_i        ( raddr_pack    ),
        .rdata_o        ( rdata         ),
        // write port
        .waddr_i        ( waddr         ), // TODO
        .wdata_i        ( rob2rf_commit_i.wb_data), // TODO
        .wtag_i         ( rob2rf_commit_i.tag ),
        .we_i           ( we            ), // TODO
        // renaming port
        .flush_i        ( flush_i       ),
        .rename_addr_i  ( rob2rf_renaming_i.rd    ), // TODO
        .rename_tag_i   ( rob2rf_renaming_i.tag   ), // TODO
        .rename_en_i    ( rob2rf_renaming_i.valid ), // TODO
        .rename_ready_o ( renaming_ready_o ) // TODO
    );
    
    // Output MUX (is2ex_d)
    assign is2ex_d.operator = pick_entry_i.sbe.op;
    assign is2ex_d.pc       = pick_entry_i.sbe.pc;
    assign is2ex_d.fu       = pick_entry_i.sbe.fu;
    assign is2ex_d.is_rvc   = pick_entry_i.sbe.is_compressed;
    assign is2ex_d.bp       = pick_entry_i.sbe.bp;
    assign is2ex_d.imm      = pick_entry_i.sbe.result;
    assign is2ex_d.rd       = pick_entry_i.sbe.rd;
    assign is2ex_d.rd_en    = the_inst_at_is_rd_en;
    assign is2ex_d.ex       = pick_entry_i.sbe.ex;

    assign is2ex_d.rs1      = pick_entry_i.sbe.rs1;
    assign is2ex_d.rs2      = pick_entry_i.sbe.rs2;

    always_comb begin : operand_select
        // default is regfiles
        is2ex_d.operand_a = operand_a_regfile;
        is2ex_d.operand_b = operand_b_regfile;

        // use the PC as operand a
        if (operand_a_pc_en) begin
            is2ex_d.operand_a = '{
                                    present : 1'b1,
                                    tag     : '0,
                                    value   : {{riscv_pkg::XLEN-riscv_pkg::VLEN{pick_entry_i.sbe.pc[riscv_pkg::VLEN-1]}}, pick_entry_i.sbe.pc}
                                };
        end

        // use the zimm as operand a
        if (operand_a_zimm_en) begin
            // zero extend operand a
            is2ex_d.operand_a = '{
                                    present : 1'b1,
                                    tag     : '0,
                                    value   : {{riscv_pkg::XLEN-5{1'b0}}, pick_entry_i.sbe.rs1[4:0]}
                                };
        end
        // or is it an immediate (including PC), this is not the case for a store and control flow instructions
        if (operand_b_imm_en) begin
            is2ex_d.operand_b = '{
                                    present : 1'b1,
                                    tag     : '0,
                                    value   : pick_entry_i.sbe.result
                                };
        end
    end
    
    // always @(*)begin
    //     $display("time: %d, is2ex_d.operand_a = %h, lsu_data.operand_a = %h, lsu_data.imm = %h", 
    //         $time(), is2ex_d.operand_a, lsu_data.operand_a, lsu_data.imm);
    // end



    
    // output
    assign is2ex_valid_o = issue_valid_d;
    assign is2ex_o       = is2ex_d;
    assign is_ready_o    = ex_ready_i && !flush_i;
    

endmodule
