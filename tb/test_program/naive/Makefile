CC = riscv64-unknown-elf-
SRCS = $(wildcard *.S)
TAR1 = $(SRCS:.S=.bin)
TAR2 = $(SRCS:.S=.dump)
LDFILE = naive.ld
default: rv32

.PHONY: rv32
rv32: $(TAR1) $(TAR2)

%.bin: %.om
	$(CC)objcopy -O binary $< $@
%.om: %.o
	$(CC)ld -T $(LDFILE) $< -o $@
%.dump: %.o
	$(CC)objdump -d $< -M no-aliases,numeric > $@ 
%.o: %.S
	$(CC)as $< -o $@

.PHONY : clean
clean:
	-rm *.o *.om *.bin *.dump
