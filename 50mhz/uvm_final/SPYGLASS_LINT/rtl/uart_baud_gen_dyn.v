// =============================================================================
// Module      : uart_baud_gen_dyn
// Description : Baud-rate generator with a runtime-programmable 16-bit
//               divisor (matches the 16550 DLL/DLM latch pair):
//                   baud_rate = CLK_FREQ_HZ / (16 * divisor)
//               divisor == 0 is treated as 1 to avoid a div-by-zero lockup.
// =============================================================================
`timescale 1ns/1ps
module uart_baud_gen_dyn (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [15:0] divisor,       // DLM:DLL, 16-bit divisor latch value

    output reg          baud_tick_x16, // 1-cycle pulse at 16x baud rate
    output reg          baud_tick_x1   // 1-cycle pulse at 1x  baud rate
);

    wire [15:0] eff_divisor = (divisor == 16'd0) ? 16'd1 : divisor;

    reg [15:0] div_cnt;
    reg [3:0]  x16_cnt;
    reg [3:0]  x16_cnt_next;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            div_cnt       <= 16'd0;
            baud_tick_x16 <= 1'b0;
        end else begin
            if (div_cnt >= eff_divisor - 1'b1) begin
                div_cnt       <= 16'd0;
                baud_tick_x16 <= 1'b1;
            end else begin
                div_cnt       <= div_cnt + 1'b1;
                baud_tick_x16 <= 1'b0;
            end
        end
    end

    // ------------------------------------------------------------------------
    // 16x baud pulse counter: combinational next-value logic.
    // Hold the count when baud_tick_x16 is low; wrap after count 15.
    // ------------------------------------------------------------------------
    always @(*) begin
        x16_cnt_next = x16_cnt;

        if (baud_tick_x16) begin
            if (x16_cnt == 4'd15)
                x16_cnt_next = 4'd0;
            else
                x16_cnt_next = x16_cnt + 4'd1;
        end
    end

    // ------------------------------------------------------------------------
    // Dedicated sequential 16x baud pulse counter.
    // Preserve asynchronous active-low reset.
    // ------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            x16_cnt <= 4'd0;
        else
            x16_cnt <= x16_cnt_next;
    end

    // Generate the 1x baud pulse on every sixteenth 16x pulse.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_tick_x1 <= 1'b0;
        end else begin
            baud_tick_x1 <= 1'b0;
            if (baud_tick_x16 && (x16_cnt == 4'd15))
                baud_tick_x1 <= 1'b1;
        end
    end

endmodule
