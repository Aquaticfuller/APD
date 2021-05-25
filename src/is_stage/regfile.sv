
module regfile 
import apd_pkg::*;
#(
  parameter int unsigned DATA_WIDTH     = 32,
  parameter int unsigned NR_READ_PORTS  = 2,
  parameter int unsigned NR_WRITE_PORTS = 2,
  parameter bit          ZERO_REG_ZERO  = 0
)(
  // clock and reset
  input  logic                                      clk_i,
  input  logic                                      rst_ni,
  // read port
  input  logic [NR_READ_PORTS-1:0][4:0]             raddr_i,
  output renameing_table_entry_t [NR_READ_PORTS-1:0]rdata_o,
  // write port
  input  logic [NR_WRITE_PORTS-1:0][4:0]            waddr_i,
  input  logic [NR_WRITE_PORTS-1:0][DATA_WIDTH-1:0] wdata_i,
  input  logic [NR_WRITE_PORTS-1:0][ROB_ENTRY_NUM_INDEX-1:0] wtag_i,
  input  logic [NR_WRITE_PORTS-1:0]                 we_i,
  // renaming port
  input  logic                                      flush_i,
  input  logic [NR_WRITE_PORTS-1:0][4:0]            rename_addr_i,
  input  logic [NR_WRITE_PORTS-1:0][ROB_ENTRY_NUM_INDEX-1:0] rename_tag_i,
  input  logic [NR_WRITE_PORTS-1:0]                 rename_en_i,
  output logic                                      rename_ready_o

);

  localparam    ADDR_WIDTH = 5;
  localparam    NUM_WORDS  = 2**ADDR_WIDTH;

  // logic [NUM_WORDS-1:0][DATA_WIDTH-1:0]     mem;
  renameing_table_entry_t [NUM_WORDS-1:0] mem;
  logic [NR_WRITE_PORTS-1:0][NUM_WORDS-1:0] we_dec;
  logic [NR_WRITE_PORTS-1:0][NUM_WORDS-1:0] rename_dec;


    always_comb begin : we_decoder
        for (int unsigned j = 0; j < NR_WRITE_PORTS; j++) begin
            for (int unsigned i = 0; i < NUM_WORDS; i++) begin
                if (waddr_i[j] == i)
                    we_dec[j][i] = we_i[j];
                else
                    we_dec[j][i] = 1'b0;
            end
        end
    end

    always_comb begin : rename_decoder
        for (int unsigned j = 0; j < NR_WRITE_PORTS; j++) begin
            for (int unsigned i = 0; i < NUM_WORDS; i++) begin
                if (rename_addr_i[j] == i)
                    rename_dec[j][i] = rename_en_i[j] && rename_ready_o;
                else
                    rename_dec[j][i] = 1'b0;
            end
        end
    end

    // loop from 1 to NUM_WORDS-1 as R0 is nil
    always_ff @(posedge clk_i, negedge rst_ni) begin : register_write_behavioral
        if (~rst_ni) begin
`ifndef LAB_TEST2
            // mem <= '0;
            mem <= '{default: 
                        renameing_table_entry_t'{
                            present : 1'b1,
                            tag     : '0,
                            value   : '0
                          }
            };
`else
            mem <= '{
                      5'd2: 
                        renameing_table_entry_t'{
                            present : 1'b1,
                            tag     : '0,
                            value   : 64'h7f7e9b50
                          } 
                      default: 
                        renameing_table_entry_t'{
                            present : 1'b1,
                            tag     : '0,
                            value   : '0
                          }
                    };
`endif
        end else begin
            for (int unsigned j = 0; j < NR_WRITE_PORTS; j++) begin
                for (int unsigned i = 1; i < NUM_WORDS; i++) begin
                    if (we_dec[j][i] && rename_dec[j][i]) begin 
                        mem[i].present <= 1'b0;
                        // if the reg is write & renamed at the same time, the tag is useful
                        mem[i].tag     <= rename_tag_i[j]; 
                        mem[i].value   <= wdata_i[j];
                    end else if (we_dec[j][i]) begin 
                        // only let the architectural registers present bit = 1 when tag match
                        mem[i].present <= mem[i].tag == wtag_i[j];
                        mem[i].value   <= wdata_i[j];
                        // wb doesn't change tag
                    end else if(rename_dec[j][i]) begin
                        mem[i].present <= 1'b0;
                        mem[i].tag     <= rename_tag_i[j];
                        // renaming doesn't change value
                    end

                    if(flush_i) begin
                        mem[i].present <= 1'b1;
                    end

                end
                if (ZERO_REG_ZERO) begin
                  // mem[0] <= '0;
                  mem[0].present <= 1'b1;
                  mem[0].value   <= '0;
                end
            end
        end
    end

  for (genvar i = 0; i < NR_READ_PORTS; i++) begin
    assign rdata_o[i] = mem[raddr_i[i]];
  end

  assign rename_ready_o = !flush_i;
endmodule
