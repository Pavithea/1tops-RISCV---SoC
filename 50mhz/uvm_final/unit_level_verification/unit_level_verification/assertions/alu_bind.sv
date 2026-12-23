`timescale 1ns/1fs

bind alu alu_assertions alu_assertions_i (
    .aluop   (aluop),
    .opr_a   (opr_a),
    .opr_b   (opr_b),
    .opr_res (opr_res)
);
