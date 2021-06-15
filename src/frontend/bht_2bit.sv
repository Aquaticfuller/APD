// branch history table - 2 bit saturation counter
module bht_2bit #(
    parameter int unsigned PA_ENTRIES = 1024,
    parameter int unsigned GH_ENTRIES = 1024
)(
    input  logic                        clk_i,
    input  logic                        rst_ni,
    input  logic                        bht_flush_i,
    input  logic [riscv_pkg::VLEN-1:0]      vpc_i,
    input  apd_pkg::bht_update_t     bht_update_i,
    // we potentially need INSTR_PER_FETCH predictions/cycle
    output apd_pkg::bht_prediction_t [apd_pkg::INSTR_PER_FETCH-1:0] bht_prediction_o
);
    // the last bit is always zero, we don't need it for indexing
    localparam OFFSET = 1;
    // re-shape the branch history table
    localparam PA_ROWS = PA_ENTRIES;
    localparam GH_ROWS = GH_ENTRIES / apd_pkg::INSTR_PER_FETCH;
    // number of bits needed to read_gh_idx the row
    localparam ROW_ADDR_BITS = $clog2(apd_pkg::INSTR_PER_FETCH);
    // number of bits we should use for prediction
    localparam PA_PREDICTION_BITS = $clog2(PA_ROWS) + OFFSET;
    localparam GH_PREDICTION_BITS = $clog2(GH_ROWS) + OFFSET + ROW_ADDR_BITS;

    apd_pkg::bht_entry_2bit_t [GH_ROWS-1:0][apd_pkg::INSTR_PER_FETCH-1:0] bht_d, bht_q;
    // logic [$clog2(GH_ROWS)-1:0] ghr_d, ghr_q; // global history table
    logic [PA_ROWS-1:0][$clog2(GH_ROWS)-1:0]  pahg_q;       // Per address history reg
    logic              [$clog2(GH_ROWS)-1:0]  pahg_d;       // Per address history reg


    // ------------------------------
    // level 1: pre addr history reg
    // ------------------------------
    logic [$clog2(PA_ROWS)-1:0]  read_pa_idx;
    logic [$clog2(PA_ROWS)-1:0]  update_pa_idx;


    assign read_pa_idx      = vpc_i[PA_PREDICTION_BITS - 1 : ROW_ADDR_BITS + OFFSET]
                            ^ vpc_i[PA_PREDICTION_BITS + $clog2(PA_ROWS) - 1 : PA_PREDICTION_BITS];

    
    assign update_pa_idx = bht_update_i.pc[PA_PREDICTION_BITS - 1 : ROW_ADDR_BITS + OFFSET]
                         ^ bht_update_i.pc[PA_PREDICTION_BITS + $clog2(PA_ROWS) - 1 : PA_PREDICTION_BITS];

    // update pre addr history reg
    assign pahg_d = {pahg_q[update_pa_idx][$clog2(GH_ROWS)-1-1:0], bht_update_i.taken};

    always_ff @( posedge clk_i or negedge rst_ni ) begin : pahg_update_ff
        if(!rst_ni) begin
            pahg_q <= '0;
        end else if(bht_flush_i) begin
            pahg_q <= '0;
        end else begin
            if(bht_update_i.valid) begin
                pahg_q[update_pa_idx] <= pahg_d;
            end
        end
    end

    // ------------------------------
    // level 2: global history table
    // ------------------------------
    logic [$clog2(GH_ROWS)-1:0]  read_gh_idx;
    logic [$clog2(GH_ROWS)-1:0]  update_gh_idx;
    logic [ROW_ADDR_BITS-1:0]    update_gh_offset;
    logic [1:0]                  saturation_counter;

    assign read_gh_idx      = vpc_i[GH_PREDICTION_BITS - 1 : ROW_ADDR_BITS + OFFSET]
                            ^ pahg_q[read_pa_idx]
                            ^ vpc_i[GH_PREDICTION_BITS + $clog2(GH_ROWS) - 1 : GH_PREDICTION_BITS];
    assign update_gh_idx    = bht_update_i.pc[GH_PREDICTION_BITS - 1 : ROW_ADDR_BITS + OFFSET]
                            ^ pahg_q[update_pa_idx]
                            ^ bht_update_i.pc[GH_PREDICTION_BITS + $clog2(GH_ROWS) - 1 : GH_PREDICTION_BITS];
    assign update_gh_offset = bht_update_i.pc[ROW_ADDR_BITS + OFFSET - 1:OFFSET];

    // prediction output
    for (genvar i = 0; i < apd_pkg::INSTR_PER_FETCH; i++) begin : gen_bht_output
        assign bht_prediction_o[i].valid = bht_q[read_gh_idx][i].valid;
        assign bht_prediction_o[i].taken = bht_q[read_gh_idx][i].saturation_counter[1] == 1'b1;
    end

    // update global history table
    always_comb begin : update_bht
        bht_d = bht_q;
        saturation_counter = bht_q[update_gh_idx][update_gh_offset].saturation_counter;

        if (bht_update_i.valid) begin
            bht_d[update_gh_idx][update_gh_offset].valid = 1'b1;

            if (saturation_counter == 2'b11) begin
                // we can safely decrease it
                if (!bht_update_i.taken)
                    bht_d[update_gh_idx][update_gh_offset].saturation_counter = saturation_counter - 1;
            // then check if it saturated in the negative regime e.g.: branch not taken
            end else if (saturation_counter == 2'b00) begin
                // we can safely increase it
                if (bht_update_i.taken)
                    bht_d[update_gh_idx][update_gh_offset].saturation_counter = saturation_counter + 1;
            end else begin // otherwise we are not in any boundaries and can decrease or increase it
                if (bht_update_i.taken)
                    bht_d[update_gh_idx][update_gh_offset].saturation_counter = saturation_counter + 1;
                else
                    bht_d[update_gh_idx][update_gh_offset].saturation_counter = saturation_counter - 1;
            end
        end
    end

    // always_comb begin : update_ghr
    //     ghr_d = ghr_q;
    //     if (bht_update_i.valid) begin
    //         ghr_d = {ghr_q[$clog2(GH_ROWS)-1-1:0], bht_update_i.taken};
    //     end
    // end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            // ghr_q   <= '0;
            for (int unsigned i = 0; i < GH_ROWS; i++) begin
                for (int j = 0; j < apd_pkg::INSTR_PER_FETCH; j++) begin
                    bht_q[i][j] <= '{
                        valid               : 1'b0,
                        saturation_counter  : 2'b10
                    };
                end
            end
        end else begin
            // evict all entries
            if (bht_flush_i) begin
                // ghr_q   <= '0;
                for (int i = 0; i < GH_ROWS; i++) begin
                    for (int j = 0; j < apd_pkg::INSTR_PER_FETCH; j++) begin
                        bht_q[i][j].valid <=  1'b0;
                        bht_q[i][j].saturation_counter <= 2'b10;
                    end
                end
            end else if (bht_update_i.valid) begin
                // ghr_q <= ghr_d;
                bht_q <= bht_d;
            end
        end
    end

endmodule
