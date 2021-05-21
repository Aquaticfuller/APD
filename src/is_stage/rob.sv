module rob
import riscv_pkg::*;
import apd_pkg::*; 
#(
)(
  input  logic                clk_i,
  input  logic                rst_ni,
  input  logic                flush_i,
  
  // from is dispatch
  input  fu_data_t            dispatch_entry_i,
  input  logic                dispatch_entry_valid_i,
  output logic                rob_ready_o,
  
  // to ex
  output fu_data_t            is2ex_o,
  output logic                is2ex_valid_o,
  input  logic                ex_ready_i,
  
  // from ex for wb
  input ex2wb_t               ex2wb_i,
  
  // from ex
  input  logic                complete_valid_i
);

    rob_entry_t [ROB_ENTRY_NUM-1:0] rob_entry_q;
    rob_entry_t                     rob_entry_new_d, rob_entry_old_d;
    logic [ROB_ENTRY_NUM_INDEX-1:0] free_ptr;
    logic [ROB_ENTRY_NUM_INDEX-1:0] oldest_ptr;
    logic [ROB_ENTRY_NUM_INDEX:0]   free_cnt_q, free_cnt_d, free_cnt_diff;
    logic commit_valid;
    logic rob_empty_en, rob_full_en;
    logic free_ptr_inc_en;
    logic oldest_ptr_inc_en;

    assign rob_entry_new_d = '{
        valid      : !complete_valid_i, // TODO
        dispatched : 1'b1,
        issued     : 1'b1, // TODO
        opcode     : dispatch_entry_i,
        rs1        : '{
                        present : 1'b1, // TODO
                        tag     : '0,   // TODO
                        operand : dispatch_entry_i.operand_a
                    },
        rs2         : '{
                        present : 1'b1, // TODO
                        tag     : '0,   // TODO
                        operand : dispatch_entry_i.operand_b
                    },
        rd          : '{
                        completed : complete_valid_i, // TODO
                        present   : ex2wb_i.wb_valid, // TODO
                        rd        : dispatch_entry_i.rd,
                        result    : ex2wb_i.wb_data,    // TODO
                        exception : dispatch_entry_i.ex // TODO
                    }
    };
    always_comb begin: rob_entry_old_d_comb
        rob_entry_old_d                 = rob_entry_q[oldest_ptr];
        rob_entry_old_d.rd.completed    = 1'b1;
        rob_entry_old_d.rd.present      = ex2wb_i.wb_valid;
        rob_entry_old_d.rd.result       = ex2wb_i.wb_data;
        // if(!rob_entry_q[oldest_ptr].rd.exception.valid) begin
        //     rob_entry_old_d.rd.exception    = ex2wb_i. 
        // end
        // TODO, exception
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : rob_entry_q_update
        if(!rst_ni) begin
            rob_entry_q <= '0;
        end else begin
            if(dispatch_entry_valid_i & rob_ready_o) begin
                rob_entry_q[free_ptr] <= rob_entry_new_d;
            end
            if(complete_valid_i && (!rob_empty_en)) begin
                rob_entry_q[oldest_ptr] <= rob_entry_old_d;
            end
            if(commit_valid && (!rob_empty_en)) begin
                rob_entry_q[oldest_ptr].valid <= 1'b0;
            end
        end
    end

    assign free_ptr_inc_en      = dispatch_entry_valid_i && (!rob_full_en);
    assign oldest_ptr_inc_en    = commit_valid && (!rob_empty_en || complete_valid_i);

    always_ff @(posedge clk_i or negedge rst_ni) begin : free_ptr_update
        if(!rst_ni) begin
            free_ptr    <= '0;
        end else if(flush_i) begin
            free_ptr    <= '0;
        end else if(free_ptr_inc_en) begin
            free_ptr    <= free_ptr + 1;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : oldest_ptr_update
        if(!rst_ni) begin
            oldest_ptr  <= '0;
        end else if(flush_i) begin
            oldest_ptr  <= '0;
        end else if(oldest_ptr_inc_en) begin
            oldest_ptr  <= oldest_ptr + 1;
        end
    end

    assign free_cnt_diff = free_ptr_inc_en & oldest_ptr_inc_en ? '0
                         : (free_ptr_inc_en ? -1 : 1);
    assign free_cnt_d = free_cnt_q + free_cnt_diff;
    
    always_ff @(posedge clk_i or negedge rst_ni) begin : cnt_update
        if(!rst_ni) begin
            free_cnt_q    <= ROB_ENTRY_NUM;
        end else if(flush_i) begin
            free_cnt_q    <= ROB_ENTRY_NUM;
        end else if(free_ptr_inc_en || oldest_ptr_inc_en) begin
            free_cnt_q <= free_cnt_d;
        end
    end

    // control signals
    assign rob_ready_o  = !rob_full_en;
    assign commit_valid = rob_entry_q[oldest_ptr].dispatched 
                        & rob_entry_q[oldest_ptr].issued
                        & rob_entry_q[oldest_ptr].rs1.present
                        & rob_entry_q[oldest_ptr].rs2.present
                        & rob_entry_q[oldest_ptr].rd.present;

    assign rob_empty_en = free_cnt_q == ROB_ENTRY_NUM;
    assign rob_full_en  = free_cnt_q == '0;

    //synthesis translate_off
    //buffer pointer assertions go here
    `ifndef SYNTHESIS
    `ifndef VERILATOR
    chk_inst_re_i: assert property (@(posedge clk_i) disable iff (!rst_ni) (flush_i) |-> !ex_ready_i) else $error("%m: reorder buffer is not supposed to be read during pipeline stall_i and flush_i");
    chk_free_cnt: assert property (@(posedge clk_i) disable iff (!rst_ni) free_cnt_q <= ROB_ENTRY_NUM) else $error("%m: reorder buffer credit calculation overflow");
    chk_overflow1: assert property (@(posedge clk_i) disable iff (!rst_ni) (free_ptr_inc_en) |-> ((free_ptr != oldest_ptr) || (free_cnt_q == ROB_ENTRY_NUM))) else $error("%m: reorder buffer overflow1, free_ptr=%h, oldest_ptr=%h, free_cnt_q=%h", free_ptr, oldest_ptr, free_cnt_q);
    chk_overflow2: assert property (@(posedge clk_i) disable iff (!rst_ni) (oldest_ptr_inc_en & ~free_ptr_inc_en) |-> ((free_ptr != oldest_ptr) || (free_cnt_q == 0))) else $error("%m: reorder buffer overflow2, free_ptr=%h, oldest_ptr=%h, free_cnt_q=%h", free_ptr, oldest_ptr, free_cnt_q);
    `endif // VERILATOR
    `endif // SYNTHESIS
    
    //synthesis translate_on

endmodule