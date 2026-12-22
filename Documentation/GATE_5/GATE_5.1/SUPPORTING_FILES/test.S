.section .text.init
.globl _start
_start:
    addi x1, x0, 10        # x1 = 0x0000000a (10)
    addi x2, x0, 20        # x2 = 0x00000014 (20)
    add  x3, x1, x2        # x3 = 0x0000001e (30)
    sub  x4, x2, x1        # x4 = 0x0000000a (10)
    xor  x5, x3, x4        # x5 = 0x00000014 (20)
    la   x6, tohost
    addi x7, x0, 1         # Exit code = 1 (PASS)
    sw   x7, 0(x6)         # Write tohost to stop Spike cleanly
1:  j    1b

.section .tohost, "aw", @progbits
.align 6
.globl tohost
tohost:   .dword 0
.globl fromhost
fromhost: .dword 0
