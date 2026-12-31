`timescale 1ns/1fs
// 50 MHz timing-optimized ALU add/sub front-end.
// Let synthesis infer the implementation from the target SCL180 library.

module adder_unit (
    input  [31:0] a,
    input  [31:0] b,
    input         sub,
    output [31:0] result
);

    wire [31:0] b_mod;

    // sub = 0 : a + b
    // sub = 1 : a + ~b + 1 = a - b
    assign b_mod  = b ^ {32{sub}};
    assign result = a + b_mod + sub;

endmodule
