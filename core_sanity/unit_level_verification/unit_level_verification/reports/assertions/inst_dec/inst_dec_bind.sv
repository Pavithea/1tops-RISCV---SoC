`timescale 1ns/1fs

bind inst_dec inst_dec_assertions inst_dec_assertions_i (
    .inst   (inst),
    .rs1    (rs1),
    .rs2    (rs2),
    .rd     (rd),
    .opcode (opcode),
    .funct3 (funct3),
    .funct7 (funct7)
);
