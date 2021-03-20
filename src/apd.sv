
module apd import riscv_pkg::*; #()
(
    input logic         clk_i,
    input logic         rst_ni,

    input logic [riscv_pkg::VLEN-1:0]  boot_addr_i,
    input logic [63:0]  hart_id_i
);
    
    icache_req_f2ic_t   fr2ic;
    icache_req_ic2f_t   ic2fr;
    inst_f2d_t          fr2id;
    logic               id_ready_id2fr;
    inst_id2is_t        id2is_fifo_in;
    inst_id2is_t        id2is_fifo_out;
    logic[apd_pkg::ISSUE_NUM-1:0] id2is_fifo_full;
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
        .flush_pc_i     ( 39'h80001048      ), // TODO
        .flush_bp_i     ( '0),// TODO
        // global input
        .boot_addr_i    ( boot_addr_i       ),
    
        // Instruction Fetch
        .f2ic_o         ( fr2ic              ),
        .ic2f_i         ( ic2fr              ),
        
        // to ID 
        .inst_entry_f2d_o ( fr2id               ),
        .inst_entry_d2f_ready_i ( id_ready_id2fr    )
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
        .dreq_i         ( fr2ic          ),        // TODO
        .dreq_o         ( ic2fr          ),
        .icache_line_i   ('0), //TODO
        .wr_en_i        ( '0            ) //TODO
    );
    
    // --------------------
    // Instruction Decoder
    // --------------------
    id_stage id_stage_instance (
        .clk_i              ( clk_i             ),
        .rst_ni             ( rst_ni            ),
        .flush_i            ( flush             ),
        // from IF
        .inst_entry_f2d_i   ( fr2id             ),
        .inst_entry_d2f_ready_o( id_ready_id2fr ),
        // to IS TODO
        .issue_entry_id2issue_o(id2is_fifo_in           ),
        .issue_entry_id2issue_ready_i(~(|id2is_fifo_full))
    );


    // ---------------------------------
    // FIFO between ID stage and ISSUE
    // ---------------------------------
    genvar i;
    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            fifo #(
                .FALL_THROUGH   ( 1'b0          ),
                .dtype          ( id_per_issue_t),
                .DEPTH          ( 4             )
            ) fifo_u (
                .clk_i              ( clk_i         ),
                .rst_ni             ( rst_ni        ),
                .flush_i            ( flush         ), // TODO
                .gate_clock_en      ( 1'b1          ),
                .full_o             ( id2is_fifo_full[i]        ),
//                .empty_o            ( empty_o       ), // TODO
                .data_i             ( id2is_fifo_in.issue_inst[i]         ),
                .push_i             ( id2is_fifo_in.issue_inst[0].valid   ),
                .data_o             ( id2is_fifo_out.issue_inst[i]        ), // TODO
                .pop_i              ( '1         )   // TODO
            );
        end
    endgenerate
    
endmodule