
    .section .text
    .align 2

    .extern legal_test_mem
    .extern legal_ebreak_seen
    .extern legal_unexpected_trap

    .macro CHECK_EQ reg, value, code
        li      t6, \value
        beq     \reg, t6, .Lcheck_ok\@
        li      a0, \code
        ret
.Lcheck_ok\@:
    .endm

    .global rv32i_legal_instruction_test
    .type rv32i_legal_instruction_test, @function

rv32i_legal_instruction_test:
    /*
     * R-type ALU instructions.
     */
    li      t0, 10
    li      t1, 3
    sub     t2, t0, t1
    CHECK_EQ t2, 7, 0x01

    li      t0, 1
    li      t1, 4
    sll     t2, t0, t1
    CHECK_EQ t2, 16, 0x02

    li      t0, -1
    li      t1, 1
    slt     t2, t0, t1
    CHECK_EQ t2, 1, 0x03

    li      t0, 1
    li      t1, 2
    sltu    t2, t0, t1
    CHECK_EQ t2, 1, 0x04

    li      t0, 0x55
    li      t1, 0x0f
    xor     t2, t0, t1
    CHECK_EQ t2, 0x5a, 0x05

    li      t0, 0x80
    li      t1, 3
    srl     t2, t0, t1
    CHECK_EQ t2, 0x10, 0x06

    li      t0, -16
    li      t1, 2
    sra     t2, t0, t1
    CHECK_EQ t2, -4, 0x07

    li      t0, 0x50
    li      t1, 0x0f
    or      t2, t0, t1
    CHECK_EQ t2, 0x5f, 0x08

    li      t0, 0x5a
    li      t1, 0x0f
    and     t2, t0, t1
    CHECK_EQ t2, 0x0a, 0x09

    /*
     * I-type ALU instructions.
     */
    li      t0, -1
    slti    t2, t0, 0
    CHECK_EQ t2, 1, 0x0a

    li      t0, 1
    sltiu   t2, t0, 2
    CHECK_EQ t2, 1, 0x0b

    li      t0, 0x55
    xori    t2, t0, 0x0f
    CHECK_EQ t2, 0x5a, 0x0c

    li      t0, 0x50
    ori     t2, t0, 0x0f
    CHECK_EQ t2, 0x5f, 0x0d

    li      t0, 0x5a
    andi    t2, t0, 0x0f
    CHECK_EQ t2, 0x0a, 0x0e

    li      t0, 1
    slli    t2, t0, 5
    CHECK_EQ t2, 32, 0x0f

    li      t0, 0x80
    srli    t2, t0, 3
    CHECK_EQ t2, 0x10, 0x10

    li      t0, -16
    srai    t2, t0, 2
    CHECK_EQ t2, -4, 0x11

    /*
     * Byte, halfword and word memory operations.
     */
    la      t0, legal_test_mem

    li      t1, 0x80
    sb      t1, 0(t0)
    lb      t2, 0(t0)
    CHECK_EQ t2, -128, 0x12
    lbu     t2, 0(t0)
    CHECK_EQ t2, 0x80, 0x13

    li      t1, 0x8001
    sh      t1, 0(t0)
    lh      t2, 0(t0)
    CHECK_EQ t2, -32767, 0x14
    lhu     t2, 0(t0)
    CHECK_EQ t2, 0x8001, 0x15

    li      t1, 0x12345678
    sw      t1, 0(t0)
    lw      t2, 0(t0)
    CHECK_EQ t2, 0x12345678, 0x16

    /*
     * All six legal RV32I branch encodings.
     */
    li      t0, 5
    li      t1, 5
    beq     t0, t1, .Lbeq_ok
    li      a0, 0x17
    ret
.Lbeq_ok:

    bne     t0, zero, .Lbne_ok
    li      a0, 0x18
    ret
.Lbne_ok:

    li      t0, -1
    li      t1, 1
    blt     t0, t1, .Lblt_ok
    li      a0, 0x19
    ret
.Lblt_ok:

    bge     t1, t0, .Lbge_ok
    li      a0, 0x1a
    ret
.Lbge_ok:

    li      t0, 1
    li      t1, -1
    bltu    t0, t1, .Lbltu_ok
    li      a0, 0x1b
    ret
.Lbltu_ok:

    bgeu    t1, t0, .Lbgeu_ok
    li      a0, 0x1c
    ret
.Lbgeu_ok:

    /*
     * Legal FENCE operation.
     */
    fence   rw, rw

    /*
     * Exercise all six Zicsr instruction forms using mstatus.
     */
    csrrw   t0, mstatus, zero
    csrrs   t1, mstatus, zero
    CHECK_EQ t1, 0x1800, 0x1d

    csrrc   t2, mstatus, zero
    CHECK_EQ t2, 0x1800, 0x1e

    csrrwi  t3, mstatus, 0
    CHECK_EQ t3, 0x1800, 0x1f

    csrrsi  t4, mstatus, 8
    CHECK_EQ t4, 0x1800, 0x20

    csrrci  t5, mstatus, 8
    CHECK_EQ t5, 0x1808, 0x21

    csrrw   zero, mstatus, t0

    /*
     * This implementation treats WFI as a legal NOP.
     */
    wfi

    /*
     * The trap handler records this legal breakpoint and skips it.
     */
    ebreak

    li      a0, 0
    ret

    .size rv32i_legal_instruction_test, .-rv32i_legal_instruction_test


    .align 2
    .global rv32i_legal_instruction_trap_entry
    .type rv32i_legal_instruction_trap_entry, @function

rv32i_legal_instruction_trap_entry:
    csrr    t0, mcause
    li      t1, 3
    bne     t0, t1, .Lunexpected_trap

    la      t0, legal_ebreak_seen
    li      t1, 1
    sw      t1, 0(t0)
    j       .Ladvance_mepc

.Lunexpected_trap:
    la      t1, legal_unexpected_trap
    sw      t0, 0(t1)

.Ladvance_mepc:
    csrr    t0, mepc
    addi    t0, t0, 4
    csrw    mepc, t0
    mret

    .size rv32i_legal_instruction_trap_entry, .-rv32i_legal_instruction_trap_entry
