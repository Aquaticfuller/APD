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
    fu_data_t is2ex_d, is2ex_q;
    logic issue_valid_d, issue_valid_q;
    logic the_inst_at_ex_rd_not_x0_en;
    logic rs1_pending_en, rs2_pending_en;
    logic operand_a_pc_en, operand_a_zimm_en, operand_b_imm_en;
    
    assign operand_a_pc_en      = pick_entry_i.sbe.use_pc;
    assign operand_a_zimm_en    = pick_entry_i.sbe.use_zimm;
    assign operand_b_imm_en     = pick_entry_i.sbe.use_imm && (pick_entry_i.sbe.fu != STORE) && (pick_entry_i.sbe.fu != CTRL_FLOW);
    
    assign the_inst_at_ex_rd_not_x0_en = |the_inst_at_ex.rd;
    assign rs1_pending_en = (pick_entry_i.sbe.rs1 == the_inst_at_ex.rd) && !fifo_empty && the_inst_at_ex_rd_not_x0_en;
    assign rs2_pending_en = (pick_entry_i.sbe.rs2 == the_inst_at_ex.rd) && !fifo_empty && the_inst_at_ex_rd_not_x0_en;
    assign issue_valid_d = pick_entry_valid_i 
                      && (!the_inst_at_ex.rd_en || (!rs1_pending_en || !the_inst_at_is.rs1_en) && (!rs2_pending_en || !the_inst_at_is.rs2_en))
                      && !fifo_full 
                      && !flush_i
                      && ex_ready_i;
    
    
    // instruction in ex fifo
    assign fifo_push = issue_valid_d;
    assign fifo_pop  = ex_ready_i && !fifo_empty && !flush_i;
//    assign the_inst_at_is.fu  = pick_entry_i.sbe.fu;
//    assign the_inst_at_is.op  = pick_entry_i.sbe.op;
    assign the_inst_at_is.pc  = pick_entry_i.sbe.pc;
    assign the_inst_at_is.rd  = pick_entry_i.sbe.rd;
    assign the_inst_at_is.rs1 = pick_entry_i.sbe.rs1;
    assign the_inst_at_is.rs2 = pick_entry_i.sbe.rs2;
//    assign the_inst_at_is.imm = pick_entry_i.sbe.result;
    assign the_inst_at_is.rd_en  =  !(pick_entry_i.sbe.fu == CTRL_FLOW) 
                                 && !(pick_entry_i.sbe.fu == STORE);
    assign the_inst_at_is.rs1_en =  !operand_a_pc_en && !operand_a_zimm_en;
    assign the_inst_at_is.rs2_en =  !operand_b_imm_en;
                        
    
    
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
    
    // --------------
    // register file
    // --------------
    logic [1:0][riscv_pkg::XLEN-1:0] rdata;
    logic [riscv_pkg::XLEN-1:0] operand_a_regfile, operand_b_regfile;
    logic [1:0][4:0]  raddr_pack;
    assign raddr_pack = {the_inst_at_is.rs1[4:0], the_inst_at_is.rs2[4:0]};
    assign operand_a_regfile = rdata[0];
    assign operand_b_regfile = rdata[1];
    regfile #(
        .DATA_WIDTH     ( riscv_pkg::XLEN ),
        .NR_READ_PORTS  ( 2               ),
        .NR_WRITE_PORTS ( BACK_END_ISSUE_NUM ),
        .ZERO_REG_ZERO  ( 1               )
    ) regfile_instance (
        .clk_i      ( clk_i         ),
        .rst_ni     ( rst_ni        ),
        .raddr_i    ( raddr_pack    ),
        .rdata_o    ( rdata         ),
        .waddr_i    ( '0            ), //TODO
        .wdata_i    ( '0            ), //TODO
        .we_i       ( '0            ) // TODO
    );
    
    // Output MUX (is2ex_d)
    assign is2ex_d.imm      = pick_entry_i.sbe.result;
    assign is2ex_d.operator = pick_entry_i.sbe.op;
    assign is2ex_d.pc       = pick_entry_i.sbe.pc;
    always_comb begin : operand_select
        // default is regfiles
        is2ex_d.operand_a = operand_a_regfile;
        is2ex_d.operand_b = operand_b_regfile;

        // use the PC as operand a
        if (operand_a_pc_en) begin
            is2ex_d.operand_a = {{riscv_pkg::XLEN-riscv_pkg::VLEN{pick_entry_i.sbe.pc[riscv_pkg::VLEN-1]}}, pick_entry_i.sbe.pc};
        end

        // use the zimm as operand a
        if (operand_a_zimm_en) begin
            // zero extend operand a
            is2ex_d.operand_a = {{riscv_pkg::XLEN-5{1'b0}}, pick_entry_i.sbe.rs1[4:0]};
        end
        // or is it an immediate (including PC), this is not the case for a store and control flow instructions
        if (operand_b_imm_en) begin
            is2ex_d.operand_b = pick_entry_i.sbe.result;
        end
    end
    
    always_comb begin : fu_select
        is2ex_d.fu_valid = '0;
        if (!pick_entry_i.sbe.ex.valid && pick_entry_valid_i && issue_valid_q) begin
            case (pick_entry_i.sbe.fu)
                ALU:
                    is2ex_d.fu_valid.alu_valid    = 1'b1;
                CTRL_FLOW:
                    is2ex_d.fu_valid.branch_valid = 1'b1;
                MULT:
                    is2ex_d.fu_valid.mult_valid   = 1'b1;
                LOAD, STORE:
                    is2ex_d.fu_valid.lsu_valid    = 1'b1;
                CSR:
                    is2ex_d.fu_valid.csr_valid    = 1'b1;
                default:;
            endcase
        end
    end
    
    // sequential logic
    always_ff @(posedge clk_i or negedge rst_ni) begin : is2ex_q_update_ff
       if(!rst_ni) begin
           is2ex_q       <= '0;
           issue_valid_q <= '0;
       end else begin
           if(flush_i) begin
                issue_valid_q <= '0;
           end else begin
                is2ex_q       <= is2ex_d;
                issue_valid_q <= issue_valid_d;
           end
       end
    end
    
    // output
    assign is2ex_valid_o = issue_valid_q;
    assign is2ex_o       = is2ex_q;
    assign is_ready_o    = (ex_ready_i && !rs1_pending_en && !rs2_pending_en) || fifo_empty;
    
    
endmodule
