// =============================================================================
// Module      : uart_rx_engine
// Description : Configurable UART receive shifter, 16x oversampled with
//               mid-bit majority-vote sampling. Supports variable word
//               length, optional parity checking, 1/2 stop-bit framing
//               (only the first stop bit is sampled, matching common 16550
//               receiver behavior), and BREAK detection. Completed bytes
//               (plus per-byte error flags) are pushed into the RX FIFO.
// =============================================================================
`timescale 1ns/1ps
module uart_rx_engine (
    input  wire clk,
    input  wire rst_n,

    input  wire baud_tick_x16,
    input  wire rx_serial,

    // LCR fields
    input  wire [1:0] word_len,
    input  wire       stop_bits2,
    input  wire       parity_en,
    input  wire       parity_even,
    input  wire       parity_stick,

    // RX FIFO write interface
    output reg  [7:0] fifo_wr_data,
    output reg          fifo_wr_en,

    // Per-byte status pulses (coincide with fifo_wr_en)
    output reg          parity_error,
    output reg          framing_error,
    output reg          break_detect
);

    // Double-flop synchronizer
    (* async_reg = "true" *) reg rx_sync0;
    (* async_reg = "true" *) reg rx_sync1;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync0 <= 1'b1;
            rx_sync1 <= 1'b1;
        end else begin
            rx_sync0 <= rx_serial;
            rx_sync1 <= rx_sync0;
        end
    end

    localparam [2:0] ST_IDLE   = 3'd0,
                      ST_START  = 3'd1,
                      ST_DATA   = 3'd2,
                      ST_PARITY = 3'd3,
                      ST_STOP1  = 3'd4,
                      ST_STOP2  = 3'd5;

    reg [2:0] state;
    reg [3:0] sample_cnt;
    reg [3:0] bit_idx;
    reg [7:0] shift_reg;
    reg [1:0] vote_sum;
    reg [3:0] nbits_m1;
    reg       sampled_parity_bit;

    always @(*) begin
        case (word_len)
            2'b00: nbits_m1 = 4'd4;
            2'b01: nbits_m1 = 4'd5;
            2'b10: nbits_m1 = 4'd6;
            default: nbits_m1 = 4'd7;
        endcase
    end

    wire [7:0] mask        = (8'hFF >> (4'd7 - nbits_m1));
    wire       xor_parity  = ^(shift_reg & mask);
    wire       exp_parity  = parity_stick ? (parity_even ? 1'b0 : 1'b1)
                                            : (parity_even ? xor_parity : ~xor_parity);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state               <= ST_IDLE;
            sample_cnt          <= 4'd0;
            bit_idx             <= 4'd0;
            shift_reg           <= 8'h00;
            vote_sum            <= 2'd0;
            sampled_parity_bit  <= 1'b0;
            fifo_wr_data        <= 8'h00;
            fifo_wr_en          <= 1'b0;
            parity_error        <= 1'b0;
            framing_error       <= 1'b0;
            break_detect        <= 1'b0;
        end else begin
            fifo_wr_en    <= 1'b0;
            parity_error  <= 1'b0;
            framing_error <= 1'b0;
            break_detect  <= 1'b0;

            case (state)
                // ---------------------------------------------------
                ST_IDLE: begin
                    if (rx_sync1 == 1'b0) begin
                        sample_cnt <= 4'd0;
                        state      <= ST_START;
                    end
                end

                // ---------------------------------------------------
                // consume the FULL start-bit period; abort on mid-point
                // glitch (line back high before confirmation sample)
                // ---------------------------------------------------
                ST_START: begin
                    if (baud_tick_x16) begin
                        if (sample_cnt == 4'd7 && rx_sync1 == 1'b1) begin
                            state <= ST_IDLE;
                        end else if (sample_cnt == 4'd15) begin
                            sample_cnt <= 4'd0;
                            bit_idx    <= 4'd0;
                            vote_sum   <= 2'd0;
                            shift_reg  <= 8'h00;
                            state      <= ST_DATA;
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end
                end

                // ---------------------------------------------------
                ST_DATA: begin
                    if (baud_tick_x16) begin
                        if (sample_cnt == 4'd6 || sample_cnt == 4'd7 || sample_cnt == 4'd8)
                            vote_sum <= vote_sum + rx_sync1;

                        if (sample_cnt == 4'd15) begin
                            shift_reg[bit_idx[2:0]] <= (vote_sum >= 2'd2);
                            vote_sum   <= 2'd0;
                            sample_cnt <= 4'd0;
                            if (bit_idx == nbits_m1) begin
                                state <= parity_en ? ST_PARITY : ST_STOP1;
                            end else begin
                                bit_idx <= bit_idx + 1'b1;
                            end
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end
                end

                // ---------------------------------------------------
                ST_PARITY: begin
                    if (baud_tick_x16) begin
                        if (sample_cnt == 4'd6 || sample_cnt == 4'd7 || sample_cnt == 4'd8)
                            vote_sum <= vote_sum + rx_sync1;

                        if (sample_cnt == 4'd15) begin
                            sampled_parity_bit <= (vote_sum >= 2'd2);
                            vote_sum   <= 2'd0;
                            sample_cnt <= 4'd0;
                            state      <= ST_STOP1;
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end
                end

                // ---------------------------------------------------
                // sample stop bit at its center; deliver byte + flags
                // ---------------------------------------------------
         ST_STOP1: begin
    if (baud_tick_x16) begin
        if (sample_cnt == 4'd7) begin
            fifo_wr_data <= shift_reg & mask;
            fifo_wr_en   <= 1'b1;
            if (parity_en && (sampled_parity_bit != exp_parity))
                parity_error <= 1'b1;
            if (rx_sync1 != 1'b1) begin
                framing_error <= 1'b1;
                if ((shift_reg & mask) == 8'h00 &&
                    (!parity_en || sampled_parity_bit == 1'b0))
                    break_detect <= 1'b1;
            end
        end
        if (sample_cnt == 4'd15) begin
            sample_cnt <= 4'd0;
            state <= stop_bits2 ? ST_STOP2 : ST_IDLE;
        end else begin
            sample_cnt <= sample_cnt + 1'b1;
        end
    end
end

                // ---------------------------------------------------
                // second stop bit: timing-only, not sampled for errors
                // ---------------------------------------------------
                ST_STOP2: begin
                    if (baud_tick_x16) begin
                        if (sample_cnt == 4'd15) begin
                            sample_cnt <= 4'd0;
                            state      <= ST_IDLE;
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
