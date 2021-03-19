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
    
    localparam ISSUE_NUM = 2;
    // -------------------
    // I$ parameter
    // -------------------
    localparam ICACHE_LINE_WIDTH    = ApdDefaultConfig.ICacheWidth;
    localparam BYTE_PER_LINE        = ICACHE_LINE_WIDTH / 8;
    localparam LOG_BYTE_PER_LINE    = $clog2(BYTE_PER_LINE);

    // -------------------
    // Fetch stage
    // -------------------
    // ib
    localparam IB_FIFO_DEPTH    = 16;
    localparam FETCH_WIDTH      = ICACHE_LINE_WIDTH;
    localparam ENTRIESPERLINE = FETCH_WIDTH/16;
    
    localparam DEPTHMSB         = $clog2(IB_FIFO_DEPTH)-1;
    // max insts can fetch on 1 request (compressed instructions 16 bits)
    localparam INSTR_PER_FETCH  = FETCH_WIDTH / 16;
    typedef logic [DEPTHMSB:0] rd_ptr_t; 
    typedef logic [$clog2(ENTRIESPERLINE)-1:0] idx_per_ic_line_t;
    typedef struct packed {
        logic [15:0]                entry;
        logic [riscv_pkg::VLEN-1:0] addr;             // update at PC
    } ib_entry_t;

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

    // -------------------
    // Frontend to ID
    // -------------------
    typedef struct packed {
        logic [riscv_pkg::VLEN-1:0] addr;        // the address of the instructions from below
        logic [31:0]                inst;    // instruction word
        logic                       valid;
        logic                       is_rvc;
    } inst_per_issue_t;
    
    typedef struct packed {
        inst_per_issue_t [ISSUE_NUM-1:0] issue_inst;
    } inst_f2d_t;



    // ---------------------
    // ID to ISSUE
    // ---------------------
    
    typedef enum logic[3:0] {
        NONE,      // 0
        LOAD,      // 1
        STORE,     // 2
        ALU,       // 3
        CTRL_FLOW, // 4
        MULT,      // 5
        CSR,       // 6
        FPU,       // 7
        FPU_VEC    // 8
    } fu_t;
    localparam SupervisorIrq = 1;
    localparam MachineIrq = 0;
    typedef enum logic [6:0] { // basic ALU op
                               ADD, SUB, ADDW, SUBW,
                               // logic operations
                               XORL, ORL, ANDL,
                               // shifts
                               SRA, SRL, SLL, SRLW, SLLW, SRAW,
                               // comparisons
                               LTS, LTU, GES, GEU, EQ, NE,
                               // jumps
                               JALR, BRANCH,
                               // set lower than operations
                               SLTS, SLTU,
                               // CSR functions
                               MRET, SRET, DRET, ECALL, WFI, FENCE, FENCE_I, SFENCE_VMA, CSR_WRITE, CSR_READ, CSR_SET, CSR_CLEAR,
                               // LSU functions
                               LD, SD, LW, LWU, SW, LH, LHU, SH, LB, SB, LBU,
                               // Atomic Memory Operations
                               AMO_LRW, AMO_LRD, AMO_SCW, AMO_SCD,
                               AMO_SWAPW, AMO_ADDW, AMO_ANDW, AMO_ORW, AMO_XORW, AMO_MAXW, AMO_MAXWU, AMO_MINW, AMO_MINWU,
                               AMO_SWAPD, AMO_ADDD, AMO_ANDD, AMO_ORD, AMO_XORD, AMO_MAXD, AMO_MAXDU, AMO_MIND, AMO_MINDU,
                               // Multiplications
                               MUL, MULH, MULHU, MULHSU, MULW,
                               // Divisions
                               DIV, DIVU, DIVW, DIVUW, REM, REMU, REMW, REMUW,
                               // Floating-Point Load and Store Instructions
                               FLD, FLW, FLH, FLB, FSD, FSW, FSH, FSB,
                               // Floating-Point Computational Instructions
                               FADD, FSUB, FMUL, FDIV, FMIN_MAX, FSQRT, FMADD, FMSUB, FNMSUB, FNMADD,
                               // Floating-Point Conversion and Move Instructions
                               FCVT_F2I, FCVT_I2F, FCVT_F2F, FSGNJ, FMV_F2X, FMV_X2F,
                               // Floating-Point Compare Instructions
                               FCMP,
                               // Floating-Point Classify Instruction
                               FCLASS,
                               // Vectorial Floating-Point Instructions that don't directly map onto the scalar ones
                               VFMIN, VFMAX, VFSGNJ, VFSGNJN, VFSGNJX, VFEQ, VFNE, VFLT, VFGE, VFLE, VFGT, VFCPKAB_S, VFCPKCD_S, VFCPKAB_D, VFCPKCD_D
                             } fu_op;
    typedef enum logic [2:0] {
      NoCF,   // No control flow prediction
      Branch, // Branch
      Jump,   // Jump to address from immediate
      JumpR,  // Jump to address from registers
      Return  // Return Address Prediction
    } cf_t;    
    typedef struct packed {
        cf_t                    cf;              // type of control flow prediction
        logic [riscv_pkg::VLEN-1:0] predict_address; // target address at which to jump, or not
    } branchpredict_sbe_t; // TODO
    
    typedef struct packed {
         riscv_pkg::xlen_t       cause; // cause of exception
         riscv_pkg::xlen_t       tval;  // additional information of causing exception (e.g.: instruction causing it),
                             // address of LD/ST fault
         logic        valid;
    } exception_t;
    
    
    localparam NR_SB_ENTRIES = 8; // number of scoreboard entries
    localparam TRANS_ID_BITS = $clog2(NR_SB_ENTRIES); // depending on the number of scoreboard entries we need that many bits                      
    localparam REG_ADDR_SIZE = 6;
    
    typedef struct packed {
        logic [riscv_pkg::VLEN-1:0]   pc;            // PC of instruction
        logic [TRANS_ID_BITS-1:0] trans_id;      // this can potentially be simplified, we could index the scoreboard entry
                                                 // with the transaction id in any case make the width more generic
        fu_t                      fu;            // functional unit to use
        fu_op                     op;            // operation to perform in each functional unit
        logic [REG_ADDR_SIZE-1:0] rs1;           // register source address 1
        logic [REG_ADDR_SIZE-1:0] rs2;           // register source address 2
        logic [REG_ADDR_SIZE-1:0] rd;            // register destination address
        riscv_pkg::xlen_t             result;        // for unfinished instructions this field also holds the immediate,
                                                 // for unfinished floating-point that are partly encoded in rs2, this field also holds rs2
                                                 // for unfinished floating-point fused operations (FMADD, FMSUB, FNMADD, FNMSUB)
                                                 // this field holds the address of the third operand from the floating-point register file
        logic                     valid;         // is the result valid (execution finished)
        logic                     use_imm;       // should we use the immediate as operand b?
        logic                     use_zimm;      // use zimm as operand a
        logic                     use_pc;        // set if we need to use the PC as operand a, PC from exception
        exception_t               ex;            // exception has occurred
        branchpredict_sbe_t       bp;            // branch predict scoreboard data structure
        logic                     is_compressed; // signals a compressed instructions, we need this information at the commit stage if
                                                 // we want jump accordingly e.g.: +4, +2
    } scoreboard_entry_t;
    
    typedef struct packed {
        logic                           valid;
        apd_pkg::scoreboard_entry_t     sbe;
        logic                           is_ctrl_flow;
    } id_per_issue_t;
    typedef struct packed {
        id_per_issue_t [ISSUE_NUM-1:0]  issue_inst;
    } inst_id2is_t;
    // -----------------
    // TODO in decoder
    // -----------------

    
    typedef struct packed {
      riscv_pkg::xlen_t       mie;
      riscv_pkg::xlen_t       mip;
      riscv_pkg::xlen_t       mideleg;
      logic        sie;
      logic        global_enable;
    } irq_ctrl_t;




    

    
    
endpackage // apd_pkg