`timescale 1ns/1fs

bind mux_4x1 mux_4x1_assertions mux_4x1_assertions_i (
    .in_0        (in_0),
    .in_1        (in_1),
    .in_2        (in_2),
    .in_3        (in_3),
    .select_line (select_line),
    .out         (out)
);
