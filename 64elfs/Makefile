TEST_CASE=$(wildcard *_elf64) # *_elf64)

cpelf:
	cp /opt/cputest/64elfs/*_elf64 .
	$(foreach case, $(TEST_CASE), riscv64-unknown-elf-objcopy -O binary $(case) $(case).bin;)
	$(foreach case, $(TEST_CASE), riscv64-unknown-elf-objdump --disassemble-all --disassemble-zeroes  $(case) > $(case).dump;)

rtl_verilator:
	$(foreach case, $(TEST_CASE), echo "testing: $(case)"; ../tb/obj_dir/Vtestbench $(case).bin;)

rtl_vcs:
	$(foreach case, $(TEST_CASE), echo "testing: $(case)"; ../tb/simv  +backdoor_load_image=$(case).bin;)

rust:
	$(foreach case, $(TEST_CASE), echo "$(case)"; /home/cwang/work/riscv-rust/target/release/lab1 $(case);)

clean:
	$(foreach case, $(TEST_CASE), rm $(case).bin;)
	$(foreach case, $(TEST_CASE), rm $(case).dump;)
