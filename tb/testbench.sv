// Copyright 2021 RISC-V International Open Source Laboratory (RIOS Lab). All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

`ifndef VERILATOR
    `timescale   1ns/1ps
`endif
module testbench
(
`ifndef VCS
    input  logic             clk,
    input  logic             rstn,
    input  string            image_f,
    output logic[39-1:0]     if_pc,
//
//    output logic             rd_en,
//    output logic             wr_en,
    output logic [39-1:0]    debug_o_wb_pc,
    output logic [31:0]      exit_verilator
`endif

`ifdef SPIKE_DEBUG
    ,
    output logic [32-1:0][64-1:0]   debug_o_wb_gpr,
    output logic [9-1:0][64-1:0]    debug_o_wb_csr
`endif
);
    // logic [9-1:0][64-1:0]    debug_o_wb_csr;
    // assign debug_o_wb_csr[0]      = top_u.dut.csr_regfile_u.ISA_CODE;                           // misa
    // assign debug_o_wb_csr[1]      = top_u.dut.csr_regfile_u.hart_id_i;  // mhartid
    // assign debug_o_wb_csr[2]      = top_u.dut.csr_regfile_u.mstatus_q;  // mstatus
    // assign debug_o_wb_csr[3]      = top_u.dut.csr_regfile_u.mtvec_q;    // mtvec
    // assign debug_o_wb_csr[4]      = top_u.dut.csr_regfile_u.mscratch_q; // mscratch
    // assign debug_o_wb_csr[5]      = top_u.dut.csr_regfile_u.mepc_q;     // mepc
    // assign debug_o_wb_csr[6]      = top_u.dut.csr_regfile_u.mcause_q;   // mcause
    // assign debug_o_wb_csr[7]      = top_u.dut.csr_regfile_u.mtval_q;    // mtval
    // assign debug_o_wb_csr[8]      = top_u.dut.csr_regfile_u.cycle_q;    // mcycle
`ifdef SPIKE_DEBUG
    assign debug_o_wb_gpr[32-1:1] = top_u.dut.is_stage_u.issue_u.regfile_u.mem[32-1:1];
    assign debug_o_wb_gpr[0]      = '0;
    assign debug_o_wb_csr[0]      = ISA_CODE;                           // misa
    assign debug_o_wb_csr[1]      = top_u.dut.csr_regfile_u.hart_id_i;  // mhartid
    assign debug_o_wb_csr[2]      = top_u.dut.csr_regfile_u.mstatus_q;  // mstatus
    assign debug_o_wb_csr[3]      = top_u.dut.csr_regfile_u.mtvec_q;    // mtvec
    assign debug_o_wb_csr[4]      = top_u.dut.csr_regfile_u.mscratch_q; // mscratch
    assign debug_o_wb_csr[5]      = top_u.dut.csr_regfile_u.mepc_q;     // mepc
    assign debug_o_wb_csr[6]      = top_u.dut.csr_regfile_u.mcause_q;   // mcause
    assign debug_o_wb_csr[7]      = top_u.dut.csr_regfile_u.mtval_q;    // mtval
    assign debug_o_wb_csr[8]      = top_u.dut.csr_regfile_u.cycle_q;    // mcycle
`endif


`ifdef VCS

logic clk;
logic rstn;


initial begin
    // $dumpfile("rrv64.vcd");
    // $dumpvars(0, top_u);
    // $vcdpluson();
end

initial begin
    clk = 1'b0;
    // $dumpon;
    forever #5 clk = ~clk;
    // $dumpoff;
end

initial begin
    rstn = 1'b0;
    #20;
    rstn = 1'b1;
end

logic [5:0] cnt;

always_ff @(posedge clk or negedge rstn) begin
    if(!rstn)   cnt <= '0;
    else        cnt <= cnt + 1; 
end

//assign top_u.dut.flush = (&cnt == 1'b1) ? 1'b1 : 1'b0;
//assign top_u.dut.flush = 0;
`endif

`ifndef VCS
initial begin
    top_u.image_f = image_f;
  `ifdef LAB_TEST
        top_u.dut.rom_ideal_u.image_f = image_f;
  `endif
    $display("%t Get image_f %s", $time, image_f);
end

assign debug_o_wb_pc  = top_u.dut.is_stage_u.issue_u.wb_pc;
assign if_pc = top_u.dut.frontend_u.fetch_addr_q;
assign exit_verilator = top_u.dut.rom_ideal_u.exit_verilator;
//assign rd_en = top_u.dut.rrv64_u.DC.l1_common_rd_en;
//assign wr_en = top_u.dut.rrv64_u.DC.l1_common_wt_en;
`endif


// logic a_80001624;
// assign a_80001624 = top_u.dut.is_stage_u.issue_u.wb_pc == 'h80001624;
// always_ff @(posedge clk) begin
//     if(a_80001624) $display("pc @ 80001624, time=%d", $time);
// end

top top_u
(
  .clk_i                   (clk),
  .rst_ni                  (rstn)
);

endmodule
