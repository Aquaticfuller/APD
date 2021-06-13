// Copyright 2021 RISC-V International Open Source Laboratory (RIOS Lab). All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

#define Vtop Vtestbench
#include <verilated.h>          // Defines common routines
#include <stdio.h>
#include "Vtestbench.h"               // From Verilating "top.v"
#include <time.h>

#ifdef SPIKE_DEBUG    
#include <stdlib.h>
#include <vector>
#include <string>
#include <memory>
#include<iostream>
#include <dlfcn.h>


#include "sim.h"
#include "disasm.h"


#define CSRNUM 9
#define SPIKE_OFFSET 5 // spike has a few instrs start from addr 0x0, overlook them
#define STEP 0
#define SPIKE_STEP_NUM 1000000
#define SPIKE_DEBUG_CSR
#endif

#ifdef LAB_TEST2
#define NXPR 32
#define CSRNUM 9
#endif

// If "verilator --trace" is used, include the tracing class
#if VM_TRACE
    # include <verilated_vcd_c.h>
#endif

#ifdef U_TEST
    # include"test_files.h"
#else
    # define TEST_NUM 1
    char test_files[TEST_NUM][100]={"../test_program/benchmarks/dhrystone.bin"};
#endif
Vtop *top;                      // Instantiation of module

vluint64_t main_time = 0;       // Current simulation time
// This is a 64-bit integer to reduce wrap over issues and
// allow modulus.  This is in units of the timeprecision
// used in Verilog (or from --timescale-override)


enum     passfail { BLANK, PASSED, FAILED_TIMEOUT, FAILED_FUNC, NORMAL_EXIT};
typedef struct {
    passfail test_result;
    uint32_t exit_code;
} judge_t;

passfail judge_pass(unsigned long pc);
judge_t run(   
                Vtop *top, 
                VerilatedVcdC** tfp, 
                long local_time
#ifdef SPIKE_DEBUG                
                , 
                std::vector<state_t> reg_record, 
                std::vector<insn_t>  inst_record
#endif
);
judge_t loop_run(int loop, int argc, char** argv);

#ifdef SPIKE_DEBUG  
int spikeaaa(int argc, char** argv, int step_num,
        std::vector<state_t> &reg_record, std::vector<insn_t> &inst_record);
int cosim_spike(std::vector<state_t> &reg_record, std::vector<insn_t>  &inst_record, int step_num_sum, int argc, char** argv);
int cosim_compare(std::vector<state_t> &reg_record, std::vector<insn_t>  &inst_record, Vtop *top, int &step_num);
#endif

int reg_print(Vtop *top);

double sc_time_stamp ()         // Called by $time in Verilog
{
    return main_time;           // converts to double, to match
                                // what SystemC does
}

