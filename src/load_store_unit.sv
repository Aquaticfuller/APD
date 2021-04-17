module load_store_unit 
import riscv_pkg::*;
import apd_pkg::*; 
#(
    parameter DATAWIDTH     = riscv_pkg::XLEN,
    parameter LINEWIDTH     = apd_pkg::ApdDefaultConfig.DCacheWidth,
    parameter VADDRWIDTH    = riscv_pkg::VLEN,
    parameter PADDRWIDTH    = riscv_pkg::PLEN
)
(
        input  logic                   clk_i,
        input  logic                   rst_ni,
        
        // to / from ex
        input  logic                   rw_en_i,   // 0 read, 1 write
        input  logic                   rw_valid_i,    // mem write enable
        input  ls_length_t             req_length_i,   // L8, L16, L32, L64
        input  logic                   load_signed_i,   //0: unsigned ext,1: sext
        input  logic [VADDRWIDTH-1:0]  dm_addr_i,   // data mem w/r address
        input  logic [DATAWIDTH-1:0]   data_i,    // data to mem
        
        output logic [DATAWIDTH-1:0]   result_o,  //data to regfile 
        output logic                   load_finish_o,
        output logic                   lsu_ready_o,
        

        // to / from mem
        output dcache_req_lsu2dc_t     lsu2dc_o,
        input  dcache_req_dc2lsu_t     dc2lsu_i // its vaddr not used yet
);
    localparam int BYTEPERDATA = DATAWIDTH/8;
    localparam int LOG2REGOFFSET  = $clog2(BYTEPERDATA);
    localparam int LOG2DCLOFFSET  = $clog2(LINEWIDTH/8);
    
    
    // to control simplified
    assign load_finish_o  = dc2lsu_i.valid;
    assign lsu_ready_o    = dc2lsu_i.ready; 
    /////////////
    
    
    // ----------
    // lsu2dc_o
    // ----------
    logic [DATAWIDTH-1:0]   store_data;
    logic [DATAWIDTH/8-1:0] byte_enable;
    
    assign lsu2dc_o.rw_req = rw_en_i & rst_ni;
    assign lsu2dc_o.valid  = rw_valid_i & rst_ni;
    assign lsu2dc_o.vaddr  = { dm_addr_i[VADDRWIDTH-1:LOG2REGOFFSET], {LOG2REGOFFSET{1'b0}} } & {$bits(lsu2dc_o.vaddr){rst_ni}} & 39'hffffffff; // TODO, 0xffffffff to mask high 32 bit ffffffff...
    assign lsu2dc_o.data   = store_data & {$bits(lsu2dc_o.data){rst_ni}};
    assign lsu2dc_o.byte_mask = byte_enable & {$bits(lsu2dc_o.byte_mask){rst_ni}};

//    assign lsu2dc_o.rw_req = '0;
//    assign lsu2dc_o.valid  = '0;
//    assign lsu2dc_o.vaddr  = '0;
//    assign lsu2dc_o.data   = '0;
//    assign lsu2dc_o.byte_mask = '0;
    
    //store
    always_comb begin: store_result
        unique case(req_length_i)
            L8: store_data = {BYTEPERDATA{data_i[7:0]}};// lb, L8
            L16: begin 
                if(&dm_addr_i[LOG2REGOFFSET-1:0]) begin // TODO misaligned exception, 111
                end
                unique case(dm_addr_i[0:0]) // lh, L16                  
                    1'b0: store_data =  {       (BYTEPERDATA/2){data_i[15:0]}            }; // even aligned
                    1'b1: store_data =  { 8'b0, {(BYTEPERDATA/2-1){data_i[15:0]}}, 8'b0  }; // odd  aligned
                endcase
            end
            L32: begin
                unique case(dm_addr_i[1:0]) // lh, L16                  
                    2'b00: store_data =  {       (BYTEPERDATA/4){data_i[31:0]}            }; // even aligned
                    2'b01: store_data =  {{(DATAWIDTH-32-8){1'b0}}, {data_i[31:0]}, 8'b0  }; 
                    2'b10: store_data =  {{(DATAWIDTH-32-16){1'b0}}, {data_i[31:0]}, 16'b0}; 
                    2'b11: store_data =  {{(DATAWIDTH-32-24){1'b0}}, {data_i[31:0]}, 24'b0}; 
                endcase 
                // TODO misaligned, exception 101, 110, 111
            end
            default: begin // L64
                store_data =   data_i;//TODO misaligned, exception, 001, 010, 011, 100, 101, 110, 111
            end
        endcase
    end


    //load
    always_comb begin: load_result
        unique case(req_length_i)
