`timescale 1ns/1fs
// Program Counter  (XLEN = 32)
module pc (
    input             clk,
    input             rst,
    input             en,
    input      [31:0] pc_in,
    output reg [31:0] pc_out
);
    // Asynchronous active-high reset, aligned with the SoC reset usage.
    always @(posedge clk or posedge rst) begin
        if (rst)       pc_out <= 32'b0;
        else if (en)   pc_out <= pc_in;
    end
endmodule
