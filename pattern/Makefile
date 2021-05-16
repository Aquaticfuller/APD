TEST_CASE=$(wildcard *.txt)
DUMP_CASE=$(wildcard *.o)
TEST_OUT=$(addprefix lab2_output_, $(TEST_CASE))
dumpelf:
	# cp -r /opt/cputest/lab2/pattern2.0/* .
	$(foreach case, $(DUMP_CASE), riscv64-unknown-elf-objcopy -O binary $(case) $(case).bin;)
	$(foreach case, $(DUMP_CASE), riscv64-unknown-elf-objdump --disassemble-all --disassemble-zeroes  $(case) > $(case).dump;)

rtl_verilator:
	$(foreach case, $(TEST_CASE), echo "testing: $(case)"; ../tb/obj_dir/Vtestbench $(case);)

rtl_vcs:
	$(foreach case, $(TEST_CASE), echo "testing: $(case)"; ../tb/simv  +backdoor_load_image=$(case);)

rust:
	$(foreach case, $(TEST_CASE), echo "$(case)"; /home/cwang/work/riscv-rust/target/release/lab1 $(case);)

run_all: $(TEST_OUT)

$(TEST_OUT):
	-mkdir ../tb/logs
	-mkdir ../tb/logs/$(subst .txt,,$@)
	-mkdir ../tb/logs/$(subst .txt,,$@)/dramsim_output
	-../tb/obj_dir/Vtestbench $(subst lab2_output_,,$@) > ../tb/logs/$(subst .txt,,$@)/$@
	/opt/DRAMsim3/build/dramsim3main /opt/DRAMsim3/configs/DDR4_4Gb_x16_2133.ini -c 1830064000 -t /home/zfu/rios/apd_from_lab1/apd/tb/logs/$(subst lab2_output_,dramsim_ver_,$@) -o /home/zfu/rios/apd_from_lab1/apd/tb/logs/$(subst .txt,,$@)/dramsim_output/

clean:
	$(foreach case, $(DUMP_CASE), rm $(case).bin;)
	$(foreach case, $(DUMP_CASE), rm $(case).dump;)
delete:
	$(foreach case, $(DUMP_CASE), rm $(case).bin;)
	$(foreach case, $(DUMP_CASE), rm $(case).dump;)
	$(foreach case, $(DUMP_CASE), rm $(case);)
	$(foreach case, $(TEST_CASE), rm $(case);)
