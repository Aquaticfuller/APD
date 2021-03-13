
module apd import riscv_pkg::*; #()
(
    input logic         clk_i,
    input logic         rst_ni,

    input logic [riscv_pkg::VLEN-1:0]  boot_addr_i,
    input logic [63:0]  hart_id_i
);
    
    icache_req_f2ic_t   f2ic;
    icache_req_ic2f_t   ic2f;

    // ---------------------
    // Front End
    // ---------------------
    logic flush; // TODO

    frontend #(
        .ApdCfg(apd_pkg::ApdDefaultConfig)
    ) frontend_u 
    (
        .clk_i          ( clk_i             ),
        .rst_ni         ( rst_ni            ),
        .flush_i        ( flush             ),// TODO
        .flush_pc_i     ( 'h80001048        ), // TODO
        .flush_bp_i     ( '0),// TODO
        // global input
        .boot_addr_i    ( boot_addr_i       ),
    
        // Instruction Fetch
        .f2ic_o         ( f2ic              ),
        .ic2f_i         ( ic2f              )
    );
    
    // ---------------------
    // Instruction Cache
    // ---------------------
    icache_ideal #(
        .ICACHE_LINE_WIDTH  ( ApdDefaultConfig.ICacheWidth      ),
        .ICACHE_ROW_NUM     ( 4096 ),
        .ICACHE_WAY_NUM     ( ApdDefaultConfig.ICacheWayNum     )
    ) icache_ideal_u (
        .clk_i          ( clk_i         ),
        .rst_ni         ( rst_ni        ),
        .flush_i ('0),       // TODO
        .dreq_i         ( f2ic          ),        // TODO
        .dreq_o         ( ic2f          ),
        .icache_line_i   ('0), //TODO
        .wr_en_i        ( '0            ) //TODO
    );
    


endmodule