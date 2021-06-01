// record what is in the ex stage ,resolve the data dependency
module issue import apd_pkg::*; #(
)(
  input  logic                clk_i,
  input  logic                rst_ni,
  input  logic                flush_i,
  
  // from is pick
  input  id_per_issue_t [BACK_END_ISSUE_NUM-1:0] pick_entry_i,
  input  logic[BACK_END_ISSUE_NUM-1:0] pick_entry_valid_i,
  output logic[BACK_END_ISSUE_NUM-1:0] is_ready_o,
  
  // to ex
  output rob_data_t[BACK_END_ISSUE_NUM-1:0] is2ex_o,
  output logic[BACK_END_ISSUE_NUM-1:0]      is2ex_valid_o,
  input  logic[BACK_END_ISSUE_NUM-1:0]      ex_ready_i,
  
  // from ex for wb and renaming
  input  rob2rf_commit_t   [BACK_END_ISSUE_NUM-1:0] rob2rf_commit_i,
  input  rob2rf_renaming_t [BACK_END_ISSUE_NUM-1:0] rob2rf_renaming_i,
  output logic                                      renaming_ready_o
);
    // data hazard
    logic [BACK_END_ISSUE_NUM-1:0] the_inst_at_is_rd_en;
    logic [BACK_END_ISSUE_NUM-1:0] operand_a_pc_en, operand_a_zimm_en, operand_b_imm_en;
    
    genvar i;
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign operand_a_pc_en[i]       = pick_entry_i[i].sbe.use_pc;
            assign operand_a_zimm_en[i]     = pick_entry_i[i].sbe.use_zimm;
            assign operand_b_imm_en[i]      = pick_entry_i[i].sbe.use_imm 
                                            && (pick_entry_i[i].sbe.fu != STORE) 
                                            && (pick_entry_i[i].sbe.fu != CTRL_FLOW);
            

            assign the_inst_at_is_rd_en[i]  =  !op_is_branch (pick_entry_i[i].sbe.op)
                                            && !(pick_entry_i[i].sbe.fu inside { STORE, NONE } );
        end
    endgenerate

    // --------------
    // register file
    // --------------
    // read
    renameing_table_entry_t [BACK_END_ISSUE_NUM-1:0][1:0]   rdata;
    renameing_table_entry_t [BACK_END_ISSUE_NUM-1:0]        operand_a_regfile, operand_b_regfile;
    logic [BACK_END_ISSUE_NUM-1:0][1:0][4:0]                raddr_pack;
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign raddr_pack[i]        = {pick_entry_i[i].sbe.rs2[4:0], pick_entry_i[i].sbe.rs1[4:0]};
            assign operand_a_regfile[i] = rdata[i][0];
            assign operand_b_regfile[i] = rdata[i][1];
        end
    endgenerate
    
    //write
    logic [BACK_END_ISSUE_NUM-1:0]                          we;
    logic [BACK_END_ISSUE_NUM-1:0][REG_ADDR_SIZE-1:0]       waddr;
    logic [BACK_END_ISSUE_NUM-1:0][riscv_pkg::XLEN-1:0]     wdata;
    logic [BACK_END_ISSUE_NUM-1:0][ROB_ENTRY_NUM_INDEX-1:0] wtag;
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign we[i]    = rob2rf_commit_i[i].wb_valid; //the_inst_at_ex.rd_en && wb_valid_i && !fifo_empty;
            assign waddr[i] = rob2rf_commit_i[i].wb_rd;
            assign wdata[i] = rob2rf_commit_i[i].wb_data;
            assign wtag[i]  = rob2rf_commit_i[i].tag;
        end
    endgenerate

    // renaming
    logic [BACK_END_ISSUE_NUM-1:0]                              renaming_valid;
    logic [BACK_END_ISSUE_NUM-1:0][REG_ADDR_SIZE-1:0]           renaming_rd;
    logic [BACK_END_ISSUE_NUM-1:0][ROB_ENTRY_NUM_INDEX-1 : 0]   renaming_tag;
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign renaming_valid[i]    = rob2rf_renaming_i[i].valid;
            assign renaming_rd[i]       = rob2rf_renaming_i[i].rd;
            assign renaming_tag[i]      = rob2rf_renaming_i[i].tag;
        end
    endgenerate


    regfile #(
        .DATA_WIDTH     ( riscv_pkg::XLEN ),
        .NR_READ_PORTS  ( 2*BACK_END_ISSUE_NUM ),
        .NR_WRITE_PORTS ( BACK_END_ISSUE_NUM ),
        .ZERO_REG_ZERO  ( 1               )
    ) regfile_u (
        .clk_i          ( clk_i             ),
        .rst_ni         ( rst_ni            ),
        // read port
        .raddr_i        ( raddr_pack        ),
        .rdata_o        ( rdata             ),
        // write port
        .waddr_i        ( waddr             ), // TODO
        .wdata_i        ( wdata             ), // TODO
        .wtag_i         ( wtag              ),
        .we_i           ( we                ), // TODO
        // renaming port
        .flush_i        ( flush_i           ),
        .rename_addr_i  ( renaming_rd       ), // TODO
        .rename_tag_i   ( renaming_tag      ), // TODO
        .rename_en_i    ( renaming_valid    ), // TODO
        .rename_ready_o ( renaming_ready_o  )  // TODO
    );

        

    
    // ----------------
    // dispatch control
    // ----------------
    rob_data_t  [BACK_END_ISSUE_NUM-1:0] is2ex_d;
    logic       [BACK_END_ISSUE_NUM-1:0] issue_valid_d;

    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign issue_valid_d[i] =   pick_entry_valid_i[i] 
                                    &&  !flush_i;
        end
    endgenerate

    // Output MUX (is2ex_d)
    generate
        for(i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign is2ex_d[i].operator = pick_entry_i[i].sbe.op;
            assign is2ex_d[i].pc       = pick_entry_i[i].sbe.pc;
            assign is2ex_d[i].fu       = pick_entry_i[i].sbe.fu;
            assign is2ex_d[i].is_rvc   = pick_entry_i[i].sbe.is_compressed;
            assign is2ex_d[i].bp       = pick_entry_i[i].sbe.bp;
            assign is2ex_d[i].imm      = pick_entry_i[i].sbe.result;
            assign is2ex_d[i].rd       = pick_entry_i[i].sbe.rd;
            assign is2ex_d[i].rd_en    = the_inst_at_is_rd_en[i];
            assign is2ex_d[i].ex       = pick_entry_i[i].sbe.ex;

            assign is2ex_d[i].rs1      = pick_entry_i[i].sbe.rs1;
            assign is2ex_d[i].rs2      = pick_entry_i[i].sbe.rs2;

            always_comb begin : operand_select
                // default is regfiles
                is2ex_d[i].operand_a = operand_a_regfile[i];
                is2ex_d[i].operand_b = operand_b_regfile[i];

                // use the PC as operand a
                if (operand_a_pc_en[i]) begin
                    is2ex_d[i].operand_a = '{
                                            present : 1'b1,
                                            tag     : '0,
                                            value   : {{riscv_pkg::XLEN-riscv_pkg::VLEN{pick_entry_i[i].sbe.pc[riscv_pkg::VLEN-1]}}, pick_entry_i[i].sbe.pc}
                                        };
                end

                // use the zimm as operand a
                if (operand_a_zimm_en[i]) begin
                    // zero extend operand a
                    is2ex_d[i].operand_a = '{
                                            present : 1'b1,
                                            tag     : '0,
                                            value   : {{riscv_pkg::XLEN-5{1'b0}}, pick_entry_i[i].sbe.rs1[4:0]}
                                        };
                end
                // or is it an immediate (including PC), this is not the case for a store and control flow instructions
                if (operand_b_imm_en[i]) begin
                    is2ex_d[i].operand_b = '{
                                            present : 1'b1,
                                            tag     : '0,
                                            value   : pick_entry_i[i].sbe.result
                                        };
                end
            end
        end
    endgenerate
    // always @(*)begin
    //     $display("time: %d, is2ex_d.operand_a = %h, lsu_data.operand_a = %h, lsu_data.imm = %h", 
    //         $time(), is2ex_d.operand_a, lsu_data.operand_a, lsu_data.imm);
    // end



    
    // output
    generate
        for (i = 0; i < BACK_END_ISSUE_NUM; i++) begin
            assign is2ex_valid_o[i] = issue_valid_d[i];
            assign is2ex_o[i]       = is2ex_d[i];
            assign is_ready_o[i]    = ex_ready_i[i] && !flush_i;
        end
    endgenerate
    
    

endmodule
