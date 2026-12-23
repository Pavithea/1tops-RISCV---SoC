`timescale 1ns/1fs

bind reg_file reg_file_assertions reg_file_assertions_i (
    .clk      (clk),
    .rst      (rst),
    .rf_en    (rf_en),
    .rs1      (rs1),
    .rs2      (rs2),
    .rd       (rd),
    .wdata    (wdata),
    .rdata1   (rdata1),
    .rdata2   (rdata2),
    .reg_mem  (reg_mem)
);
