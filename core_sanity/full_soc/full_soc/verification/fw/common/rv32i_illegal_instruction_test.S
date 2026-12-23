
    .section .text
    .align 2

    .extern illegal_trap_count
    .extern illegal_bad_cause
    .extern illegal_bad_mtval
    .extern illegal_last_mepc

    .global rv32i_illegal_instruction_sequence
    .type rv32i_illegal_instruction_sequence, @function

rv32i_illegal_instruction_sequence:
    /* 01: R-type funct3=000 invalid funct7 */
    .word 0x023100B3
    /* 02: R-type funct3=001 invalid funct7 */
    .word 0x023110B3
    /* 03: R-type funct3=010 invalid funct7 */
    .word 0x023120B3
    /* 04: R-type funct3=011 invalid funct7 */
    .word 0x023130B3
    /* 05: R-type funct3=100 invalid funct7 */
    .word 0x023140B3
    /* 06: R-type funct3=101 invalid funct7 */
    .word 0x023150B3
    /* 07: R-type funct3=110 invalid funct7 */
    .word 0x023160B3
    /* 08: R-type funct3=111 invalid funct7 */
    .word 0x023170B3
    /* 09: SLLI invalid funct7 */
    .word 0x02111093
    /* 10: SRLI/SRAI invalid funct7 */
    .word 0x02115093
    /* 11: LOAD reserved funct3=011 */
    .word 0x00013083
    /* 12: STORE reserved funct3=011 */
    .word 0x00313023
    /* 13: BRANCH reserved funct3=010 */
    .word 0x00312263
    /* 14: JALR invalid funct3=001 */
    .word 0x000110E7
    /* 15: FENCE.I unsupported funct3=001 */
    .word 0x0000100F
    /* 16: Malformed ECALL */
    .word 0x00008073
    /* 17: Malformed EBREAK */
    .word 0x00108073
    /* 18: Malformed WFI */
    .word 0x10508073
    /* 19: Malformed MRET */
    .word 0x30208073
    /* 20: Unknown SYSTEM funct12 */
    .word 0x12300073
    /* 21: Reserved SYSTEM funct3=100 */
    .word 0x300040F3

    ret

    .size rv32i_illegal_instruction_sequence, \
          .-rv32i_illegal_instruction_sequence


    .align 2
    .global rv32i_illegal_instruction_trap_entry
    .type rv32i_illegal_instruction_trap_entry, @function

rv32i_illegal_instruction_trap_entry:
    /*
     * Every instruction in this sequence must produce:
     *   mcause = 2
     *   mtval  = complete faulting instruction
     */
    csrr    t0, mcause
    li      t1, 2
    beq     t0, t1, 1f

    la      t2, illegal_bad_cause
    li      t3, 1
    sw      t3, 0(t2)

1:
    csrr    t0, mtval
    csrr    t1, mepc

    la      t2, illegal_last_mepc
    sw      t1, 0(t2)

    /*
     * Program SRAM is data-readable, so compare mtval against
     * the actual 32-bit instruction stored at mepc.
     */
    lw      t3, 0(t1)
    xor     t4, t0, t3
    beq     t4, zero, 2f

    la      t2, illegal_bad_mtval
    sw      t4, 0(t2)

2:
    la      t2, illegal_trap_count
    lw      t3, 0(t2)
    addi    t3, t3, 1
    sw      t3, 0(t2)

    /*
     * RV32I has fixed 32-bit instructions, so skip four bytes.
     */
    addi    t1, t1, 4
    csrw    mepc, t1
    mret

    .size rv32i_illegal_instruction_trap_entry, \
          .-rv32i_illegal_instruction_trap_entry