int main(int argc, char** argv) 
{
    clock_t start, stop;
    double duration;

    int ret = 0;
    Verilated::commandArgs(argc, argv);   // Remember args
    int loop;// = 29;
    judge_t judge[TEST_NUM];
    start = clock();
    for(loop = 0; loop < TEST_NUM; loop++)
    {
        judge[loop].test_result = BLANK;
        judge[loop].exit_code   = 0;
#ifdef U_TEST
        printf("%3d: ", loop);
#endif
        judge[loop] = loop_run(loop, argc, argv); 

        if(judge[loop].test_result == NORMAL_EXIT)
        {
            printf("Normally exit, exiting...\n");
            // break;
        }
        else if(judge[loop].test_result == BLANK)
        {
            printf("Unknown error, exiting...\n");
            // break;
        }
        else if (judge[loop].test_result == FAILED_FUNC)
        {
            printf("Functional error, exiting...\n");
            // break;
        }
    }
    stop = clock();
    duration = ((double)(stop - start)) / CLOCKS_PER_SEC;
    printf("Real run time = %.2f seconds\n", duration);
#ifdef U_TEST
    FILE *fp;
    if((fp = fopen("../logs/utestlog.dump", "wb+")) == NULL)
    {
        printf("log file open failed\n");
    }
    printf("\nSummary, failed entries, also in logs/utestlog:\n");
    fprintf(fp, "Summary, failed entries, also in logs/utestlog:\n");
    printf("\nPassed:\n");
    fprintf(fp, "\nPassed:\n");
    for(loop = 0; loop < TEST_NUM; loop++)
    {
        if (judge[loop].test_result == PASSED)
        {
            printf("%3d:  %s\n", loop, test_files[loop]);
            fprintf(fp, "%3d:  %s\n", loop, test_files[loop]);
            ret = 1;
        }
    }

    printf("\nNormally exited, may have problem(s):\n");
    fprintf(fp, "\nNormally exited, may have problem(s):\n");
    for(loop = 0; loop < TEST_NUM; loop++)
    {
        if (judge[loop].test_result == NORMAL_EXIT)
        {
            printf("%3d:  %s, exit_code = 0x%x\n", loop, test_files[loop], judge[loop].exit_code);
            fprintf(fp, "%3d:  %s, exit_code = 0x%x\n", loop, test_files[loop], judge[loop].exit_code);
            ret = 1;
        }
    }

    printf("\nFailed Timeout:\n");
    fprintf(fp, "\nFailed Timeout:\n");
    for(loop = 0; loop < TEST_NUM; loop++)
    {
        if (judge[loop].test_result == FAILED_TIMEOUT)
        {
            printf("%3d:  %s\n", loop, test_files[loop]);
            fprintf(fp, "%3d:  %s\n", loop, test_files[loop]);
            ret = 1;
        }
    }
    printf("\nFailed Functional:\n");
    fprintf(fp, "\nfailed Functional:\n");
    for(loop = 0; loop < TEST_NUM; loop++)
    {
        if (judge[loop].test_result == FAILED_FUNC)
        {
            printf("%3d:  %s, exit_code = 0x%x\n", loop, test_files[loop], judge[loop].exit_code);
            fprintf(fp, "%3d:  %s, exit_code = 0x%x\n", loop, test_files[loop], judge[loop].exit_code);
            ret = 1;
        }
    }
    printf("\nFailed Others:\n");
    fprintf(fp, "\nFailed Others:\n");
    for(loop = 0; loop < TEST_NUM; loop++)
    {
        if (judge[loop].test_result == BLANK)
        {
            printf("%3d:  %s\n", loop, test_files[loop]);
            fprintf(fp, "%3d:  %s\n", loop, test_files[loop]);
            ret = 1;
        }
    }
    fclose(fp);
#endif
    return ret;
}

judge_t run(   
                Vtop *top, 
                VerilatedVcdC** tfp, 
                long local_time
#ifdef SPIKE_DEBUG 
                ,                
                std::vector<state_t> reg_record, 
                std::vector<insn_t>  inst_record
#endif
)
{
#ifdef SPIKE_DEBUG 
    int step_num = SPIKE_OFFSET;
#endif

    judge_t judge;
    judge.test_result = BLANK;
    judge.exit_code   = 0;

    top->rstn = 0;           // Set some inputs
    top->clk = 0;

    while (!Verilated::gotFinish() && (judge.test_result == BLANK)) 
    {
        if (local_time > 10) 
        {
            top->rstn = 1;    // Deassert reset
        }

        top->clk = !top->clk;  // Toggle clock
#ifdef U_TEST
        // judge.test_result = judge_pass(top->debug_o_wb_pc);
        judge.test_result = BLANK;
        if(judge.test_result == BLANK && (top->exit_verilator == 1)) // normal exit
        {
            judge.test_result = NORMAL_EXIT;
            judge.exit_code   = top->exit_verilator;
        }
        else if(judge.test_result == BLANK && (top->exit_verilator != 0 && top->exit_verilator != 1)) // error exit
        {
            judge.test_result = FAILED_FUNC;
            judge.exit_code   = top->exit_verilator;
        }

        if(judge.test_result == BLANK) // continue
        {
        }
        else if(judge.test_result == PASSED) //pass
        {
            printf("Passed   ");
            break;
        }
        else if(judge.test_result == FAILED_FUNC)// failed
        {
            printf("Failed, Functional error, exit_code = 0x%x   ", top->exit_verilator);
            break;
        }
        else if(judge.test_result == NORMAL_EXIT) // normal exit, can be seen as pass
        {
            printf("Normally exited   ");
            break;
        }
        if(local_time > 100000)//6000000)
        {
            printf("Failed, Timeout error   ");
            judge.test_result = FAILED_TIMEOUT;
            break;
        }
#endif            

        top->eval();            // Evaluate model, Verilator firstly looks for changes in clock signals, then evaluates related sequential always blocks

        main_time++;            // Time passes
        local_time++;

#ifdef SPIKE_DEBUG
    if(cosim_compare(reg_record, inst_record, top, step_num) == 1)
    {
        judge.test_result = FAILED_FUNC;
    }
#endif

#ifdef LAB_TEST2
    // reg_print(top);
    if(top->exit_verilator == 1)
    {
        judge.test_result = NORMAL_EXIT;
        judge.exit_code   = top->exit_verilator;
        break;
    }
    // if(top->debug_o_wb_pc == 0x105d0) // hit_under_hit:1035a, bfs:105d0, scatter: 102d6
    // {
    //     long temp_gpr_a3, temp_gpr_a4;
    //     static long last_gpr_a4 = 0;

    //     temp_gpr_a4 = (long)(top->debug_o_wb_gpr[2*14]) + ((long)(top->debug_o_wb_gpr[2*14+1]) << 32);
    //     if(temp_gpr_a4 - last_gpr_a4 >= 0x10000)
    //     {   
    //         temp_gpr_a3 = (long)(top->debug_o_wb_gpr[2*13]) + ((long)(top->debug_o_wb_gpr[2*13+1]) << 32);
    //         printf("a3=0x%lx, a4=0x%lx, memset: a4/a3=%f\n", temp_gpr_a3, temp_gpr_a4, (float)temp_gpr_a4/(float)temp_gpr_a3*100.0);
    //         last_gpr_a4 = temp_gpr_a4;
    //     }
    // }
#endif

#if VM_TRACE
        // Dump trace data for this cycle
        for(int loop_m = 0; loop_m < 1; loop_m++)
        {
            if (tfp[loop_m]) tfp[loop_m]->dump(main_time);
        }
#endif
    }
    return judge;
}