//            L8: begin
//                result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[dm_addr_i[2:0]<<3 + 7]} }, dc2lsu_i.data[dm_addr_i[2:0]<<3 +: 8]  };
//            end
//            L16: begin 
//                result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[dm_addr_i[2:0]<<3 + 15]} }, dc2lsu_i.data[dm_addr_i[2:0]<<3 +: 16]  };
//            end //TODO load half exception

            L8: unique case(dm_addr_i[LOG2DCLOFFSET-1:0]) // lb, L8
                    3'b000: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[7]} }, dc2lsu_i.data[7:0]  };
                    3'b001: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[15]}}, dc2lsu_i.data[15:8] };
                    3'b010: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[23]}}, dc2lsu_i.data[23:16]};
                    3'b011: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[31]}}, dc2lsu_i.data[31:24]};
                    3'b100: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[7+32]} }, dc2lsu_i.data[7+32:0+32]  };
                    3'b101: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[15+32]}}, dc2lsu_i.data[15+32:8+32] };
                    3'b110: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[23+32]}}, dc2lsu_i.data[23+32:16+32]};
                    default: result_o = { {(DATAWIDTH-8){load_signed_i&dc2lsu_i.data[31+32]}}, dc2lsu_i.data[31+32:24+32]};
                endcase
            L16: unique case(dm_addr_i[LOG2DCLOFFSET-1:0]) //lh, L16
                    3'b000: result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[2*8-1]}}, dc2lsu_i.data[2*8-1-:16] };
                    3'b001: result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[3*8-1]}}, dc2lsu_i.data[3*8-1-:16] };
                    3'b010: result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[4*8-1]}}, dc2lsu_i.data[4*8-1-:16]};
                    3'b011: result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[5*8-1]}}, dc2lsu_i.data[5*8-1-:16]};
                    3'b100: result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[6*8-1]}}, dc2lsu_i.data[6*8-1-:16] };
                    3'b101: result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[7*8-1]}}, dc2lsu_i.data[7*8-1-:16] };
                    3'b110: result_o = { {(DATAWIDTH-16){load_signed_i&dc2lsu_i.data[8*8-1]}}, dc2lsu_i.data[8*8-1-:16]};
                    default:; //TODO load half exception
                endcase
            L32: unique case(dm_addr_i[LOG2DCLOFFSET-1:0]) //lw, L32
                    3'b000: result_o = { {(DATAWIDTH-32){load_signed_i&dc2lsu_i.data[4*8-1]}}, dc2lsu_i.data[4*8-1-:32] };
                    3'b001: result_o = { {(DATAWIDTH-32){load_signed_i&dc2lsu_i.data[5*8-1]}}, dc2lsu_i.data[5*8-1-:32] };
                    3'b010: result_o = { {(DATAWIDTH-32){load_signed_i&dc2lsu_i.data[6*8-1]}}, dc2lsu_i.data[6*8-1-:32] };
                    3'b011: result_o = { {(DATAWIDTH-32){load_signed_i&dc2lsu_i.data[7*8-1]}}, dc2lsu_i.data[7*8-1-:32] };
                    3'b100: result_o = { {(DATAWIDTH-32){load_signed_i&dc2lsu_i.data[8*8-1]}}, dc2lsu_i.data[8*8-1-:32] };
                    default:; //TODO load word exception
                endcase
            default: unique case(dm_addr_i[LOG2DCLOFFSET-1:0]) //ld, L64
                    3'b000: result_o = { {(DATAWIDTH-64){load_signed_i&dc2lsu_i.data[8*8-1]}}, dc2lsu_i.data[8*8-1-:64] };
                    default:; //TODO load word exception
                endcase
        endcase
    end
    
    
    //store mask
    always_comb begin: store_byte_enable 
        byte_enable = '0;
        unique case(req_length_i)// L8,L16,L32,L64
            L8: unique case(dm_addr_i[LOG2REGOFFSET-1:0]) //sb, L8
                    3'b000: byte_enable = 8'b00000001;
                    3'b001: byte_enable = 8'b00000010;
                    3'b010: byte_enable = 8'b00000100;
                    3'b011: byte_enable = 8'b00001000;
                    3'b100: byte_enable = 8'b00010000;
                    3'b101: byte_enable = 8'b00100000;
                    3'b110: byte_enable = 8'b01000000;
                    default: byte_enable = 8'b10000000;
                endcase
            L16:begin //sh, L16
                unique case(dm_addr_i[LOG2REGOFFSET-1:0]) 
                    3'b000: byte_enable = 8'b00000011;
                    3'b001: byte_enable = 8'b00000110;
                    3'b010: byte_enable = 8'b00001100;
                    3'b011: byte_enable = 8'b00011000;
                    3'b100: byte_enable = 8'b00110000;
                    3'b101: byte_enable = 8'b01100000;
                    3'b110: byte_enable = 8'b11000000;
                    default: ;//TODO load half exception
                endcase
            end
            L32:begin 
                unique case(dm_addr_i[LOG2REGOFFSET-1:0]) //sw, L32
                    3'b000: byte_enable = 8'b00001111;
                    3'b001: byte_enable = 8'b00011110;
                    3'b010: byte_enable = 8'b00111100;
                    3'b011: byte_enable = 8'b01111000;
                    3'b100: byte_enable = 8'b11110000;
                    default: ;//TODO load word exception
                endcase
            end
            default:begin // L64
                unique case(dm_addr_i[LOG2REGOFFSET-1:0]) //sd, L64
                    3'b000: byte_enable = 8'b11111111;
                    default: ; //TODO load double word exception
                endcase
            end
        endcase
    end

endmodule
