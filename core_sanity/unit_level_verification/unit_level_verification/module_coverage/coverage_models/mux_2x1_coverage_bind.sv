`timescale 1ns/1fs

bind mux_2x1 mux_2x1_coverage mux_2x1_coverage_i (
    .in_0        (in_0),
    .in_1        (in_1),
    .select_line (select_line),
    .out         (out)
);
