
module frontend import apd_pkg::*; #(
    parameter apd_pkg::apd_cfg_t ApdCfg = apd_pkg::ApdDefaultConfig
) (
    input  logic                            clk_i,
    input  logic                            rst_ni,
    input  logic                            flush_i,
    input  logic                            flush_bp_i,
    // global input
    input  logic [riscv_pkg::VLEN-1:0]      boot_addr_i,

    // Instruction Fetch
    output icache_req_f2ic_t                 f2ic_o,
    input  icache_req_ic2f_t                 ic2f_i
);


    
    // ---------------------
    // Instruction Buffer
    // ---------------------
    logic [31:0]            inst_out; // TODO
    logic                   inst_valid; // TODO
    logic                   ld_line;// TODO
    inst_buffer #(
        .DEPTH(apd_pkg::IB_FIFO_DEPTH), 
        .LINEWIDTH(apd_pkg::FETCH_WIDTH)
    ) inst_buffer_u
    (
        .clk_i          ( clk_i         ), 
        .rst_ni         ( rst_ni         ),
        .flush          ( flush_bp_i    ),                         //flush instructin buffer

        // following: TODO
       .stall           ( '0            ),                         //pipeline stall
       .line_in         ( '0            ),     //instruction in
       .line_ready      ( '0            ),  //memory system is ready
       .line_valid      ( '0            ),
   
       .ld_line,     //prefetch a line (split transaction)
       .inst_re         ( '0            ),
       .*
    //    .inst_out,
    //    .inst_valid
    );
    
    // ---------------------
    // BTB
    // ---------------------
    apd_pkg::btb_output_t [apd_pkg::INSTR_PER_FETCH-1:0] btb_prediction_o; //TODO
    btb #(
        .NR_ENTRIES(apd_pkg::ApdDefaultConfig.BTBEntries)
    ) btb_u
    (
        .clk_i          ( clk_i         ),
        .rst_ni         ( rst_ni         ),
        .btb_flush_i    ( '0),// TODO, from ex
        .vpc_i          ( '0),// TODO
        .btb_update_i   ( '0),// TODO, from ex
        .*
    );

endmodule