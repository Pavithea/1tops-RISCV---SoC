// =============================================================================
// Module      : uart_tx_engine
// Description : Configurable UART transmit shifter. Pulls bytes from the
//               TX FIFO and serializes them per the current LCR settings
//               (word length, parity, stop bits) and BREAK control from MCR.
// =============================================================================
`timescale 1ns/1ps
module uart_tx_engine (
    input  wire       clk,
    input  wire       rst_n,

    input  wire       baud_tick_x16,

    // LCR fields
    input  wire [1:0] word_len,     // 00=5,01=6,10=7,11=8 data bits
    input  wire       stop_bits2,   // 0 = 1 stop bit, 1 = 2 stop bits
    input  wire       parity_en,
    input  wire       parity_even,  // 1 = even parity, 0 = odd parity
    input  wire       parity_stick, // stick parity (forces mark/space)
    input  wire       break_ctrl,   // force line low (break condition)

    // TX FIFO read interface
    input  wire [7:0] fifo_rd_data,
    input  wire        fifo_empty,
    output reg          fifo_rd_en,   // 1-cycle pulse to pop a byte

    output reg          tx_serial,
    output reg          tx_busy,       // shifting a frame right now
    output wire          tx_idle_line  // combined idle status (no frame, no break)
);

    localparam [2:0] ST_IDLE   = 3'd0,
                      ST_START  = 3'd1,
                      ST_DATA   = 3'd2,
                      ST_PARITY = 3'd3,
                      ST_STOP1  = 3'd4,
                      ST_STOP2  = 3'd5;

    reg [2:0] state;
    reg [2:0] next_state;
    reg [3:0] bit_idx;
    reg [7:0] shift_reg;
    reg [3:0] nbits_m1;     // (data bits - 1)
    reg       parity_bit;
    reg       line_out;     // pre-break-override serial output
    reg [3:0] period_cnt;   // local per-bit counter, 0..15, reset every new bit
    reg [3:0] period_cnt_next;

    always @(*) begin
        case (word_len)
            2'b00: nbits_m1 = 4'd4;  // 5 bits
            2'b01: nbits_m1 = 4'd5;  // 6 bits
            2'b10: nbits_m1 = 4'd6;  // 7 bits
            default: nbits_m1 = 4'd7; // 8 bits
        endcase
    end

    // parity computed over the active data bits only
    wire [7:0] mask = (8'hFF >> (4'd7 - nbits_m1));
    wire xor_parity = ^(shift_reg & mask);

    always @(*) begin
        if (parity_stick)
            parity_bit = parity_even ? 1'b0 : 1'b1;   // space : mark
        else
            parity_bit = parity_even ? xor_parity : ~xor_parity;
    end

    // ------------------------------------------------------------------------
    // UART TX FSM: combinational next-state logic.
    // ------------------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            ST_IDLE: begin
                if (!fifo_empty)
                    next_state = ST_START;
            end

            ST_START: begin
                if (baud_tick_x16 && (period_cnt == 4'd15))
                    next_state = ST_DATA;
            end

            ST_DATA: begin
                if (baud_tick_x16 &&
                    (period_cnt == 4'd15) &&
                    (bit_idx >= nbits_m1)) begin
                    if (parity_en)
                        next_state = ST_PARITY;
                    else
                        next_state = ST_STOP1;
                end
            end

            ST_PARITY: begin
                if (baud_tick_x16 && (period_cnt == 4'd15))
                    next_state = ST_STOP1;
            end

            ST_STOP1: begin
                if (baud_tick_x16 && (period_cnt == 4'd15)) begin
                    if (stop_bits2)
                        next_state = ST_STOP2;
                    else
                        next_state = ST_IDLE;
                end
            end

            ST_STOP2: begin
                if (baud_tick_x16 && (period_cnt == 4'd15))
                    next_state = ST_IDLE;
            end

            default: begin
                next_state = ST_IDLE;
            end
        endcase
    end

    // Dedicated sequential FSM state register (asynchronous active-low reset).
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= ST_IDLE;
        else
            state <= next_state;
    end

    // ------------------------------------------------------------------------
    // Period counter: combinational next-value logic.
    // ------------------------------------------------------------------------
    always @(*) begin
        period_cnt_next = period_cnt;

        case (state)
            ST_IDLE: begin
                if (!fifo_empty)
                    period_cnt_next = 4'd0;
            end

            ST_START, ST_DATA, ST_PARITY, ST_STOP1, ST_STOP2: begin
                if (baud_tick_x16) begin
                    if (period_cnt == 4'd15)
                        period_cnt_next = 4'd0;
                    else
                        period_cnt_next = period_cnt + 4'd1;
                end
            end

            default: begin
                period_cnt_next = period_cnt;
            end
        endcase
    end

    // Dedicated sequential period counter (asynchronous active-low reset).
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            period_cnt <= 4'd0;
        else
            period_cnt <= period_cnt_next;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bit_idx    <= 4'd0;
            shift_reg  <= 8'h00;
            line_out   <= 1'b1;
            tx_busy    <= 1'b0;
            fifo_rd_en <= 1'b0;
        end else begin
            fifo_rd_en <= 1'b0;

            case (state)
                // ---------------------------------------------------
                ST_IDLE: begin
                    line_out <= 1'b1;
                    tx_busy  <= 1'b0;
                    if (!fifo_empty) begin
                        fifo_rd_en <= 1'b1;
                        shift_reg  <= fifo_rd_data;
                        tx_busy    <= 1'b1;
                    end
                end

                // ---------------------------------------------------
                // Every bit period below is timed by a LOCAL counter
                // reset at frame start, so it is always a full 16 ticks
                // regardless of the free-running baud_tick_x16 phase --
                // this matters for back-to-back FIFO bytes with zero gap.
                // ---------------------------------------------------
                ST_START: begin
                    line_out <= 1'b0;
                    if (baud_tick_x16) begin
                        if (period_cnt == 4'd15) begin
                            bit_idx    <= 4'd0;
                        end else begin
                        end
                    end
                end

                // ---------------------------------------------------
                ST_DATA: begin
                    line_out <= shift_reg[bit_idx[2:0]];
                    if (baud_tick_x16) begin
                        if (period_cnt == 4'd15) begin
                            if (bit_idx >= nbits_m1) begin
                            end else begin
                                bit_idx <= bit_idx + 1'b1;
                            end
                        end else begin
                        end
                    end
                end

                // ---------------------------------------------------
                ST_PARITY: begin
                    line_out <= parity_bit;
                    if (baud_tick_x16) begin
                        if (period_cnt == 4'd15) begin
                        end else begin
                        end
                    end
                end

                // ---------------------------------------------------
                ST_STOP1: begin
                    line_out <= 1'b1;
                    if (baud_tick_x16) begin
                        if (period_cnt == 4'd15) begin
                        end else begin
                        end
                    end
                end

                // ---------------------------------------------------
                ST_STOP2: begin
                    line_out <= 1'b1;
                    if (baud_tick_x16) begin
                        if (period_cnt == 4'd15) begin
                        end else begin
                        end
                    end
                end

                default: begin
                    // State recovery is handled by next_state logic.
                end
            endcase
        end
    end

    // BREAK has priority over normal shifting and forces the line low
    always @(*) begin
        tx_serial = break_ctrl ? 1'b0 : line_out;
    end

    assign tx_idle_line = (state == ST_IDLE) && fifo_empty && !break_ctrl;

endmodule
