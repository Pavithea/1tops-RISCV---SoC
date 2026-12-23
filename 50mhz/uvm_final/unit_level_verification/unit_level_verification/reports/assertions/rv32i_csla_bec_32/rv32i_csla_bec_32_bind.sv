`timescale 1ns/1fs

bind rv32i_csla_bec_32_
    rv32i_csla_bec_32_assertions
    rv32i_csla_bec_32_assertions_i (
        .a    (a),
        .b    (b),
        .cin  (cin),
        .sum  (sum),
        .cout (cout)
    );
