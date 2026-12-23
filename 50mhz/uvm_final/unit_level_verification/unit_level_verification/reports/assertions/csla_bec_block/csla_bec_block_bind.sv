`timescale 1ns/1fs

bind csla_bec_block
    csla_bec_block_assertions
    csla_bec_block_assertions_i (
        .a    (a),
        .b    (b),
        .cin  (cin),
        .sum  (sum),
        .cout (cout)
    );
