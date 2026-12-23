    .section .text
    .align 2
    .globl axi_error_trap_entry
    .type axi_error_trap_entry, @function

axi_error_trap_entry:
    /*
     * Preserve the interrupted program context.
     */
    addi    sp, sp, -128

    sw      ra,   0(sp)
    sw      gp,   4(sp)
    sw      tp,   8(sp)
    sw      t0,  12(sp)
    sw      t1,  16(sp)
    sw      t2,  20(sp)
    sw      s0,  24(sp)
    sw      s1,  28(sp)
    sw      a0,  32(sp)
    sw      a1,  36(sp)
    sw      a2,  40(sp)
    sw      a3,  44(sp)
    sw      a4,  48(sp)
    sw      a5,  52(sp)
    sw      a6,  56(sp)
    sw      a7,  60(sp)
    sw      s2,  64(sp)
    sw      s3,  68(sp)
    sw      s4,  72(sp)
    sw      s5,  76(sp)
    sw      s6,  80(sp)
    sw      s7,  84(sp)
    sw      s8,  88(sp)
    sw      s9,  92(sp)
    sw      s10, 96(sp)
    sw      s11,100(sp)
    sw      t3, 104(sp)
    sw      t4, 108(sp)
    sw      t5, 112(sp)
    sw      t6, 116(sp)

    /*
     * Read the current trap-log index.
     */
    la      t0, axi_error_trap_count
    lw      t1, 0(t0)

    /*
     * Only three faults are expected.
     * Ignore additional logging if the index is already three.
     */
    addi    t2, zero, 3
    bgeu    t1, t2, 1f

    /*
     * Convert the array index into a byte offset.
     */
    slli    t2, t1, 2

    /*
     * Save mcause[index].
     */
    csrr    t3, mcause
    la      t4, axi_error_mcause_log
    add     t4, t4, t2
    sw      t3, 0(t4)

    /*
     * Save mtval[index].
     */
    csrr    t3, mtval
    la      t4, axi_error_mtval_log
    add     t4, t4, t2
    sw      t3, 0(t4)

    /*
     * Save mepc[index].
     */
    csrr    t3, mepc
    la      t4, axi_error_mepc_log
    add     t4, t4, t2
    sw      t3, 0(t4)

    /*
     * Increment the completed-trap count.
     */
    addi    t1, t1, 1
    sw      t1, 0(t0)

1:
    /*
     * Skip the faulting 32-bit load/store instruction.
     */
    csrr    t0, mepc
    addi    t0, t0, 4
    csrw    mepc, t0

    /*
     * Restore the interrupted program context.
     */
    lw      ra,   0(sp)
    lw      gp,   4(sp)
    lw      tp,   8(sp)
    lw      t0,  12(sp)
    lw      t1,  16(sp)
    lw      t2,  20(sp)
    lw      s0,  24(sp)
    lw      s1,  28(sp)
    lw      a0,  32(sp)
    lw      a1,  36(sp)
    lw      a2,  40(sp)
    lw      a3,  44(sp)
    lw      a4,  48(sp)
    lw      a5,  52(sp)
    lw      a6,  56(sp)
    lw      a7,  60(sp)
    lw      s2,  64(sp)
    lw      s3,  68(sp)
    lw      s4,  72(sp)
    lw      s5,  76(sp)
    lw      s6,  80(sp)
    lw      s7,  84(sp)
    lw      s8,  88(sp)
    lw      s9,  92(sp)
    lw      s10, 96(sp)
    lw      s11,100(sp)
    lw      t3, 104(sp)
    lw      t4, 108(sp)
    lw      t5, 112(sp)
    lw      t6, 116(sp)

    addi    sp, sp, 128
    mret

    .size axi_error_trap_entry, .-axi_error_trap_entry
