// branch history table - PAg:  Per address history reg, global history table, 2 bit saturation counter
module bht_2bit_pag #(
    parameter int unsigned PA_ENTRIES = 1024,
    parameter int unsigned GH_ENTRIES = 1024
)(
    input  logic                        clk_i,
    input  logic                        rst_ni,
    input  logic                        bht_flush_i,
    input  logic [apd_pkg::ISSUE_NUM-1:0][riscv_pkg::VLEN-1:0] vpc_i,
    input  apd_pkg::bht_update_t        bht_update_i,

    output apd_pkg::bht_prediction_t [apd_pkg::ISSUE_NUM-1:0]  bht_prediction_o
);
    // the last bit is always zero, we don't need it for indexing
    localparam OFFSET = 1;
    // re-shape the branch history table
    localparam PA_ROWS = PA_ENTRIES;
    localparam GH_ROWS = GH_ENTRIES;
    // number of bits needed to read_pa_idx the row
    localparam ROW_ADDR_BITS = 0;
    // number of bits we should use for prediction
    localparam PA_PREDICTION_BITS = $clog2(PA_ROWS) + OFFSET + ROW_ADDR_BITS;
    localparam GH_PREDICTION_BITS = $clog2(GH_ROWS) + OFFSET + ROW_ADDR_BITS;

    logic [PA_ROWS-1:0][$clog2(GH_ROWS)-1:0]  pahg_q;       // Per address history reg
    logic              [$clog2(GH_ROWS)-1:0]  pahg_d;       // Per address history reg
    logic [GH_ROWS-1:0][1:0]                  ght_q; // global history table
    logic              [1:0]                  ght_d;

    // ------------------------------
    // level 1: pre addr history reg
    // ------------------------------
    logic [apd_pkg::ISSUE_NUM-1:0][$clog2(PA_ROWS)-1:0]  read_pa_idx;
    logic                         [$clog2(PA_ROWS)-1:0]  update_pa_idx;

    genvar i;
    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            assign read_pa_idx[i] = vpc_i[i][PA_PREDICTION_BITS - 1 : ROW_ADDR_BITS + OFFSET]
                                  ^ vpc_i[i][PA_PREDICTION_BITS + $clog2(PA_ROWS) - 1 : PA_PREDICTION_BITS];
        end
    endgenerate
    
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
    logic [apd_pkg::ISSUE_NUM-1:0][$clog2(GH_ROWS)-1:0]  read_gh_idx;
    logic                         [$clog2(GH_ROWS)-1:0]  update_gh_idx;
    logic                         [1:0]                  saturation_counter;

    generate
        for(i = 0; i < apd_pkg::ISSUE_NUM; i++) begin
            assign read_gh_idx[i] = pahg_q[read_pa_idx[i]];
        end
    endgenerate

    assign update_gh_idx = pahg_q[update_pa_idx];


    // prediction output
    generate
        for (i = 0; i < apd_pkg::ISSUE_NUM; i++) begin : gen_bht_output
            assign bht_prediction_o[i] = apd_pkg::bht_prediction_t'{
                        valid   : 1,
                        taken   : ght_q[read_gh_idx[i]][1] == 1'b1
            };
            // assign bht_prediction_o[i] = apd_pkg::bht_prediction_t'{
            //             valid   : ght_q[read_gh_idx[i]].valid,
            //             taken   : ght_q[read_gh_idx[i]].saturation_counter[1] == 1'b1
            // };
        end
    endgenerate

    // update global history table
    always_comb begin : ght_update_comb
        ght_d               = ght_q[update_gh_idx];
        saturation_counter  = ght_q[update_gh_idx];

        if (bht_update_i.valid) begin
            if (saturation_counter == 2'b11) begin
                // we can safely decrease it
                if (!bht_update_i.taken)
                    ght_d = saturation_counter - 1;
            // then check if it saturated in the negative regime e.g.: branch not taken
            end else if (saturation_counter == 2'b00) begin
                // we can safely increase it
                if (bht_update_i.taken)
                    ght_d = saturation_counter + 1;
            end else begin // otherwise we are not in any boundaries and can decrease or increase it
                if (bht_update_i.taken)
                    ght_d = saturation_counter + 1;
                else
                    ght_d = saturation_counter - 1;
            end
        end
    end


    always_ff @(posedge clk_i or negedge rst_ni) begin : ght_update_ff
        if (!rst_ni) begin
            // ght_q   <= '0;
            // for (int unsigned i = 0; i < GH_ROWS; i++) begin
            //     for (int j = 0; j < apd_pkg::INSTR_PER_FETCH; j++) begin
            //         ght_q[i][j] = '{
            //             valid               : 1'b0,
            //             saturation_counter  : 2'b10
            //         };
            //     end
            // end
            ght_q   <= '{
                default : 2'b10
            };
        end else begin
            // evict all entries
            if (bht_flush_i) begin
                // ght_q   <= '0;
                // for (int i = 0; i < GH_ROWS; i++) begin
                //     for (int j = 0; j < apd_pkg::INSTR_PER_FETCH; j++) begin
                //         ght_q[i][j].valid <=  1'b0;
                //         ght_q[i][j].saturation_counter <= 2'b10;
                //     end
                // end
                ght_q   <= '{
                    default : 2'b10
                };
            end else if (bht_update_i.valid) begin
                // ght_q <= ghr_d;
                ght_q[update_gh_idx] <= ght_d;
            end
        end
    end

endmodule
