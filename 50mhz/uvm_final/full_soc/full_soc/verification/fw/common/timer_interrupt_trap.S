    .section .text
    .align 2
    .globl timer_irq_trap_entry
    .type timer_irq_trap_entry, @function

timer_irq_trap_entry:
    /*
     * Preserve the interrupted firmware context.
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
     * Record mcause.
     * Expected machine timer interrupt cause: 0x80000007.
     */
    csrr    t1, mcause
    la      t0, timer_irq_mcause
    sw      t1, 0(t0)

    /*
     * Mark that the timer interrupt handler was entered.
     */
    la      t0, timer_irq_seen
    addi    t1, zero, 1
    sw      t1, 0(t0)

    /*
     * Move MTIMECMP to 0xFFFFFFFF_FFFFFFFF.
     *
     * CLINT base          = 0x10005000
     * MTIMECMP low        = base + 0x08
     * MTIMECMP high       = base + 0x0C
     */
    lui     t0, 0x10005
    addi    t1, zero, -1

    /*
     * Write high first so the timer interrupt deasserts immediately,
     * then write both halves to the final far-future value.
     */
    sw      t1, 12(t0)
    sw      t1,  8(t0)
    sw      t1, 12(t0)

    /*
     * Restore the interrupted firmware context.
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

    /*
     * Return to the address stored in mepc.
     */
    mret

    .size timer_irq_trap_entry, .-timer_irq_trap_entry
