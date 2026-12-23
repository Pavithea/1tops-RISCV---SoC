`timescale 1ns/1fs

bind pc pc_assertions pc_assertions_i (
    .clk    (clk),
    .rst    (rst),
    .en     (en),
    .pc_in  (pc_in),
    .pc_out (pc_out)
);
