
module frontend import apd_pkg::*; #(
    parameter apd_pkg::apd_cfg_t ApdCfg = apd_pkg::ApdDefaultConfig
) (
    input  logic                            clk_i,
    input  logic                            rst_i,
    input  logic                            flush_i,
    input  logic                            flush_bp_i,
    // global input
    input  logic [riscv_pkg::VLEN-1:0]      boot_addr_i,

    // Instruction Fetch
    output icache_req_f2i_t                 icache_req_o,
    input  icache_req_i2f_t                 icache_req_i
);
    // ---------------------
    // Instruction Buffer
    // ---------------------
    
    inst_buffer #(
        .DEPTH(apd_pkg::IB_FIFO_DEPTH), 
        .LINEWIDTH(apd_pkg::FETCH_WIDTH)
    ) inst_buffer_u
    (
        .clk_i          ( clk_i         ), 
        .rst_i          ( rst_i         ),
        .flush          ( flush_bp_i    )//,                         //flush instructin buffer
//        .stall          ( stall         ),//todo                         //pipeline stall
//        input  logic [LINEWIDTH-1:0]   line_in,     //instruction in
//        input  logic                   line_ready,  //memory system is ready
//        input  logic                   line_valid,  
//    
//        output logic                   ld_line,     //prefetch a line (split transaction)
//        input  logic                   inst_re,
//        output logic [31:0]            inst_out,
//        output logic                   inst_valid
    );
    
    // ---------------------
    // BTB
    // ---------------------
    btb #(
        .NR_ENTRIES(apd_pkg::ApdDefaultConfig.BTBEntries)
    ) btb_u
    (
        .clk_i          ( clk_i         ),
        .rst_i          ( rst_i         ),
        .btb_flush_i,   // todo, from ex
        .vpc_i,         // todo
        .btb_update_i,  // todo, from ex
    );

endmodule