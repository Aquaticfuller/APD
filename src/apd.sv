
module apd 
import riscv_pkg::*; 
import apd_pkg::*;
#()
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
    logic               id2is_valid;
    inst_id2is_t        id2is_fifo_out;
    logic[apd_pkg::ISSUE_NUM-1:0] id2is_fifo_full;
    logic[apd_pkg::ISSUE_NUM-1:0] id2is_fifo_empty;
    logic[apd_pkg::ISSUE_NUM-1:0] id2is_fifo_pop_req;
    fu_data_t           is2ex_entry;
    logic               is2ex_entry_valid;
    logic               ex_ready;
    ex2wb_t             ex2wb;
    logic               commit_valid;
    apd_pkg::bp_resolve_t resolved_branch;
    logic               resolved_branch_valid;
    logic                csr_flush; // exception or csr flush when some csrs are writed
    logic [riscv_pkg::VLEN-1:0] csr_flush_pc;
    logic [riscv_pkg::VLEN-1:0] flush_pc;
    dcache_req_dc2lsu_t dc2lsu;
    dcache_req_lsu2dc_t lsu2dc;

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
        .flush_pc_i     ( flush_pc          ), // TODO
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
    rom_ideal #(
        .ROM_LINE_WIDTH  ( ApdDefaultConfig.ICacheWidth      ),
        .ROM_ROW_NUM     ( 4096 )
    ) rom_ideal_u (
        .clk_i          ( clk_i          ),
        .rst_ni         ( rst_ni         ),
        .flush_i        ( '0          ),       // TODO
        .fr2ic_i        ( fr2ic          ),        // TODO
        .ic2fr_o        ( ic2fr          ),
        .lsu2dc_i       ( lsu2dc         ), //TODO
        .dc2lsu_o       ( dc2lsu         ) //TODO
    );
    
    // --------------------
    // Instruction Decoder
    // --------------------
    id_stage id_stage_u (
        .clk_i              ( clk_i             ),
        .rst_ni             ( rst_ni            ),
        .flush_i            ( flush             ),
        // from IF
        .inst_entry_f2d_i   ( fr2id             ),
        .inst_entry_d2f_ready_o( id_ready_id2fr ),
        // to IS TODO
        .issue_entry_id2issue_o ( id2is_fifo_in           ),
        .id2is_valid_o          ( id2is_valid             ),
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
                .empty_o            ( id2is_fifo_empty[i]       ), // TODO
                .data_i             ( id2is_fifo_in.issue_inst[i]         ),
                .push_i             ( id2is_valid                         ),
                .data_o             ( id2is_fifo_out.issue_inst[i]        ), // TODO
                .pop_i              ( id2is_fifo_pop_req[i]         )   // TODO
            );
        end
    endgenerate
    
    // -------------------
    // ISSUE stage TODO
    // -------------------
    is_stage is_stage_u (
        .clk_i                  ( clk_i                 ),
        .rst_ni                 ( rst_ni                ),
        .flush_i                ( flush                 ),
        
        // from ID2IS FIFO
        .id2is_fifo_pop_req_o   ( id2is_fifo_pop_req    ),
        .inst_entry_id2is_i     ( id2is_fifo_out        ),
        .fifo_empty_i           ( id2is_fifo_empty      ),
        
        // to EX
        .is2ex_o                ( is2ex_entry           ), 
        .is2ex_valid_o          ( is2ex_entry_valid     ),
        .ex_ready_i             ( ex_ready              ),
        
        // from EX to write back
        .ex2wb_i                ( ex2wb                 ),
        // from EX
        .commit_valid_i         ( commit_valid          )
    );
    // ---------------
    // EX stage
    // ---------------
    ex_stage ex_stage_u (
        .clk_i              ( clk_i                 ),
        .rst_ni             ( rst_ni                ),
        .flush_i            ( flush                 ),
        
        // from ISSUE
        .is_entry_i         ( is2ex_entry           ),
        .is_entry_valid_i   ( is2ex_entry_valid     ),
        .ex_ready_o         ( ex_ready              ),
        
        // to COMMIT
        .ma_ready_i         ( '1                    ), //TODO
        
        // to ISSUE for write back
        .ex2wb_o            ( ex2wb                 ),        
        // to ISSUE 
        .commit_valid_o     ( commit_valid          ),
        
        // to control for flush
        .resolved_branch_o  ( resolved_branch       ),
        .resolved_branch_valid_o ( resolved_branch_valid ),
        .csr_flush_o        ( csr_flush             ), // exception or csr flush when some csrs are writed
        .csr_flush_pc_o     ( csr_flush_pc          ),
        
        // to/from memory
        .lsu2dc_o           ( lsu2dc                ),
        .dc2lsu_i           ( dc2lsu                ), // its vaddr not used yet
        
        // for CSR
        .boot_addr_i        ( boot_addr_i           ),
        .hart_id_i          ( hart_id_i             )
    );
    
    // -------------
    // COMMIT stage
    // -------------
    
    // ----------
    // Control
    // ----------
    control control_u (
        .clk_i  ( clk_i         ),
        .rst_ni ( rst_ni        ),
        .resolved_branch_i( resolved_branch   ),
        .resolved_branch_valid_i ( resolved_branch_valid ),
        .csr_flush_i        ( csr_flush             ), // exception or csr flush when some csrs are writed
        .csr_flush_pc_i     ( csr_flush_pc          ),
        .flush_o    ( flush     ),
        .flush_pc_o ( flush_pc  )
    );
    
endmodule