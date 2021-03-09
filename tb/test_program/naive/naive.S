    .org 0x0
    .option rvc
    .global _start

_start:
li a1, 0xbeef
li a2, 0xabcd
add a3,a1,a2
