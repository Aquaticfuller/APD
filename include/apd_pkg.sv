package apd_pkg;
    import riscv_pkg::*;

    // -------------------
    // Global Configure
    // -------------------
    typedef struct packed {
      // BPs
      int               RASDepth;
      int               BTBEntries;
      int               BHTEntries;
      // I$
      int               ICacheWidth;
      int               ICacheLineNum;
      int               ICacheWayNum;
    } apd_cfg_t;

    localparam apd_cfg_t ApdDefaultConfig = '{
      // BPs
      RASDepth: 2,
      BTBEntries: 32,
      BHTEntries: 128,
      // I$
      ICacheWidth: 64,
      ICacheLineNum: 1024,
      ICacheWayNum: 1
    };

    // -------------------
    // I$ parameter
    // -------------------
    localparam ICACHE_LINE_WIDTH   = ApdDefaultConfig.ICacheWidth;

    // -------------------
    // Fetch stage
    // -------------------
    // ib
    localparam IB_FIFO_DEPTH    = 16;
    localparam FETCH_WIDTH      = ICACHE_LINE_WIDTH;
    // max insts can fetch on 1 request (compressed instructions 16 bits)
    localparam INSTR_PER_FETCH  = FETCH_WIDTH / 16;
    typedef logic [15:0] rvc_inst_t;
    function logic is_inst_rvc(logic [1:0] inst_msb);
        return (inst_msb != 2'b11);
    endfunction

    // btb
    localparam BTB_OFFSET_LEN    = $clog2(INSTR_PER_FETCH);
    localparam BTB_INDEX_LEN     = $clog2(ApdDefaultConfig.BTBEntries / INSTR_PER_FETCH);
    localparam BTB_TAG_LEN       = riscv_pkg::VLEN - BTB_OFFSET_LEN - BTB_INDEX_LEN;

    typedef struct packed {
        logic                       valid;
        logic [riscv_pkg::VLEN-1:0] pc;             // update at PC
        logic [riscv_pkg::VLEN-1:0] target_address;
    } btb_update_t;

    typedef struct packed {
        logic                       valid;
        logic [BTB_TAG_LEN - 1:0]   tag;
        logic [riscv_pkg::VLEN-1:0] target_address;
    } btb_entry_t;

    typedef struct packed {
        logic                       valid;
        logic [riscv_pkg::VLEN-1:0] target_address;
    } btb_output_t;




    // -------------------
    // Icache to frontend
    // -------------------
    // I$ data requests
    typedef struct packed {
        logic                       req;                    // request a new line
        logic [riscv_pkg::VLEN-1:0] vaddr;                  
    } icache_req_f2ic_t;

    typedef struct packed {
        logic                       ready;                  // icache is ready
        logic                       valid;                  // the data is valid
        logic [FETCH_WIDTH-1:0]     data;                   
        logic [riscv_pkg::VLEN-1:0] vaddr;                  // virtual address out
    } icache_req_ic2f_t;

endpackage // apd_pkg