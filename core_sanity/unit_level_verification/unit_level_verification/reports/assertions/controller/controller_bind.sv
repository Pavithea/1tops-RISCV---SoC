`timescale 1ns/1fs

bind controller controller_assertions controller_assertions_i (
    .opcode        (opcode),
    .funct3        (funct3),
    .funct7        (funct7),
    .funct12       (funct12),
    .rs1           (rs1),
    .rd            (rd),
    .br_taken      (br_taken),

    .aluop         (aluop),
    .rf_en         (rf_en),
    .sel_a         (sel_a),
    .sel_b         (sel_b),
    .rd_en         (rd_en),
    .wr_en         (wr_en),
    .wb_sel        (wb_sel),
    .mem_acc_mode  (mem_acc_mode),
    .br_type       (br_type),
    .br_take       (br_take),
    .csr_rd        (csr_rd),
    .csr_wr        (csr_wr),
    .is_mret       (is_mret),
    .is_ecall      (is_ecall),
    .is_ebreak     (is_ebreak),
    .illegal_inst  (illegal_inst)
);
