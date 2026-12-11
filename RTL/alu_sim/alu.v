
`timescale 1ns/1fs

// Standalone 32-bit ALU
// ADD and SUB implemented behaviorally.
// No external adder_unit dependency.

module alu (
    input      [3:0]  aluop,
    input      [31:0] opr_a,
    input      [31:0] opr_b,
    output reg [31:0] opr_res
);

    always @(*) begin

        // Default assignment to prevent latch inference
        opr_res = 32'b0;

        case (aluop)

            4'b0000: opr_res = opr_a + opr_b; 
            // ADD

            4'b0001: opr_res = opr_a - opr_b;
            // SUB

            4'b0010: opr_res = opr_a << opr_b[4:0];
            // SLL

            4'b0011: opr_res = ($signed(opr_a) < $signed(opr_b))
                                ? 32'd1 : 32'd0;
            // SLT - Signed comparison

            4'b0100: opr_res = ($unsigned(opr_a) < $unsigned(opr_b))
                                ? 32'd1 : 32'd0;
            // SLTU - Unsigned comparison

            4'b0101: opr_res = opr_a ^ opr_b;
            // XOR

            4'b0110: opr_res = opr_a >> opr_b[4:0];
            // SRL - Logical right shift

            4'b0111: opr_res = $signed(opr_a) >>> opr_b[4:0];
            // SRA - Arithmetic right shift

            4'b1000: opr_res = opr_a | opr_b;
            // OR

            4'b1001: opr_res = opr_a & opr_b;
            // AND

            4'b1010: opr_res = opr_b;
            // LUI - Pass operand B

            default: opr_res = 32'b0;
            // Invalid opcode

        endcase

    end

endmodule