passfail judge_pass(unsigned long pc)
{
    // printf("0x%x\n", pc);
    if(pc >= 0x80000058 && pc < 0x80000064)
        return PASSED; //pass
    else if (pc >= 0x80000040 && pc < 0x80000054)
        return FAILED_FUNC; //fail
    else
        return BLANK;
}

judge_t loop_run(int loop, int argc, char** argv)
{
    top = new Vtop;             // Create instance
    long local_time = 0;
    judge_t judge;
    judge.test_result = BLANK;
    judge.exit_code   = 0;

#ifdef SPIKE_DEBUG 
    std::vector<state_t> reg_record;
    std::vector<insn_t>  inst_record;
    int step_num_sum = SPIKE_STEP_NUM;
#endif

#if VM_TRACE
    // If verilator was invoked with --trace argument,
    // and if at run time passed the +trace argument, turn on tracing
    VerilatedVcdC** tfp = new VerilatedVcdC*[1];
    int loop_i;
    for(loop_i=0;loop_i<1;loop_i++)
    {
        tfp[loop_i] = new VerilatedVcdC;
        top->trace(tfp[loop_i], 99);  // Trace 99 levels of hierarchy
    }
    //VerilatedVcdC* tfp = NULL;
    const char* flag = Verilated::commandArgsPlusMatch("trace");
    if (flag && 0==strcmp(flag, "+trace")) {
        Verilated::traceEverOn(true);  // Verilator must compute traced signals
#ifndef U_TEST
        VL_PRINTF("Enabling waves into logs/vlt_dump.vcd...\n");
#endif
       // tfp = new VerilatedVcdC;
        //top->trace(tfp, 99);  // Trace 99 levels of hierarchy
        Verilated::mkdir("../logs");
        for(loop_i=0;loop_i<1;loop_i++)
        {
            char a[40];
            sprintf(a,"%s%d%s","../logs/vlt_dump", loop_i, ".vcd");

            tfp[loop_i]->open(a);  // Open the dump file
        }
    }
#endif

    
#ifdef U_TEST
    // char str1[100] = "../test_program/isa_2/isa_verilator/";
    char str1[100] = "../riscv-tests/isa/";
    strcat(str1,test_files[loop]);
#else
    char str1[100];// = argv[1]; //"../test_program/isa_2/isa_verilator/rv64um-p-mul.bin";  // "../test_program/benchmarks/dhrystone.bin";
    strcpy(str1, argv[1]);
  #ifndef LAB_TEST
  #ifndef LAB_TEST2
    strcat(str1, ".bin");
  #endif
  #endif
#endif
    printf("%s\n",str1);
    top->image_f = str1;

#ifdef SPIKE_DEBUG
    cosim_spike(reg_record, inst_record, step_num_sum, argc, argv);
#endif

    judge = run(top, tfp, local_time
#ifdef SPIKE_DEBUG
    , reg_record , inst_record
#endif
    );  
    printf(" %s\n",test_files[loop]);

    top->final();               // Done simulating

    delete top;
#if VM_TRACE
    // Close trace if opened
    for(int count = 0; count < 1; count++)
    {
        if (tfp[count]) { tfp[count]->close(); tfp[count] = NULL; }
    }
#endif
    return judge;
}

