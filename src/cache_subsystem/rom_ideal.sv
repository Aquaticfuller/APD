// This ideal I$ is a temporary workaround

module rom_ideal 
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
  input  dcache_req_lsu2dc_t     lsu2dc_i,
  output dcache_req_dc2lsu_t     dc2lsu_o // its vaddr not used yet
  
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
//            if (lsu2dc_i.byte_mask[i] & lsu_write_en)
//                rom_q[lsu2dc_i.vaddr >> apd_pkg::LOG_BYTE_PER_LINE][i*8 +: 8]  = lsu2dc_i.data[i*8 +: 8];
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
    assign rom_read_index = lsu_read_en ? lsu2dc_i.vaddr : (fr_read_en ? fr2ic_i.vaddr : '0);
//    always @(*) begin
//        $display("rom_read_index = %h", rom_read_index);
//        $display("lsu_read_en = %h", lsu_read_en);
//        $display("lsu2dc_i.vaddr = %h; fr2ic_i.vaddr = %h", lsu2dc_i.vaddr, fr2ic_i.vaddr);
//    end
    
    always_comb begin : read_rom_comb
       rom_output =  rom_q[(rom_read_index >> apd_pkg::LOG_BYTE_PER_LINE)];
    end
    
    // ic2frontend
    assign ic2fr_o.data  = rom_output;
    assign ic2fr_o.valid = rom_valid_q && fr2ic_i.req && !lsu_read_en;
    assign ic2fr_o.ready = rom_ready_q && !lsu_read_en; // wordaround, TODO
    assign ic2fr_o.vaddr = {fr2ic_i.vaddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}}; 
    
    // dc2lsu
    assign dc2lsu_o.data = rom_output;
    assign dc2lsu_o.valid = rom_valid_q && lsu_read_en; // it is a valid load
    assign dc2lsu_o.ready = rom_ready_q; // TODO
    assign dc2lsu_o.vaddr = {lsu2dc_i.vaddr[riscv_pkg::VLEN-1:apd_pkg::LOG_BYTE_PER_LINE], {apd_pkg::LOG_BYTE_PER_LINE{1'b0}}}; 
    
    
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
    assign a1 = (lsu2dc_i.vaddr == 'h80001000);
    assign a2 = ((|lsu2dc_i.data[7:0]) == 1'b1);
    always @(posedge clk_i) begin
        if (lsu2dc_i.vaddr == 'h80001000) begin // && ((|lsu2dc_i.data[7:0]) == 1'b1)) begin 
            // $display("wb_pc: %h", top_u.dut.is_stage_u.issue_u.wb_pc);
            // $display("mcycle: %h", top_u.dut.ex_stage_u.mcycle);
            
            struct_addr = lsu2dc_i.data[31:0];
            
            // exit
            if (lsu2dc_i.data[0:0] == 1'b1) begin
                 $display("receive exit code: %x", lsu2dc_i.data[63:0]);
                 $finish;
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
//                            case (cnt[2:0])
//                            3'b00:
//                                $write("%c", rom_q[(addr >> 3) + i][7:0]);
//                            3'b01:
//                                $write("%c", rom_q[(addr >> 3) + i][15:8]);
//                            3'b10:
//                                $write("%c", rom_q[(addr >> 3) + i][23:16]);
//                            default: //2'b11:
//                                $write("%c", rom_q[(addr >> 3) + i][31:24]);
//                            endcase
                            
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
                if (lsu2dc_i.byte_mask[i] & lsu_write_en)
                    rom_q[lsu2dc_i.vaddr >> apd_pkg::LOG_BYTE_PER_LINE][i*8 +: 8]  = lsu2dc_i.data[i*8 +: 8];
        end
    end
    
endmodule