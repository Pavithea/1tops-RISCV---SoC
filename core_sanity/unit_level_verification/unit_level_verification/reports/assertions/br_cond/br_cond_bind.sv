`timescale 1ns/1fs

bind br_cond br_cond_assertions br_cond_assertions_i (
    .rdata1   (rdata1),
    .rdata2   (rdata2),
    .br_type  (br_type),
    .br_taken (br_taken)
);
