    .section .text.start
    .globl _start
    .type _start, @function

_start:
    /* Stack near the top of Data SRAM. */
    la      sp, _stack_top

    /*
     * Copy initialized .data from its Program-SRAM load address
     * to its Data-SRAM execution address.
     */
    la      t0, _sidata
    la      t1, _sdata
    la      t2, _edata

copy_data:
    bgeu    t1, t2, clear_bss
    lw      t3, 0(t0)
    sw      t3, 0(t1)
    addi    t0, t0, 4
    addi    t1, t1, 4
    jal     zero, copy_data

    /*
     * Clear the .bss section in Data SRAM.
     */
clear_bss:
    la      t0, _sbss
    la      t1, _ebss

clear_bss_loop:
    bgeu    t0, t1, call_main
    sw      zero, 0(t0)
    addi    t0, t0, 4
    jal     zero, clear_bss_loop

call_main:
    call    main

hang:
    jal     zero, hang

    .size _start, .-_start