#ifdef SPIKE_DEBUG  
int cosim_spike(std::vector<state_t> &reg_record, std::vector<insn_t>  &inst_record, int step_num_sum, int argc, char** argv)
{
    int ret = 0;
    char** command = new char*[4];
    char str0[] = "./spike";
    char str1[] = "--isa=RV64IMAFDC";
    char str2[] = "-d";
    // char str3[] = "pk";
    // char str4[] = "../test_program/isa_2/isa_verilator/rv64um-p-mul"; // "../test_program/benchmarks/dhrystone.riscv";
    char str4[100];
    strcpy(str4, argv[1]);
    // strcat(str4, ".riscv");

    command[0] = str0;
    command[1] = str1;
    command[2] = str2;
    // command[3] = str3;
    command[3] = str4;
    int command_num = 4;


#ifdef SPIKE_DEBUG
    ret = spikeaaa(command_num, command, step_num_sum, reg_record, inst_record);

    std::cout<<"spike finished!"<<std::endl;
    getchar();
#endif
    return ret;
}

int cosim_compare(std::vector<state_t> &reg_record, std::vector<insn_t>  &inst_record, Vtop *top, int &step_num)
{
    static long unsigned int pc_last[2]   = {0, 0};
    long unsigned int pc_this[2]   = {top->debug_o_wb_pc_0, top->debug_o_wb_pc_1};
    int commit_valid[2]  = {top->debug_o_wb_valid_0, top->debug_o_wb_valid_1};
    int err = 0;
    int processor_start = 0;

    char csrNames[CSRNUM][50]=
    {
        "misa",
        "mhartid",
        "mstatus",
        "mtvec",
        "mscratch",
        "mepc",
        "mcause",
        "mtval",
        "mcycle"
    };
#ifdef SPIKE_DEBUG_CSR
    unsigned long long csrValues[CSRNUM];
    for (int i = 0; i < CSRNUM; i++)
    {
        unsigned long temp_csr = 0;
        temp_csr = (long)(top->debug_o_wb_csr[2*i]) + ((long)(top->debug_o_wb_csr[2*i+1]) << 32);
        csrValues[i] = temp_csr;
    }
#endif
    disassembler_t* disassembler = new disassembler_t(32);

    for(int i = 0; i < 2; i++)
    {
        
        if( (/*pc_last[i] != pc_this[i] ||*/ commit_valid[i]) && top->rstn == 1 && top->clk == 0 && pc_last[i] != 0)
        {
            int r;
            unsigned long temp_gpr = 0;
            
            
            fprintf(stderr, "\n\n%-4s: 0x%08x\n", "pc", pc_this[i]);//pc from processor


            //processor

            // fprintf(stderr, "processor: 0x%016" PRIx64 " (0x%016" PRIx64 ") %s\n",
            //          pc_last, inst_last, disassembler->disassemble(inst_last).c_str());
            fprintf(stderr, "processor: 0x%016" PRIx64 "\n", pc_this[i]);

            for ( r = 0; r < NXPR; ++r)
            {
                temp_gpr = (long)(top->debug_o_wb_gpr[2*r]) + ((long)(top->debug_o_wb_gpr[2*r+1]) << 32);
                fprintf(stderr, "%-4s: 0x%016" PRIx64 "  ", xpr_name[r], temp_gpr);
                if ((r + 1) % 4 == 0)
                {
                    fprintf(stderr, "\n");
                }
            }

    #ifdef SPIKE_DEBUG_CSR
            for ( r = 0; r < CSRNUM; ++r)
            {
                fprintf(stderr, "%-4s: 0x%016" PRIx64 "  ", csrNames[r], csrValues[r]);
                if ((r + 1) % 4 == 0)
                {
                    fprintf(stderr, "\n");
                }
            }
    #endif
            fprintf(stderr, "\n");
            // printf("privilege level %d (0=user, 1=superviser, 2=hyperviser, 3=machine)\n", top->priv_lvl_ver);


            // spike simulator
            // disasm from spike
            uint64_t bits = inst_record[step_num-1].bits() & ((1ULL << (8 * insn_length(inst_record[step_num-1].bits()))) - 1);
            fprintf(stderr, "\nsimulator: 0x%016" PRIx64 " (0x%016" PRIx64 ") %s\n",
                        /* pc_last*/(reg_record.begin()+step_num-1)->pc, bits, disassembler->disassemble(inst_record[step_num-1]).c_str());


            for ( r = 0; r < NXPR; ++r)
            {
                // regfile_t.h:   template <class T, size_t N, bool zero_reg> class regfile_t
                fprintf(stderr, "%-4s: 0x%016" PRIx64 "  ", xpr_name[r], (reg_record.begin()+step_num)->XPR[r] );
                if ((r + 1) % 4 == 0)
                {
                    fprintf(stderr, "\n");
                }
            }

            // if( top->debug_o_wb_pc != (reg_record.begin()+step_num-1)->pc)  // only compare pc
            // {
            if(!(pc_this[i] >= 0x80000048 && pc_this[i] <= 0x800000c0) ) // reg reset finished
            {
                for ( r = 0; r < NXPR; ++r)
                {
                    // processor inconsistent against spike sim
                    temp_gpr = (long)(top->debug_o_wb_gpr[2*r]) + ((long)(top->debug_o_wb_gpr[2*r+1]) << 32);
                    if((temp_gpr) != ((reg_record.begin()+step_num)->XPR[r])
                    )
                    {
                        if( 1 )
                        {
                            fprintf(stderr, "inconsistency found, reg:%-4s\nprocessor:0x%016llx\nspike    :0x%016llx\n",
                                    xpr_name[r], temp_gpr, unsigned((reg_record.begin()+step_num)->XPR[r]) );
                            //err = 1;
                             if( i == 1 || commit_valid[1] == 0 )
                            {
                                getchar();
                            }
                        }
                    }
                    if(unsigned(pc_this[i]) != unsigned((reg_record.begin()+step_num-1)->pc))  // add comparing pc
                    {
                        fprintf(stderr, "inconsistency found, reg:pc\nprocessor:0x%016llx\nspike    :0x%016llx\n",
                                unsigned(pc_this[i]), unsigned((reg_record.begin()+step_num-1)->pc) );
                        //err = 1;
                        getchar();
                    }
                }
                printf("step %d\n", step_num);
            }
            // }

            pc_last[i] = pc_this[i];
            step_num++;
            if(step_num >= SPIKE_STEP_NUM) // spike sim max
            {
                printf("spike sim ended at %d instr, exit...\n", step_num);
                err = 1;
            }
        }
        if(pc_last[i] == 0)
        {
            pc_last[i] = pc_this[i];
        }
    }


    delete disassembler;
#if STEP
    getchar();
#endif
    return err;
}

