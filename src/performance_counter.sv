module performance_counter 
import apd_pkg::*; 
import riscv_pkg::*; 
#() 
(
  input  logic                         clk_i,
  input  logic                         flush_i,
  input  logic                         rst_ni,

// performance counter
  input  cache_perf_counter_t l1i2perf_i,
  input  cache_perf_counter_t l1d2perf_i,
  input  cache_perf_counter_t l22perf_i,

  input  logic [BACK_END_ISSUE_NUM-1:0] bp_hit_i,
  input  logic [BACK_END_ISSUE_NUM-1:0] bp_miss_i,
  input  rob2perf_commit_t              rob2perf_commit_i

);

    logic [XLEN-1:0]  l1i_read_req_d, l1i_read_req_q,
                      l1i_write_req_d, l1i_write_req_q,
                      l1d_read_req_d, l1d_read_req_q,
                      l1d_write_req_d, l1d_write_req_q,
                      l2_read_req_d, l2_read_req_q,
                      l2_write_req_d, l2_write_req_q;

    logic [XLEN-1:0]  l1i_read_miss_d, l1i_read_miss_q,
                      l1i_write_miss_d, l1i_write_miss_q,
                      l1d_read_miss_d, l1d_read_miss_q,
                      l1d_write_miss_d, l1d_write_miss_q,
                      l2_read_miss_d, l2_read_miss_q,
                      l2_write_miss_d, l2_write_miss_q;
    
    logic [XLEN-1:0]  l1i_hit_cycles_d, l1i_hit_cycles_q,
                      l1i_miss_cycles_d, l1i_miss_cycles_q,
                      l1d_hit_cycles_d, l1d_hit_cycles_q,
                      l1d_miss_cycles_d, l1d_miss_cycles_q,
                      l2_hit_cycles_d, l2_hit_cycles_q,
                      l2_miss_cycles_d, l2_miss_cycles_q,
                      l1i_this_cycles_q,
                      l1d_this_cycles_q,
                      l2_this_cycles_q;

    cache_perf_counter_t  l1i2perf_q, l1d2perf_q, l22perf_q;

    logic [XLEN-1:0] bp_hit_q, bp_miss_q;
    logic [XLEN-1:0] bp_call_q, bp_ret_q, bp_call_miss_q, bp_ret_miss_q;
    logic [XLEN-1:0] bp_ras_hit_q, bp_ras_miss_q;
    logic [XLEN-1:0] bp_btb_miss_q;
    logic [XLEN-1:0] bp_bht_miss_q;
    logic [XLEN-1:0] bp_btb_bht_miss_q;

    logic l1i_req_en, l1d_req_en, l2_req_en;
    assign l1i_req_en = l1i2perf_i.read_req || l1i2perf_i.write_req;
    assign l1d_req_en = l1d2perf_i.read_req || l1d2perf_i.write_req;
    assign l2_req_en  = l22perf_i.read_req  || l22perf_i.write_req;

    always_comb begin: nextcounter_d_1
        l1i_read_req_d    = l1i_read_req_q;
        l1i_write_req_d   = l1i_write_req_q;
        l1d_read_req_d    = l1d_read_req_q;
        l1d_write_req_d   = l1d_write_req_q;
        l2_read_req_d     = l2_read_req_q;
        l2_write_req_d    = l2_write_req_q;

        l1i_read_miss_d   = l1i_read_miss_q;
        l1i_write_miss_d  = l1i_write_miss_q;
        l1d_read_miss_d   = l1d_read_miss_q;
        l1d_write_miss_d  = l1d_write_miss_q;
        l2_read_miss_d    = l2_read_miss_q;
        l2_write_miss_d   = l2_write_miss_q;

        l1i_hit_cycles_d  = l1i_hit_cycles_q;
        l1i_miss_cycles_d =  l1i_miss_cycles_q;
        l1d_hit_cycles_d  = l1d_hit_cycles_q;
        l1d_miss_cycles_d =  l1d_miss_cycles_q;
        l2_hit_cycles_d   = l2_hit_cycles_q;
        l2_miss_cycles_d  = l2_miss_cycles_q;

        // l1i update
        cache_rw_req_counter_update(
          l1i2perf_i, l1i2perf_q,
          l1i_read_req_q, l1i_write_req_q,
          l1i_read_miss_q, l1i_write_miss_q,
          l1i_hit_cycles_q, l1i_miss_cycles_q, l1i_this_cycles_q,

          l1i_read_req_d, l1i_write_req_d,
          l1i_read_miss_d, l1i_write_miss_d,
          l1i_hit_cycles_d, l1i_miss_cycles_d
        );

        // l1d update
        cache_rw_req_counter_update(
          l1d2perf_i, l1d2perf_q,
          l1d_read_req_q, l1d_write_req_q,
          l1d_read_miss_q, l1d_write_miss_q,
          l1d_hit_cycles_q, l1d_miss_cycles_q, l1d_this_cycles_q,

          l1d_read_req_d, l1d_write_req_d,
          l1d_read_miss_d, l1d_write_miss_d,
          l1d_hit_cycles_d, l1d_miss_cycles_d
        );

        // l2 update
        cache_rw_req_counter_update(
          l22perf_i, l22perf_q,
          l2_read_req_q, l2_write_req_q,
          l2_read_miss_q, l2_write_miss_q,
          l2_hit_cycles_q, l2_miss_cycles_q, l2_this_cycles_q,

          l2_read_req_d, l2_write_req_d,
          l2_read_miss_d, l2_write_miss_d,
          l2_hit_cycles_d, l2_miss_cycles_d
        );

    end


    always_ff @( posedge clk_i or negedge rst_ni ) begin : nextcounter_q
        if(!rst_ni) begin
          l1i_read_req_q   <= '0;
          l1i_write_req_q  <= '0;
          l1d_read_req_q   <= '0;
          l1d_write_req_q  <= '0;
          l2_read_req_q    <= '0;
          l2_write_req_q   <= '0;

          l1i_read_miss_q  <= '0;
          l1i_write_miss_q <= '0;
          l1d_read_miss_q  <= '0;
          l1d_write_miss_q <= '0;
          l2_read_miss_q   <= '0;
          l2_write_miss_q  <= '0;

          l1i_hit_cycles_q  <= '0;
          l1i_miss_cycles_q <= '0;
          l1d_hit_cycles_q  <= '0; 
          l1d_miss_cycles_q <= '0;
          l2_hit_cycles_q   <= '0; 
          l2_miss_cycles_q  <= '0;

          bp_hit_q          <= '0;
          bp_miss_q         <= '0;
          bp_call_q         <= '0;
          bp_ret_q          <= '0;
          bp_call_miss_q    <= '0;
          bp_ret_miss_q     <= '0;

          bp_ras_hit_q      <= '0; 
          bp_ras_miss_q     <= '0;
          bp_btb_miss_q     <= '0;
          bp_bht_miss_q     <= '0;
          bp_btb_bht_miss_q <= '0;

        end else begin
          l1i_read_req_q      <= l1i_read_req_d;
          l1i_write_req_q     <= l1i_write_req_d;
          l1d_read_req_q      <= l1d_read_req_d;
          l1d_write_req_q     <= l1d_write_req_d;
          l2_read_req_q       <= l2_read_req_d;
          l2_write_req_q      <= l2_write_req_d;

          l1i_read_miss_q     <= l1i_read_miss_d;
          l1i_write_miss_q    <= l1i_write_miss_d;
          l1d_read_miss_q     <= l1d_read_miss_d;
          l1d_write_miss_q    <= l1d_write_miss_d;
          l2_read_miss_q      <= l2_read_miss_d;
          l2_write_miss_q     <= l2_write_miss_d;

          l1i_hit_cycles_q  <= l1i_hit_cycles_d;
          l1i_miss_cycles_q <= l1i_miss_cycles_d;
          l1d_hit_cycles_q  <= l1d_hit_cycles_d; 
          l1d_miss_cycles_q <= l1d_miss_cycles_d;
          l2_hit_cycles_q   <= l2_hit_cycles_d; 
          l2_miss_cycles_q  <= l2_miss_cycles_d;

          if(|bp_hit_i) begin
            bp_hit_q  <= bp_hit_q  + 1;
          end
          
          if(|bp_miss_i) begin
            bp_miss_q <= bp_miss_q + 1;
          end


          if(rob2perf_commit_i.is_call && rob2perf_commit_i.valid) begin
              bp_call_q <= bp_call_q + 1;
              // $display("call, mcycle 0x%x, instr pc: 0x%x, target pc: 0x%x, call, %s", top_u.dut.csr_regfile_u.cycle_q, rob2perf_commit_i.pc, rob2perf_commit_i.target_address, bp_miss_i ? "miss" : "hit");
              if(|bp_miss_i) begin
                  bp_call_miss_q <= bp_call_miss_q + 1;
              end
          end

          if(rob2perf_commit_i.is_ret  && rob2perf_commit_i.valid) begin
              bp_ret_q  <= bp_ret_q  + 1;
              // $display("ret, mcycle 0x%x, instr pc: 0x%x, target pc: 0x%x, ret, %s", top_u.dut.csr_regfile_u.cycle_q, rob2perf_commit_i.pc, rob2perf_commit_i.target_address, bp_miss_i ? "miss" : "hit");
              if(|bp_miss_i) begin
                  bp_ret_miss_q <= bp_ret_miss_q + 1;
              end
          end

          if((|rob2perf_commit_i.use_ras) && rob2perf_commit_i.valid) begin
              if(rob2perf_commit_i.ras_miss) begin
                  bp_ras_miss_q <= bp_ras_miss_q + 1;
              end else begin
                  bp_ras_hit_q  <= bp_ras_hit_q + 1;
              end
          end

          if(rob2perf_commit_i.btb_miss && rob2perf_commit_i.valid) begin
              bp_btb_miss_q <= bp_btb_miss_q + 1;
          end

          if(rob2perf_commit_i.bht_miss && rob2perf_commit_i.valid) begin
              bp_bht_miss_q <= bp_bht_miss_q + 1;
          end

          if(rob2perf_commit_i.btb_miss && rob2perf_commit_i.bht_miss && rob2perf_commit_i.valid) begin
              bp_btb_bht_miss_q <= bp_btb_bht_miss_q + 1;
          end

        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
      if(!rst_ni) begin
        l1i_this_cycles_q <= 1;
        l1d_this_cycles_q <= 1;
        l2_this_cycles_q  <= 1;
      end else begin
          if(l1i2perf_i.inst_finish && l1i_req_en) begin
              l1i_this_cycles_q <= 1;
          end else if(!l22perf_i.in_fence_en && (l1i2perf_i.read_req || l1i2perf_i.write_req)) begin
              l1i_this_cycles_q <= l1i_this_cycles_q + 1;
          end
          
          if(l1d2perf_i.inst_finish && l1d_req_en) begin
              l1d_this_cycles_q <= 1;
          end else if(!l22perf_i.in_fence_en && (l1d2perf_i.read_req || l1d2perf_i.write_req)) begin
              l1d_this_cycles_q <= l1d_this_cycles_q + 1;
          end

          if(l22perf_i.inst_finish && l2_req_en) begin
              l2_this_cycles_q <= 1;
          end else if(!l22perf_i.in_fence_en && (l22perf_i.read_req || l22perf_i.write_req)) begin
              l2_this_cycles_q <= l2_this_cycles_q + 1;
          end
      end 
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
      if(!rst_ni) begin
        l1i2perf_q <= '0;
        l1d2perf_q <= '0;
        l22perf_q  <= '0;
      end else begin
        l1i2perf_q <= l1i2perf_i;
        l1d2perf_q <= l1d2perf_i;
        l22perf_q  <= l22perf_i;
      end
    end

endmodule