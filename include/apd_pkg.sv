package apd_pkg;
    import riscv::*;

    // -------------------
    // I$ parameter
    // -------------------
    localparam ICACHE_LINE_WIDTH   = 64;

    // -------------------
    // Fetch stage
    // -------------------
    localparam IB_FIFO_DEPTH    = 16;
    localparam FETCH_WIDTH      = ICACHE_LINE_WIDTH;
    // max insts can fetch on 1 request (compressed instructions 16 bits)
    localparam INSTR_PER_FETCH  = FETCH_WIDTH / 16;

    function logic is_inst_rvc(logic [1:0] inst_msb);
        return (inst_msb != 2'b11);
    endfunction




    // -------------------
    // Icache to frontend
    // -------------------
    // I$ data requests
    typedef struct packed {
        logic                     req;                    // request a new line
        logic [riscv::VLEN-1:0]   vaddr;                  
    } icache_dreq_i_t;

    typedef struct packed {
        logic                     ready;                  // icache is ready
        logic                     valid;                  // the data is valid
        logic [FETCH_WIDTH-1:0]   data;                   
        logic [riscv::VLEN-1:0]   vaddr;                  // virtual address out
    } icache_dreq_o_t;

endpackage // apd_pkg