// bp_chooser - 2 bit saturation counter, choose between btb and ras
module bp_chooser 
import riscv_pkg::*;
import apd_pkg::*;
#(
    parameter int unsigned NR_ENTRIES = 1024
)(
    input  logic                        clk_i,
    input  logic                        rst_ni,
    input  logic                        bp_flush_i,
    input  logic [apd_pkg::ISSUE_NUM-1:0][riscv_pkg::VLEN-1:0]      vpc_i,
    input  bpc_update_t     bpc_update_i,

    input logic is_ret,
    input logic is_call,

    output bpc_prediction_t [apd_pkg::ISSUE_NUM-1:0] bpc_prediction_o
);
    // the last bit is always zero, we don't need it for indexing
    localparam OFFSET = 1;
    // re-shape the branch history table
    localparam NR_ROWS = NR_ENTRIES;
    // number of bits needed to index the row
    localparam ROW_ADDR_BITS = 0;
    // number of bits we should use for prediction
    localparam PREDICTION_BITS = $clog2(NR_ROWS) + OFFSET + ROW_ADDR_BITS;

    typedef struct packed {
        logic       valid;
        logic [VLEN-PREDICTION_BITS-1:0]  tag;
        logic [2-1:0][1:0] saturation_counter;
    } bpc_entry_t;

    bpc_entry_t [NR_ROWS-1:0] bpc_d, bpc_q;
    logic [$clog2(NR_ROWS)-1:0] ghr_d, ghr_q; // global history reg

    logic [apd_pkg::ISSUE_NUM-1:0][$clog2(NR_ROWS)-1:0]  index;
    logic [$clog2(NR_ROWS)-1:0]  update_pc;
    // logic [ROW_ADDR_BITS-1:0]    update_row_index;
    logic [1:0]                  saturation_counter;

    always_comb begin : read_index
        for(int i = 0; i < ISSUE_NUM; i++) begin
            index[i] = vpc_i[i][PREDICTION_BITS - 1 : ROW_ADDR_BITS + OFFSET]
                    //  ^ vpc_i[i][PREDICTION_BITS + $clog2(NR_ROWS) - 1 : PREDICTION_BITS];
                     ^ ghr_q;
        end
    end

    assign update_pc = bpc_update_i.pc[PREDICTION_BITS - 1 : ROW_ADDR_BITS + OFFSET]
                    //  ^ bpc_update_i.pc[PREDICTION_BITS + $clog2(NR_ROWS) - 1 : PREDICTION_BITS];
                    ^ ghr_q;
    // assign update_row_index = bpc_update_i.pc[ROW_ADDR_BITS + OFFSET - 1:OFFSET];

    // global history reg
    assign ghr_d = {ghr_q[$clog2(NR_ROWS)-1-1:0], is_ret};
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            ghr_q <= '0;
        end else begin
            if (bp_flush_i) begin
                ghr_q <= '0;
            end else if (is_call | is_ret) begin
                ghr_q <= ghr_d;
            end
        end
    end

    // prediction assignment
    for (genvar i = 0; i < apd_pkg::ISSUE_NUM; i++) begin : gen_bpc_output
        assign bpc_prediction_o[i].valid = bpc_q[index[i]].valid 
                                         && (bpc_q[index[i]].tag == vpc_i[i][VLEN-1 : PREDICTION_BITS]);
        assign bpc_prediction_o[i].use_ras[0] = bpc_q[index[i]].saturation_counter[0][1] == 1'b1;
        assign bpc_prediction_o[i].use_ras[1] = bpc_q[index[i]].saturation_counter[1][1] == 1'b1;
    end

    logic          update_ras_valid; 
    logic [2-1:0]  update_ras_idx;
    assign update_ras_valid = |bpc_update_i.use_ras;
    assign update_ras_idx   = ~bpc_update_i.use_ras[0];
    // assign update_ras_valid = bpc_update_i.use_ras[0];
    // assign update_ras_idx   = '0;
    always_comb begin : update_bht
        bpc_d = bpc_q;
        saturation_counter = bpc_q[update_pc].saturation_counter[update_ras_idx];

        if (bpc_update_i.valid && update_ras_valid) begin
            bpc_d[update_pc].valid = 1'b1;
            bpc_d[update_pc].tag   = bpc_update_i.pc[VLEN-1 : PREDICTION_BITS];
            if (saturation_counter == 2'b11) begin
                // we can safely decrease it
                if (bpc_update_i.mis_predict)
                    bpc_d[update_pc].saturation_counter[update_ras_idx] = saturation_counter - 1;
            // then check if it saturated in the negative regime e.g.: branch not taken
            end else if (saturation_counter == 2'b00) begin
                // we can safely increase it
                if (!bpc_update_i.mis_predict)
                    bpc_d[update_pc].saturation_counter[update_ras_idx] = saturation_counter + 1;
            end else begin // otherwise we are not in any boundaries and can decrease or increase it
                if (!bpc_update_i.mis_predict)
                    bpc_d[update_pc].saturation_counter[update_ras_idx] = saturation_counter + 1;
                else
                    bpc_d[update_pc].saturation_counter[update_ras_idx] = saturation_counter - 1;
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            for (int unsigned i = 0; i < NR_ROWS; i++) begin
                bpc_q[i] <= '{
                    valid               : 1'b0,
                    tag                 : '0,
                    saturation_counter  : 4'b1010
                };
            end
        end else begin
            // evict all entries
            if (bp_flush_i) begin
                for (int i = 0; i < NR_ROWS; i++) begin
                    bpc_q[i].valid <=  1'b0;
                    bpc_q[i].saturation_counter <= 4'b1010;
                end
            end else if (bpc_update_i.valid) begin
                bpc_q <= bpc_d;
            end
        end
    end
endmodule
