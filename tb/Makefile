
RTL_ROOT            = ../src
RTL_COMMONCELL_PATH = $(RTL_ROOT)/common_cell
RTL_CACHE_PATH      = $(RTL_ROOT)/cache_subsystem
RTL_FRANTEND_PATH   = $(RTL_ROOT)/frontend
RTL_IDSTAGE_PATH    = $(RTL_ROOT)/id_stage
RTL_ISSTAGE_PATH    = $(RTL_ROOT)/is_stage
RTL_EXSTAGE_PATH    = $(RTL_ROOT)/ex_stage
RTL_LSU_PATH    	= $(RTL_ROOT)/load_store_unit
RTL_MMU_PATH    	= $(RTL_ROOT)/mmu
RTL_LIB_PATH        = ../include

# BIN_PATH = riscv-tests/isa/rv64ui-p-sb#../64elfs/sample6430_elf64#test_program/isa_2/isa_verilator/rv64mi-p-illegal#test_program/benchmarks/dhrystone
BIN_PATH = test_program/benchmarks/median

# verilator spike cosim
SPIKE_LIB_PATH = ../mine_spike/riscv-isa-sim/build
SPIKE_INCLUDE_PATH = ../../mine_spike/include
SPIKE_LIB_FILES = ../$(SPIKE_LIB_PATH)/libspike.a  ../$(SPIKE_LIB_PATH)/libspike_main.a  ../$(SPIKE_LIB_PATH)/libriscv.a ../$(SPIKE_LIB_PATH)/libsoftfloat.a ../$(SPIKE_LIB_PATH)/libfesvr.a  #$(SPIKE_LIB_PATH)/spike.o



TB_ROOT           = ../tb
TB_APD            = $(TB_ROOT)/apd

TOP_NAME          = Vtestbench

# vpath %.vh $(RTL_ROOT)/common

SIM_FILES         = $(wildcard $(TB_APD)/*.sv)
LIB_FILES         = $(RTL_LIB_PATH)/riscv_pkg.sv \
					$(RTL_LIB_PATH)/apd_pkg.sv
RTL_FILES         = $(wildcard $(RTL_COMMONCELL_PATH)/*.sv) \
                    $(wildcard $(RTL_CACHE_PATH)/*.sv) \
					$(wildcard $(RTL_FRANTEND_PATH)/*.sv) \
                    $(wildcard $(RTL_IDSTAGE_PATH)/*.sv) \
                    $(wildcard $(RTL_ISSTAGE_PATH)/*.sv) \
                    $(wildcard $(RTL_EXSTAGE_PATH)/*.sv) \
					$(wildcard $(RTL_LSU_PATH)/*.sv) \
					$(wildcard $(RTL_MMU_PATH)/*.sv) \
					$(wildcard $(RTL_ROOT)/*.sv)

VERILATOR_FILES =   testbench.sv $(LIB_FILES)  \
                    $(SIM_FILES) $(RTL_FILES) --exe $(TB_ROOT)/sim_main.cpp 

ifeq ($(JOBS),)
  JOBS := $(shell grep -c ^processor /proc/cpuinfo 2>/dev/null)
  ifeq ($(JOBS),)
    JOBS := 1
  endif
endif

.PHONY: default, vcs, vcs_run_test, vcs_run, vcs_run_gui, vcs_run_test_gui, clean
default:

	-mkdir obj_dir

	verilator -I$(RTL_COMMON_PATH) -I"$(LIB_FILES)" -I$(TB_MEM_MODEL)    -Wno-fatal  --cc    $(VERILATOR_FILES) -LDFLAGS "-ldl -lpthread" --top-module "testbench"
	
	make -j$(JOBS) -C obj_dir -f $(TOP_NAME).mk $(TOP_NAME)

	make -j$(JOBS) -C ./test_program/benchmarks 

	cd obj_dir/ && ./$(TOP_NAME) +trace 

vcs:
	-mkdir obj_dir
	make -j$(JOBS) -C ./test_program/benchmarks
	make -j$(JOBS) -C ./riscv-tests/isa XLEN=64
	vcs -sverilog testbench.sv $(LIB_FILES) $(SIM_FILES) $(RTL_FILES) +incdir+../rtl/common +incdir+/opt/cad/synopsys/installs/syn/Q-2019.12-SP5-1/dw/sim_ver -full64 -debug_access+all
	chmod -R 775 obj_dir

TEST_CASES=$(wildcard ./test_program/isa/rv64u*-p-*.bin)
vcs_run_test:
	-rm -rf ./sim_test_report.txt
	touch ./sim_test_report.txt
	$(foreach case, $(TEST_CASES), echo "$(case)" >> sim_test_report.txt; ./simv +backdoor_load_image=$(case) +report_file=./sim_test_report.txt +case_name=$(case);)

vcs_run_test_gui:
	-rm -rf ./sim_test_report.txt
	touch ./sim_test_report.txt
	./simv -gui  +backdoor_load_image=./test_program/isa/rv64ui-p-and.bin +report_file=./sim_test_report.txt +case_name=rv64ui-p-and

BENCHMARK_CASES=$(wildcard /home/ywei/rrv64/tb/test_program/embench-iot/bd/src/*/*.bin)
vcs_run_benchmark:
	-rm -rf ./sim_test_report.txt
	touch ./sim_test_report.txt
	$(foreach case, $(BENCHMARK_CASES), echo "$(case)" >> sim_test_report.txt; ./simv +backdoor_load_image=$(case) +report_file=./sim_test_report.txt +case_name=$(case);)