#endif

#ifdef LAB_TEST2
int reg_print(Vtop *top)
{
    static long pc_last   = 0;
    int err = 0;

    char csrNames[CSRNUM][50]=
    {
        "misa",
        "mhartid",
        "mstatus",
        "mtvec",
        "mscratch",
        "mepc",
        "mcause",
        "mtval",
        "mcycle"
    };

    unsigned long long csrValues[CSRNUM];
    for (int i = 0; i < CSRNUM; i++)
    {
        unsigned long temp_csr = 0;
        temp_csr = (long)(top->debug_o_wb_csr[2*i]) + ((long)(top->debug_o_wb_csr[2*i+1]) << 32);
        csrValues[i] = temp_csr;
    }


    if( (pc_last != top->debug_o_wb_pc) && top->rstn == 1 && pc_last != 0)
    {
        int r;
        unsigned long temp_gpr = 0;
        
        
        fprintf(stderr, "\n\n%-4s: 0x%08x\n", "pc", top->debug_o_wb_pc);//pc from processor


        //processor

        // fprintf(stderr, "processor: 0x%016" PRIx64 " (0x%016" PRIx64 ") %s\n",
        //          pc_last, inst_last, disassembler->disassemble(inst_last).c_str());
        fprintf(stderr, "processor: 0x%016" PRIx64 "\n", top->debug_o_wb_pc);

        for ( r = 0; r < NXPR; ++r)
        {
            temp_gpr = (long)(top->debug_o_wb_gpr[2*r]) + ((long)(top->debug_o_wb_gpr[2*r+1]) << 32);
            fprintf(stderr, "%-4d: 0x%016" PRIx64 "  ", r, temp_gpr);
            if ((r + 1) % 4 == 0)
            {
                fprintf(stderr, "\n");
            }
        }

        for ( r = 0; r < CSRNUM; ++r)
        {
            fprintf(stderr, "%-4s: 0x%016" PRIx64 "  ", csrNames[r], csrValues[r]);
            if ((r + 1) % 4 == 0)
            {
                fprintf(stderr, "\n");
            }
        }

        fprintf(stderr, "\n");
        printf("privilege level %d (0=user, 1=superviser, 2=hyperviser, 3=machine)\n", top->priv_lvl_ver);



        pc_last = top->debug_o_wb_pc;
       
    }

    if(pc_last == 0)
    {
        pc_last = top->debug_o_wb_pc;
    }

#if STEP
    getchar();
#endif
    return err;
}
#endif