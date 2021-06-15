// This ideal Memory is a temporary workaround

module rom_ideal_uncached 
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
  // mmu ptw
  input  mmu_req_mmu2mem_t    mmu2mem_i,
  output mmu_req_mem2mmu_t    mem2mmu_o,
  // data reqs
  input  dcache_req_lsu2dc_t     lsu2dc_i,
  output dcache_req_dc2lsu_t     dc2lsu_o 
  
);

    logic[ROM_LINE_WIDTH-1:0] rom_q[bit[36-1:0]];
    logic[ROM_LINE_WIDTH-1:0] rom_output;
    logic[ROM_LINE_WIDTH-1:0] rom_output_fr;
    logic[36-1:0]             rom_read_index;
    logic[36-1:0]             rom_read_index_fr;
    logic                     rom_valid_q;
    logic                     rom_ready_q;
    
    logic                     lsu_read_en; // frontend and lsu can only one read per time
    logic                     lsu_write_en;
    logic                     fr_read_en; 
    logic                     mmu_read_en; 

    // logic [511:0] a_line, b_line, c_line, d_line;
    // logic [39-1:0] a_addr, b_addr;
    // logic a_addr_en, b_addr_en;

//    // -----------
//    // Update ROM
//    // -----------
//
//    always_ff @(posedge clk_i or negedge rst_ni) begin
//        for(int i = 0; i < 8; i++)
//            if (lsu2dc_i.byte_mask[i] & lsu_write_en)
//                rom_q[lsu2dc_i.paddr >> apd_pkg::LOG_BYTE_PER_LINE][i*8 +: 8]  = lsu2dc_i.data[i*8 +: 8];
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
    
    assign lsu_read_en    = lsu2dc_i.valid && !lsu2dc_i.rw_req;
    assign lsu_write_en   = lsu2dc_i.valid && lsu2dc_i.rw_req;
    assign fr_read_en     = fr2ic_i.req;
    assign mmu_read_en    = mmu2mem_i.data_req;
    assign rom_read_index = lsu_read_en ? lsu2dc_i.paddr : (mmu_read_en ? mmu2mem_i.paddr : '0);
    assign rom_read_index_fr = fr_read_en ? fr2ic_i.paddr : '0;
//    always @(*) begin
//        $display("rom_read_index = %h", rom_read_index);
//        $display("lsu_read_en = %h", lsu_read_en);
//        $display("lsu2dc_i.paddr = %h; fr2ic_i.paddr = %h", lsu2dc_i.paddr, fr2ic_i.paddr);
//    end
    

    always_comb begin : read_rom_comb
        rom_output = '0;
        rom_output_fr = '0;
        if(!rst_ni) begin
            rom_output = '0;
            rom_output_fr = '0;
        end else begin
            // $display("rom_read_index = %h", rom_read_index);
            if(rom_valid_q && (lsu_read_en || mmu_read_en)) begin
                rom_output      =  rom_q[(rom_read_index >> apd_pkg::LOG_BYTE_PER_LINE)];
            end
            if(fr_read_en) begin
                rom_output_fr   =  rom_q[(rom_read_index_fr >> apd_pkg::LOG_BYTE_PER_LINE)];
            end
            
            // b_line = rom_q[rom_read_index >> apd_pkg::LOG_BYTE_PER_LINE];
            // b_addr = rom_read_index;
            // b_addr_en = (rom_read_index == 39'h8101fec0);
        end
        // c_line = rom_q[(39'h8101fec0 >> apd_pkg::LOG_BYTE_PER_LINE)];
        // d_line = rom_q[(39'h8101fe90 >> apd_pkg::LOG_BYTE_PER_LINE)];
    end


    // ic2frontend
    assign ic2fr_o.data  = rom_output_fr;
    assign ic2fr_o.valid = rom_valid_q && fr2ic_i.req;
    assign ic2fr_o.ready = rom_ready_q; // wordaround, TODO
    assign ic2fr_o.paddr = {fr2ic_i.paddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}}; 
    
    // dc2lsu
    assign dc2lsu_o = dcache_req_dc2lsu_t'{
        ready           : rom_ready_q,
        valid           : rom_valid_q && lsu_read_en,
        data            : rom_output,
        paddr           : {lsu2dc_i.paddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}},

        l1d_in_fence_en : 0,
        l2_in_fence_en  : 0
    };

    cc_byte_mask_t  lsu_byte_mask;
    cc_data_t       lsu_write_data;
    always_comb begin
      unique case (lsu2dc_i.paddr[5:3])
        3'b000: begin
          lsu_write_data = {448'h0, lsu2dc_i.data};
          lsu_byte_mask = {56'h0,  lsu2dc_i.byte_mask};
        end
        3'b001: begin
          lsu_write_data = {384'h0, lsu2dc_i.data, 64'h0};
          lsu_byte_mask = {48'h0, lsu2dc_i.byte_mask, 8'h0};
        end
        3'b010: begin
          lsu_write_data = {320'h0, lsu2dc_i.data, 128'h0};
          lsu_byte_mask = {40'h0, lsu2dc_i.byte_mask, 16'h0};
        end
        3'b011: begin
          lsu_write_data = {256'h0, lsu2dc_i.data, 192'h0};
          lsu_byte_mask = {32'h0, lsu2dc_i.byte_mask, 24'h0};
        end
        3'b100: begin
          lsu_write_data = {192'h0, lsu2dc_i.data, 256'h0};
          lsu_byte_mask = {56'h0,  lsu2dc_i.byte_mask, 32'h0};
        end
        3'b101: begin
          lsu_write_data = {128'h0, lsu2dc_i.data, 320'h0};
          lsu_byte_mask = {48'h0, lsu2dc_i.byte_mask, 40'h0};
        end
        3'b110: begin
          lsu_write_data = {64'h0, lsu2dc_i.data, 384'h0};
          lsu_byte_mask = {40'h0, lsu2dc_i.byte_mask, 48'h0};
        end
        3'b111: begin
          lsu_write_data = {lsu2dc_i.data, 448'h0};
          lsu_byte_mask = {32'h0, lsu2dc_i.byte_mask, 56'h0};
        end
        default: begin
          lsu_write_data = '0;
          lsu_byte_mask = '0;
        end
      endcase
    end

    // mem2mmu
    assign mem2mmu_o.data_rdata  = rom_output;
    assign mem2mmu_o.data_rvalid = rom_valid_q && mmu2mem_i.data_req && !lsu_read_en;
    assign mem2mmu_o.data_gnt    = rom_ready_q && !lsu_read_en; // wordaround, TODO
    
    // -------
    // handle tohost call
    // -------
    logic[31:0] struct_addr;
    logic[31:0] addr;
    logic[31:0] len;
    logic[31:0] cnt;
    logic stop_printf;
    int i;
    // logic[5:0] prinf_cnt;
    
    logic a1, a2, a12_q;
    logic [31:0] exit_verilator;

    assign a1 = (lsu2dc_i.paddr == TOHOST_ADDR);// || (lsu2dc_i.paddr == 32'h80003000); // for rv64uc-p-rvc, whose tohost is 80003000
    assign a2 = ((|lsu2dc_i.data[31:0]) == 1'b1);
    always_ff @(posedge clk_i)begin
        a12_q <= a1 & a2;
    end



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
        // if(!rst_ni) prinf_cnt = 0;
        exit_verilator = '0;
        if (a1 && a2) begin 
            // $display("wb_pc: %h", top_u.dut.is_stage_u.rob_u.wb_pc);
            // $display("mcycle: %h", top_u.dut.ex_stage_u.mcycle);
            // $display("mcycle: %h", top_u.dut.ex_stage_u.csr_regfile_u.cycle_q);
            
            struct_addr = lsu2dc_i.data[31:0];
            // exit
`ifndef LAB_TEST
            if (lsu2dc_i.data[0:0] == 1'b1) begin
                $display("receive exit code: %x", lsu2dc_i.data[63:0]);
                $display("pc = %x", top_u.dut.is_stage_u.rob_u.wb_pc);
                $display("\nRun cycle = %d cycles", top_u.dut.csr_regfile_u.cycle_q);
                $display("Run instr = %d instrs", top_u.dut.csr_regfile_u.instret_q);
                $display("IPC       = %f instr/cycle", (top_u.dut.csr_regfile_u.instret_q * 1.0)
                                               / (top_u.dut.csr_regfile_u.cycle_q * 1.0));
                $display("Total load store Latency = %d cycles", 
                                    top_u.dut.performance_counter_u.l1i_hit_cycles_q 
                                +   top_u.dut.performance_counter_u.l1i_miss_cycles_q
                                +   top_u.dut.performance_counter_u.l1d_hit_cycles_q
                                +   top_u.dut.performance_counter_u.l1d_miss_cycles_q
                            );
                
                $display("bp_hit_q          = %d,", top_u.dut.performance_counter_u.bp_hit_q );
                $display("bp_miss_q         = %d,", top_u.dut.performance_counter_u.bp_miss_q );
                $display("bp hit rate       = %f%s\n", top_u.dut.performance_counter_u.bp_hit_q *1.0 
                                                    / (top_u.dut.performance_counter_u.bp_hit_q + top_u.dut.performance_counter_u.bp_miss_q ) * 1.0 * 100.0,
                                                    "%");
                $display("bp_call_q         = %d,", top_u.dut.performance_counter_u.bp_call_q );
                $display("bp_ret_q          = %d,", top_u.dut.performance_counter_u.bp_ret_q );
                $display("bp_call_miss_q    = %d,", top_u.dut.performance_counter_u.bp_call_miss_q );
                $display("bp_ret_miss_q     = %d,", top_u.dut.performance_counter_u.bp_ret_miss_q );
                $display("ras hit rate      = %f%s\n", (top_u.dut.performance_counter_u.bp_ras_hit_q * 1.0 )
                                                    / (  top_u.dut.performance_counter_u.bp_ras_hit_q * 1.0
                                                       + top_u.dut.performance_counter_u.bp_ras_miss_q * 1.0
                                                    ) * 100.0,
                                                    "%");
                $display("bp_ras_miss_q     = %d,", top_u.dut.performance_counter_u.bp_ras_miss_q );
                $display("ras miss in all bp miss = %f%s\n",( top_u.dut.performance_counter_u.bp_ras_miss_q * 1.0)
                                                    / ( top_u.dut.performance_counter_u.bp_miss_q * 1.0 ) * 100.0,
                                                    "%");
                
                $display("bp_btb_miss_q     = %d,", top_u.dut.performance_counter_u.bp_btb_miss_q - top_u.dut.performance_counter_u.bp_btb_bht_miss_q);
                $display("btb miss in all bp miss = %f%s\n",( top_u.dut.performance_counter_u.bp_btb_miss_q * 1.0 
                                                            - top_u.dut.performance_counter_u.bp_btb_bht_miss_q * 1.0)
                                                    / ( top_u.dut.performance_counter_u.bp_miss_q * 1.0 ) * 100.0,
                                                    "%");
                
                $display("bp_bht_miss_q     = %d,", top_u.dut.performance_counter_u.bp_bht_miss_q - top_u.dut.performance_counter_u.bp_btb_bht_miss_q);
                $display("bht miss in all bp miss = %f%s\n",( top_u.dut.performance_counter_u.bp_bht_miss_q * 1.0 
                                                            - top_u.dut.performance_counter_u.bp_btb_bht_miss_q * 1.0)
                                                    / ( top_u.dut.performance_counter_u.bp_miss_q * 1.0 ) * 100.0,
                                                    "%");

                $display("bp_btb_bht_miss_q = %d,", top_u.dut.performance_counter_u.bp_btb_bht_miss_q );
                $display("btb_bht together miss in all bp miss = %f%s\n",( top_u.dut.performance_counter_u.bp_btb_bht_miss_q * 1.0)
                                                    / ( top_u.dut.performance_counter_u.bp_miss_q * 1.0 ) * 100.0,
                                                    "%");
`else
            if (lsu2dc_i.data[0:0] == 1'b1) begin
                 $fwrite(fdebug, "%x\n", lsu2dc_i.data[63:0]);
                 $fwrite(fdebug, "Latency = %d cycles\n\n", top_u.dut.csr_regfile_u.cycle_q);
`endif

`ifdef VERILATOR
  `ifdef U_TEST
                 exit_verilator = lsu2dc_i.data[31:0];
  `else
                 exit_verilator = lsu2dc_i.data[31:0];
                 $finish;
  `endif
`else
                 $finish;
`endif

            end
            // print
            else if(!a12_q) begin
                if(rom_q[struct_addr >> apd_pkg::LOG_BYTE_PER_LINE][8*8-1:0] == 64'd64) begin
                    // addr        = rom_q[(struct_addr+32'd16) >> apd_pkg::LOG_BYTE_PER_LINE];
                    // len         = rom_q[(struct_addr+32'd24) >> apd_pkg::LOG_BYTE_PER_LINE];
                    addr        = rom_q[struct_addr >> apd_pkg::LOG_BYTE_PER_LINE][24*8-1:16*8];
                    len         = rom_q[struct_addr >> apd_pkg::LOG_BYTE_PER_LINE][32*8-1:24*8];
                    i           = 0;
                    cnt         = 0;
                    stop_printf = 1'b0;
                    // $display("line_to_print: %h", rom_q[addr >> apd_pkg::LOG_BYTE_PER_LINE]);
                    while(stop_printf == 1'b0) begin
                        if (cnt >= len) begin
                            stop_printf = 1'b1;
                        end else begin
                            $write("%c", rom_q[(addr >> apd_pkg::LOG_BYTE_PER_LINE) + i][8*cnt[LOG_BYTE_PER_LINE-1:0]+:8]);
                            cnt = cnt + 1;
                            if (cnt[LOG_BYTE_PER_LINE-1:0] == '0) begin
                                i = i + 1;
                            end
                        end
                    end
                    // $display("current mcycle = %h", top_u.dut.csr_regfile_u.cycle_q);
                    // if(prinf_cnt == 1) $finish;
                    // prinf_cnt = prinf_cnt + 1;
                    rom_q[32'h80001040 >> apd_pkg::LOG_BYTE_PER_LINE][63:0] = 64'b1; 
                end
            end
        end else begin
            for(int i = 0; i < ROM_LINE_WIDTH/8; i++) begin
                if (lsu_byte_mask[i] & lsu_write_en) begin
                    rom_q[lsu2dc_i.paddr >> apd_pkg::LOG_BYTE_PER_LINE][i*8 +: 8]  = lsu_write_data[i*8 +: 8];
                    // a_line = rom_q[lsu2dc_i.paddr >> apd_pkg::LOG_BYTE_PER_LINE];
                    // a_addr = lsu2dc_i.paddr;
                    // a_addr_en = (lsu2dc_i.paddr == 39'h8101fec0);
                end
                if (lsu_write_en) begin
                    struct_addr[i] = lsu2dc_i.paddr[i];
                end
            end
        end
    end

    // logic [511:0] a_line, b_line;
    // logic [36-1:0] a_addr;
    // assign a_addr = 39'h8101fec0 >> apd_pkg::LOG_BYTE_PER_LINE;
    // // logic a_addr_en, b_addr_en;
    // assign a_addr_en = (lsu2dc_i.paddr == 36'h8101fec0);
    // // assign b_addr_en = (lsu2dc_i.paddr == 32'h8101ff80);
    // always_comb begin
    //     a_line = rom_q[a_addr];
    // //     b_line = rom_q[(32'h8101ff80 >> apd_pkg::LOG_BYTE_PER_LINE)];
    // end
    
endmodule
