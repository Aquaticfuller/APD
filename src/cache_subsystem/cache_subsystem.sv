module cache_subsystem 
  import riscv_pkg::*;
  import apd_pkg::*;
#(
  parameter ADDR_SIZE      = riscv_pkg::PLEN, 
  parameter LINE_BYTE      = apd_pkg::BYTE_PER_LINE,
  parameter BYTE_LEN       = 8,
  parameter DATA_WIDTH     = LINE_BYTE*BYTE_LEN // line = 256
)
(
  input logic                            clk_i,
  input logic                            rst_ni,
//   // I$ ------
//   input  logic                           icache_enable_i,        // enable icache (or bypass e.g: in debug mode)
//   input  logic                           icache_flush_i,         // flush the icache, flush and kill have to be asserted together
//   output logic                           icache_miss_o,          // to performance counter
//   // address translation requests
//   input  icache_areq_i_t                 icache_areq_i,          // to/from frontend
//   output icache_areq_o_t                 icache_areq_o,
//   // data requests
//   input  icache_dreq_i_t                 icache_dreq_i,          // to/from frontend
//   output icache_dreq_o_t                 icache_dreq_o,
  // D$ ------
  // Cache management
  input  logic                           dcache_enable_i,        
  input  logic                           dcache_flush_i,         // high until acknowledged
  output logic                           dcache_flush_ack_o,     // send a single cycle acknowledge signal when the cache is flushed
  output logic                           dcache_miss_o,          // we missed on a ld/st
  // Request ports
  input  dcache_req_i_t   [1:0]          dcache_req_ports_i,     // to/from LSU // 0:ld, 1:st
  output dcache_req_o_t   [1:0]          dcache_req_ports_o,     // to/from LSU // 0:ld, 1:st
  output logic                           dcache_ready_o,
  // memory side // TODO axi interfice
//   output apd_axi_pkg::req_t             axi_req_o,
//   input  apd_axi_pkg::resp_t            axi_resp_i
    output dcache_req_cc2mem_t           cc2mem_o,
    input  dcache_req_mem2cc_t           mem2cc_i
);

    // to memery interface
    logic                       l2_wb_en;
    logic [ADDR_SIZE-1:0]       l2_wb_addr;
    logic [DATA_WIDTH-1:0]      l2_wb_data;
    logic                       l2_rm_en;
    logic [ADDR_SIZE-1:0]       l2_rm_addr;
    
  
    // Uncached
    logic  uncached_addr_range_en; //TODO
    
    // Control signal
    logic  l1_ld_rd_en;
    logic  l1_st_wt_en;
    logic  dc_req_valid;
    logic  dc_inst_finish_en;
    
    assign l1_ld_rd_en        = dcache_req_ports_i[0].req_valid && !dcache_req_ports_i[0].data_we;
    assign l1_st_wt_en        = dcache_req_ports_i[1].req_valid &&  dcache_req_ports_i[1].data_we;
    assign dc_req_valid       = l1_ld_rd_en || l1_st_wt_en;
    assign dc_inst_finish_en  = dc_req_valid ? (dcache_req_ports_o[0].data_rvalid || dcache_req_ports_o[1].data_wgrant) : '1;
    
    logic  l1_hit_en;
    logic  l1_hit_en_last;
    logic  l1_rd_miss_en;
    logic  l1_wt_miss_en;
    
    assign l1_hit_en         = ((l1_ld_rd_en && !l1_rd_miss_en) || (l1_st_wt_en && !l1_wt_miss_en)) && (uncached_addr_range_en ? !l1_hit_en_last : '1);
    always_ff @(posedge clk_i or negedge rst_ni) begin
      if(!rst_ni)
        l1_hit_en_last <= '0;
      else
        l1_hit_en_last <= l1_hit_en;
    end

    // data to write
    cc_data_t           cc_write_data;
    cc_byte_mask_t      cc_write_mask;
    xlen_t              cc_read_data;
    dcache_req_i_t      dcache_req_data; // load have higher priority
    assign dcache_req_data = l1_ld_rd_en ? dcache_req_ports_i[0] : dcache_req_ports_i[1];
    
    always_comb begin
      unique case (dcache_req_data.address[5:3])
        3'b000: begin
          cc_write_data = {448'h0, dcache_req_data.data_wdata};
          cc_write_mask = {56'h0,  dcache_req_data.data_be};
        end
        3'b001: begin
          cc_write_data = {384'h0, dcache_req_data.data_wdata, 64'h0};
          cc_write_mask = {48'h0, dcache_req_data.data_be, 8'h0};
        end
        3'b010: begin
          cc_write_data = {320'h0, dcache_req_data.data_wdata, 128'h0};
          cc_write_mask = {40'h0, dcache_req_data.data_be, 16'h0};
        end
        3'b011: begin
          cc_write_data = {256'h0, dcache_req_data.data_wdata, 192'h0};
          cc_write_mask = {32'h0, dcache_req_data.data_be, 24'h0};
        end
        3'b100: begin
          cc_write_data = {192'h0, dcache_req_data.data_wdata, 256'h0};
          cc_write_mask = {56'h0,  dcache_req_data.data_be, 32'h0};
        end
        3'b101: begin
          cc_write_data = {128'h0, dcache_req_data.data_wdata, 320'h0};
          cc_write_mask = {48'h0, dcache_req_data.data_be, 40'h0};
        end
        3'b110: begin
          cc_write_data = {64'h0, dcache_req_data.data_wdata, 384'h0};
          cc_write_mask = {40'h0, dcache_req_data.data_be, 48'h0};
        end
        3'b111: begin
          cc_write_data = {dcache_req_data.data_wdata, 448'h0};
          cc_write_mask = {32'h0, dcache_req_data.data_be, 56'h0};
        end
        default: begin
          cc_write_data = '0;
          cc_write_mask = '0;
        end
      endcase
    end
    
    logic dc_ready; //TODO
    data_cache_mesi #(
      .ADDR_SIZE(ADDR_SIZE), 
      .LINE_BYTE(LINE_BYTE)
    // .MEM_DEPTH(1024)
    ) data_cache_mesi_u(
    .clk_i                          ( clk_i                  ),
    .rst_ni                         ( rst_ni                 ),
    .dc_inst_finish_en              ( dc_inst_finish_en      ),
    .data_addr_i                    ( dcache_req_data.address), // TODO, the vaddr from cpu need to be translated to paddr
    .store_data_i                   ( cc_write_data          ), 
    .load_data_o                    ( cc_read_data           ),
    .CS                             ( dcache_enable_i        ),
    .MemR_en_i                      ( l1_ld_rd_en            ), 
    .MemW_en_i                      ( l1_st_wt_en            ),
    .byte_enable_i                  ( cc_write_mask          ),
    .readMiss_o                     ( l1_rd_miss_en          ),    // read miss
    .writeMiss_o                    ( l1_wt_miss_en          ),     // write miss
    .ready_o                        ( dc_ready               ),
    // L2
    // L2 signals
    .l2_ready_i                     ( mem2cc_i.ready         ),
    // write back
    .l2_wb_en_o                     ( l2_wb_en               ),
    .l2_wb_addr_o                   ( l2_wb_addr             ),
    .l2_wb_data_o                   ( l2_wb_data             ),
    // read miss
    .l2_rm_en_o                     ( l2_rm_en               ),
    .l2_rm_addr_o                   ( l2_rm_addr             ),
    .l2_valid_en_i                  ( mem2cc_i.valid         ),
    .l2_addr_i                      ( mem2cc_i.paddr         ),
    .l2_data_i                      ( mem2cc_i.data          ),
    // uncached
    .uncached_addr_range_en         ( uncached_addr_range_en ),
    .l2_mask_i                      ( '1                     ) // TODO
  );
    // to lsu interface
    assign dcache_ready_o                     = dc_ready; // TODO
      // read
    assign dcache_req_ports_o[0].data_rdata   = cc_read_data;
    assign dcache_req_ports_o[0].data_rvalid  = l1_ld_rd_en && l1_hit_en;
    assign dcache_req_ports_o[0].vaddr        = dcache_req_data.address; // TODO
      // write
    assign dcache_req_ports_o[1].data_wgrant  = l1_st_wt_en && l1_hit_en;
    assign dcache_req_ports_o[1].vaddr        = dcache_req_data.address; // TODO
     
    // to memery interface
    assign cc2mem_o.byte_mask = (l2_wb_en && ~uncached_addr_range_en) ? {LINE_BYTE{1'b1}} : cc_write_mask;
    assign cc2mem_o.data      = l2_wb_en ? l2_wb_data : cc_write_data;
    assign cc2mem_o.paddr     = l2_wb_en ? l2_wb_addr
                              :(l2_rm_en ? l2_rm_addr : dcache_req_data.address); // TODO, the vaddr from cpu need to be translated to paddr
    assign cc2mem_o.rw_req    = l2_wb_en || l1_st_wt_en;
    assign cc2mem_o.valid     = l2_wb_en || l2_rm_en; // TODO, handling exception
    
    
    // Uncached
    assign uncached_addr_range_en = 0; //TODO
    
    
    

endmodule