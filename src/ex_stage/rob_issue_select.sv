module rob_issue_select
import riscv_pkg::*;
import apd_pkg::*;
(
    input  logic [ROB_ENTRY_NUM-1:0]    issue_valid_reordered,
    input  logic [ROB_ENTRY_NUM-1:0][ROB_ENTRY_NUM_INDEX-1:0] oldest_ptr_plusn,

    output logic [ROB2EX_ISSUE_NUM-1:0] issue_valid_comb,
    output logic [ROB2EX_ISSUE_NUM-1:0][ROB_ENTRY_NUM_INDEX-1:0] issue_index
);

    // -------------------------------------------
    // auto generated mux by rob_issue_gen.c
    // -------------------------------------------
always_comb begin : issue_valid_reordered_select_comb
    unique case(issue_valid_reordered)
        8'b0: begin
            issue_valid_comb[0] = 0;
            issue_valid_comb[1] = 0;
        end
        8'b1: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 0;
        end
        8'b10: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 0;
        end
        8'b11: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 0;
        end
        8'b101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 0;
        end
        8'b1001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 0;
        end
        8'b10001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b100000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[5];
            issue_valid_comb[1] = 0;
        end
        8'b100001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b100010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b100011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b100100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b100101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b100110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b100111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b101000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b101001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b101010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b101011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b101100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b101101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b101110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b101111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b110000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b110001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b110010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b110011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b110100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b110101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b110110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b110111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b111000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b111001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b111010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b111011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b111100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b111101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b111110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b111111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1000000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[6];
            issue_valid_comb[1] = 0;
        end
        8'b1000001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b1000010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b1000011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1000100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b1000101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1000110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1000111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1001000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b1001001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1001010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1001011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1001100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1001101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1001110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1001111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1010000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b1010001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1010010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1010011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1010100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1010101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1010110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1010111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1011000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1011001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1011010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1011011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1011100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1011101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1011110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1011111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1100000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[5];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b1100001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b1100010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b1100011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1100100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b1100101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1100110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1100111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1101000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b1101001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1101010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1101011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1101100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1101101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1101110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1101111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1110000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b1110001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1110010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1110011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1110100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1110101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1110110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1110111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1111000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b1111001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1111010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1111011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b1111100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b1111101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1111110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b1111111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10000000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[7];
            issue_valid_comb[1] = 0;
        end
        8'b10000001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[7];
        end
        8'b10000010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[7];
        end
        8'b10000011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10000100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[7];
        end
        8'b10000101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10000110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10000111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10001000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[7];
        end
        8'b10001001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10001010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10001011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10001100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10001101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10001110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10001111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10010000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[7];
        end
        8'b10010001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10010010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10010011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10010100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10010101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10010110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10010111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10011000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10011001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10011010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10011011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10011100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10011101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10011110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10011111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10100000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[5];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[7];
        end
        8'b10100001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b10100010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b10100011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10100100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b10100101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10100110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10100111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10101000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b10101001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10101010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10101011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10101100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10101101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10101110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10101111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10110000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b10110001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10110010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10110011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10110100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10110101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10110110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10110111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10111000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b10111001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10111010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10111011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b10111100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b10111101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10111110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b10111111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11000000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[6];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[7];
        end
        8'b11000001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b11000010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b11000011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11000100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b11000101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11000110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11000111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11001000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b11001001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11001010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11001011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11001100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11001101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11001110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11001111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11010000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b11010001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11010010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11010011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11010100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11010101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11010110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11010111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11011000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11011001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11011010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11011011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11011100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11011101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11011110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11011111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11100000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[5];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[6];
        end
        8'b11100001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b11100010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b11100011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11100100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b11100101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11100110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11100111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11101000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b11101001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11101010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11101011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11101100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11101101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11101110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11101111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11110000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[4];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[5];
        end
        8'b11110001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11110010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11110011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11110100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11110101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11110110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11110111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11111000: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[3];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[4];
        end
        8'b11111001: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11111010: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11111011: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        8'b11111100: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[2];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[3];
        end
        8'b11111101: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11111110: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[1];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[2];
        end
        8'b11111111: begin
            issue_valid_comb[0] = 1;
            issue_index[0]      = oldest_ptr_plusn[0];
            issue_valid_comb[1] = 1;
            issue_index[1]      = oldest_ptr_plusn[1];
        end
        default: begin
            issue_valid_comb[0] = 0;
            issue_valid_comb[1] = 0;
        end
    endcase
end


endmodule