// This ideal I$ is a temporary workaround

module rom_ideal 
  import riscv_pkg::*;
  import apd_pkg::*;
#(
    parameter ROM_LINE_WIDTH = ApdDefaultConfig.ICacheWidth,
    parameter ROM_ROW_NUM    = ApdDefaultConfig.ICacheLineNum
)
(
  input  logic              clk_i,
  input  logic              rst_ni,
  input  logic              flush_i,
  
  // inst reqs
  input  icache_req_f2ic_t    fr2ic_i,
  output icache_req_ic2f_t    ic2fr_o,
  
  // data reqs
  input  dcache_req_cc2mem_t     cc2mem_i,
  output dcache_req_mem2cc_t     mem2cc_o // its paddr not used yet
  
);

    logic[ROM_LINE_WIDTH-1:0] rom_q[bit[36-1:0]];
    logic[ROM_LINE_WIDTH-1:0] rom_output;
    logic[36-1:0]             rom_read_index;
    logic                     rom_valid_q;
    logic                     rom_ready_q;
    
    logic                     lsu_read_en; // frontend and lsu can only one read per time
    logic                     lsu_write_en;
    logic                     fr_read_en; 


//    // -----------
//    // Update ROM
//    // -----------
//
//    always_ff @(posedge clk_i or negedge rst_ni) begin
//        for(int i = 0; i < 8; i++)
//            if (cc2mem_i.byte_mask[i] & lsu_write_en)
//                rom_q[cc2mem_i.paddr >> apd_pkg::LOG_BYTE_PER_LINE][i*8 +: 8]  = cc2mem_i.data[i*8 +: 8];
//    end
//    
    // -----------
    // Read ROM
    // -----------
    always_ff @( posedge clk_i or negedge rst_ni) begin : rom_output_ff
        if(!rst_ni)begin
            rom_valid_q <= '0;
            rom_ready_q <= '0;
        end else begin
            rom_valid_q <= rst_ni && !flush_i;
            rom_ready_q <= rst_ni && !flush_i;
        end
    end
    
    assign lsu_read_en    = cc2mem_i.valid && !cc2mem_i.rw_req;
    assign lsu_write_en   = cc2mem_i.valid && cc2mem_i.rw_req;
    assign fr_read_en     = fr2ic_i.req;
    assign rom_read_index = lsu_read_en ? cc2mem_i.paddr : (fr_read_en ? fr2ic_i.vaddr : '0);
    
    // always @(*) begin
    //     $display("rom_read_index = %h", rom_read_index);
    //     $display("lsu_read_en = %h,  cc2mem_i.valid = %h, cc2mem_i.rw_req = %h", lsu_read_en,  cc2mem_i.valid, cc2mem_i.rw_req);
    //     $display("cc2mem_i.paddr = %h; fr2ic_i.vaddr = %h", cc2mem_i.paddr, fr2ic_i.vaddr);
    // end
    
    always_comb begin : read_rom_comb
        if(!rst_ni) begin
            rom_output = '0;
        end else begin
            rom_output =  rom_q[(rom_read_index >> apd_pkg::LOG_BYTE_PER_LINE)];
        end
        // rom_output = '0;
    end
    
    // ic2frontend
    assign ic2fr_o.data  = rom_output;
    assign ic2fr_o.valid = rom_valid_q && fr2ic_i.req && !lsu_read_en;
    assign ic2fr_o.ready = rom_ready_q && !lsu_read_en; // wordaround, TODO
    assign ic2fr_o.vaddr = {fr2ic_i.vaddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}}; 
    
    // dc2lsu
    assign mem2cc_o.data = rom_output;
    assign mem2cc_o.valid = rom_valid_q && lsu_read_en; // it is a valid load
    assign mem2cc_o.ready = rom_ready_q; // TODO
    assign mem2cc_o.paddr = {cc2mem_i.paddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}}; 
    
    
    // -------
    // handle tohost call
    // -------
    logic[31:0] struct_addr;
    logic[31:0] addr;
    logic[31:0] len;
    logic[31:0] cnt;
    logic stop_printf;
    int i;
    
    logic a1, a2;
    logic [31:0] exit_verilator;

    assign a1 = (cc2mem_i.paddr == TOHOST_ADDR);
    assign a2 = ((|cc2mem_i.data[31:0]) == 1'b1);

`ifdef LAB_TEST
    int fdebug;
    string     image_f;
    initial begin
  `ifdef VCS
        $value$plusargs("backdoor_load_image=%s", image_f);
        fdebug = $fopen("../tb/logs/apd_vcs.dump", "ab+");
  `else
        fdebug = $fopen("../tb/logs/apd_verilator.dump", "ab+");
  `endif
        $fwrite(fdebug, "%s:\n", image_f);
    end

    always @(*) begin
        if(top_u.dut.csr_regfile_u.cycle_q > 500000) begin
            $fwrite(fdebug, "Timeout\n\n");
            $finish;
        end
    end

    final begin
        $fclose(fdebug);
    end
`endif

    always @(posedge clk_i) begin
        exit_verilator = '0;
        if (a1 && a2) begin 
            // $display("wb_pc: %h", top_u.dut.is_stage_u.issue_u.wb_pc);
            // $display("mcycle: %h", top_u.dut.ex_stage_u.mcycle);
            // $display("mcycle: %h", top_u.dut.ex_stage_u.csr_regfile_u.cycle_q);
            
            struct_addr = cc2mem_i.data[31:0];
            
            // exit
            if (cc2mem_i.data[0:0] == 1'b1) begin
`ifndef LAB_TEST
                 $display("receive exit code: %x", cc2mem_i.data[63:0]);
                 $display("pc = %x", top_u.dut.is_stage_u.issue_u.wb_pc);
`else
                 $fwrite(fdebug, "%x\n", cc2mem_i.data[63:0]);
                 $fwrite(fdebug, "Latency = %d cycles\n\n", top_u.dut.csr_regfile_u.cycle_q);
`endif

`ifdef VERILATOR
  `ifdef U_TEST
                 exit_verilator = cc2mem_i.data[31:0];
  `else
                 exit_verilator = cc2mem_i.data[31:0];
                 $finish;
  `endif
`else
                 $finish;
`endif

            end
            // print
            else begin
                if(rom_q[struct_addr >> apd_pkg::LOG_BYTE_PER_LINE] == 32'd64) begin
                    addr        = rom_q[(struct_addr+32'd16) >> apd_pkg::LOG_BYTE_PER_LINE];
                    len         = rom_q[(struct_addr+32'd24) >> apd_pkg::LOG_BYTE_PER_LINE];
                    i           = 0;
                    cnt         = 0;
                    stop_printf = 1'b0;
                    while(stop_printf == 1'b0) begin
                        if (cnt >= len) begin
                            stop_printf = 1'b1;
                        end else begin
                            $write("%c", rom_q[(addr >> 3) + i][8*cnt[2:0]+:8]);
                            cnt = cnt + 1;
                            if (cnt[2:0] == 3'b00) begin
                                i = i + 1;
                            end
                        end
                    end
                    rom_q[32'h80001040 >> apd_pkg::LOG_BYTE_PER_LINE] = 32'b1; 
                end
            end
        end else begin
            for(int i = 0; i < 8; i++)
                if (cc2mem_i.byte_mask[i] & lsu_write_en)
                    rom_q[cc2mem_i.paddr >> apd_pkg::LOG_BYTE_PER_LINE][i*8 +: 8]  = cc2mem_i.data[i*8 +: 8];
        end
    end
    
endmodule