vcs_run:
	./simv +backdoor_load_image=./$(BIN_PATH).bin #./test_program/isa_2/isa_verilator/rv64uc-p-rvc.bin

vcs_run_gui:
	./simv -gui +backdoor_load_image=./test_program/benchmarks/dhrystone.bin

vcs_cosim:
	make -j$(JOBS) -C ./cosim
	vcs -sverilog testbench.sv $(LIB_FILES) $(SIM_FILES) $(RTL_FILES) ./cosim/main.so +incdir+../rtl/common +incdir+/opt/cad/synopsys/installs/syn/Q-2019.12-SP5-1/dw/sim_ver -full64 -debug_access+all +define+COSIM
	./simv +backdoor_load_image=./test_program/benchmarks/_dhrystone.bin +define+COSIM

vcs_rust:
	vcs -sverilog testbench.sv $(LIB_FILES) $(SIM_FILES) $(RTL_FILES) +incdir+../rtl/common +incdir+/opt/cad/synopsys/installs/syn/Q-2019.12-SP5-1/dw/sim_ver -full64 -debug_access+all
	RUST_BACKTRACE=1 ./simv +backdoor_load_image=./test_program/benchmarks/dhrystone.bin   -sv_root  /home/cwang/work/riscv-rust/target/release -sv_lib liblab1 


verilator_run_test:
	# make -j$(JOBS) -C ./test_program/isa_2/isa_verilator XLEN=64
	make -j$(JOBS) -C ./riscv-tests/isa XLEN=64
	-mkdir obj_dir
	verilator --trace -DU_TEST -DV -I"$(LIB_FILES)"   -Wno-fatal  --cc    $(VERILATOR_FILES) -CFLAGS "-DU_TEST -DV" -LDFLAGS "-ldl -lpthread" --top-module "testbench"
	make -j$(JOBS) -C obj_dir -f $(TOP_NAME).mk $(TOP_NAME)


verilator_cosim:
	-mkdir obj_dir
	make -j$(JOBS) -C ./cosim
	verilator -I$(RTL_COMMON_PATH) -I"$(LIB_FILES)" -I$(TB_MEM_MODEL)    -Wno-fatal  --cc    $(VERILATOR_FILES) ../cosim/main.so -LDFLAGS "-ldl -lpthread" --top-module "testbench" -DCOSIM -CFLAGS "-DVERILATOR_COSIM"
	make -j$(JOBS) -C obj_dir -f $(TOP_NAME).mk $(TOP_NAME)
	cd obj_dir/ && ./$(TOP_NAME) +trace 

verilator:
	-mkdir obj_dir
	verilator --trace --trace-structs --unroll-count 256   -I"$(LIB_FILES)"   -Wno-fatal  --cc    $(VERILATOR_FILES)  -LDFLAGS "-ldl -lpthread" --top-module "testbench"
	make -j$(JOBS) -C obj_dir -f $(TOP_NAME).mk $(TOP_NAME)

verilator_spike:
	 -mkdir obj_dir
		ar rcs $(SPIKE_LIB_PATH)/libspike.a $(SPIKE_LIB_PATH)/spike.o  $(SPIKE_LIB_PATH)/libspike_main.a  \
    $(SPIKE_LIB_PATH)/libriscv.a  $(SPIKE_LIB_PATH)/libsoftfloat.a  $(SPIKE_LIB_PATH)/libfesvr.a
	  verilator --unroll-count 256 --trace --trace-structs -DSPIKE_DEBUG -I"$(LIB_FILES)"  -Wno-fatal  --cc  $(VERILATOR_FILES) $(SPIKE_LIB_FILES) -CFLAGS "-I$(SPIKE_INCLUDE_PATH) -DSPIKE_DEBUG" -LDFLAGS "-ldl -lpthread" --top-module "testbench"
	  make -j$(JOBS) -C obj_dir -f $(TOP_NAME).mk $(TOP_NAME)



