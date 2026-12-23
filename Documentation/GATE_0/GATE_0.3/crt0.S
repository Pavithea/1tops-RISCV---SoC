.section .text.init
.globl _start
_start:
    la sp, _stack_top
    call main
    li t0, 1
    la t1, tohost
    sw t0, 0(t1)
1:  j 1b

.section .tohost,"aw",@progbits
.align 6
.globl tohost
tohost: .dword 0
.align 6
.globl fromhost
fromhost: .dword 0
