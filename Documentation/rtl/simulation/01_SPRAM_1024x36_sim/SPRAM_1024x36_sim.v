`timescale 1ns/1fs

// Simulation-only behavioral replacement for the foundry SPRAM_1024x36 macro.
// The production collar drives CE with the normal SoC clock, so this model
// samples commands on the SoC clock's rising edge. Memory defaults to X to
// model unspecified silicon power-up state. Define SRAM_SIM_ZERO_INIT only for
// legacy tests that explicitly require zero initialization.
module SPRAM_1024x36 (
    input      [ 9:0] A,
    input             CE,
    input             WEB,
    input             OEB,
    input             CSB,
    input      [35:0] I,
    output reg [35:0] O
);
    reg [35:0] mem [0:1023];
    integer i;

    initial begin
        O = 36'h0;
        for (i = 0; i < 1024; i = i + 1) begin
`ifdef SRAM_SIM_ZERO_INIT
            mem[i] = 36'h0;
`else
            mem[i] = 36'hx;
`endif
        end
    end

    always @(posedge CE) begin
        if (!CSB) begin
            if (!WEB)
                mem[A] <= I;
            else if (!OEB)
                O <= mem[A];
        end
    end
endmodule