verilator_run:
	-mkdir logs
	make -j$(JOBS) -C ./test_program/benchmarks
	cd obj_dir/ && ./$(TOP_NAME) ../$(BIN_PATH) # +trace 



verilator_run_dhrystone:
	-mkdir logs
	make -j$(JOBS) -C ./test_program/benchmarks
	cd obj_dir/ && ./$(TOP_NAME) ../test_program/benchmarks/dhrystone # +trace 


verilator_run_coremark:
	-mkdir logs
	-make -j$(JOBS) -C ./test_program/coremark PORT_DIR=simple
	cd obj_dir/ && ./$(TOP_NAME) ../test_program/coremark/coremark

verilator_run_embench:
	-mkdir logs
	-cd ./test_program/embench-iot && ./build_all.py --clean --arch=riscv64
	cd obj_dir/ && ./$(TOP_NAME) ../test_program/embench-iot/bd/src/aha-mont64/aha-mont64

vcs_run_embench:
	-mkdir logs
	-cd ./test_program/embench-iot && ./build_all.py --clean --arch=riscv64
	./simv +backdoor_load_image=./test_program/embench-iot/bd/src/crc32/crc32.bin

vcs_run_dhrystone:
	./simv +backdoor_load_image=./test_program/benchmarks/dhrystone.bin 

vcs_run_coremark:
	-mkdir logs
	-make -j$(JOBS) -C ./test_program/coremark PORT_DIR=simple
	./simv +backdoor_load_image=./test_program/coremark/coremark.bin

scp: 
	make clean
	scp -r ../src zfu@10.8.6.3:~/rios/apd_from_lab1/apd
	scp -r ../include zfu@10.8.6.3:~/rios/apd_from_lab1/apd
	
verilator_run_lab:
	-mkdir obj_dir
	verilator --trace --unroll-count 256  -DLAB_TEST -I"$(LIB_FILES)"   -Wno-fatal  --cc    $(VERILATOR_FILES) -CFLAGS "-DLAB_TEST" -LDFLAGS "-ldl -lpthread" --top-module "testbench"
	make -j$(JOBS) -C obj_dir -f $(TOP_NAME).mk $(TOP_NAME)
	make -C ../64elfs rtl_verilator

vcs_run_lab:
	-mkdir obj_dir
	-mkdir logs
	vcs -sverilog testbench.sv $(LIB_FILES) $(SIM_FILES) $(RTL_FILES) +incdir+../rtl/common +incdir+/opt/cad/synopsys/installs/syn/Q-2019.12-SP5-1/dw/sim_ver -full64 -debug_access+all +define+LAB_TEST
	make -C ../64elfs rtl_vcs

verilator_run_lab2:
	-mkdir obj_dir
	verilator --trace --unroll-count 256  -DLAB_TEST2 -I"$(LIB_FILES)"   -Wno-fatal  --cc    $(VERILATOR_FILES) -CFLAGS "-DLAB_TEST2" -LDFLAGS "-ldl -lpthread" --top-module "testbench"
	make -j$(JOBS) -C obj_dir -f $(TOP_NAME).mk $(TOP_NAME)
	# cd obj_dir/ && ./$(TOP_NAME) ../../pattern/BFS2.0.txt
	# cd obj_dir/ && ./$(TOP_NAME) ../../mapping/small.txt 2>&1 | tee ../logs/dump
	# make -C ../pattern dumpelf
	make -j8 -C ../pattern run_all


vcs_run_lab2:
	-mkdir obj_dir
	-mkdir logs
	vcs -sverilog testbench.sv $(LIB_FILES) $(SIM_FILES) $(RTL_FILES) +incdir+../rtl/common +incdir+/opt/cad/synopsys/installs/syn/Q-2019.12-SP5-1/dw/sim_ver -full64 -debug_access+all +define+LAB_TEST2
	./simv +backdoor_load_image=../pattern/miss_under_miss.txt.directtest
	# make -C ../pattern dumpelf
	# make -C ../pattern rtl_vcs

clean:
	-rm -rf ./*.vpd
	-rm -r ./obj_dir
	-rm -rf ./csrc ./simv.daidir ./simv
	-rm -rf ./logs
	-make -C ./test_program/benchmarks clean
	-make -C ./test_program/isa clean
