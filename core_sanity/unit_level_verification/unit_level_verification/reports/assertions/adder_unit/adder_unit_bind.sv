`timescale 1ns/1fs

bind adder_unit adder_unit_assertions adder_unit_assertions_i (
    .a      (a),
    .b      (b),
    .sub    (sub),
    .result (result)
);
