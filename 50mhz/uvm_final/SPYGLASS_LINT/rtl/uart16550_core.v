// =============================================================================
// Module      : uart16550_core
// Description : Core datapath for a 16550-compatible UART: programmable
//               baud generator, TX FIFO + configurable transmitter,
//               RX FIFO + configurable receiver, and internal loopback
//               (MCR bit 4) support. No bus logic here - the register file
//               and interrupt priority encoding live in uart16550_apb.
// =============================================================================
`timescale 1ns/1ps
module uart16550_core #(
    parameter integer FIFO_DEPTH = 16
) (
    input  wire        clk,
    input  wire        rst_n,

    // ---------------- baud divisor (DLL/DLM) ----------------
    input  wire [15:0] divisor,

    // ---------------- LCR fields ----------------
    input  wire [1:0]  word_len,
    input  wire        stop_bits2,
    input  wire        parity_en,
    input  wire        parity_even,
    input  wire        parity_stick,
    input  wire        break_ctrl,

    // ---------------- MCR ----------------
    input  wire        loopback_en,

    // ---------------- FCR ----------------
    input  wire        tx_fifo_reset,   // pulse
    input  wire        rx_fifo_reset,   // pulse
    input  wire [4:0]  rx_trigger_level,

    // ---------------- TX push (THR write) ----------------
    input  wire [7:0]  tx_wr_data,
    input  wire        tx_wr_en,
    output wire         tx_fifo_full,
    output wire         tx_fifo_empty,
    output wire [4:0]   tx_fifo_count,
    output wire         tx_idle_line,   // TEMT: shifter idle AND fifo empty

    // ---------------- RX pop (RBR read) ----------------
    output wire [7:0]  rx_rd_data,
    input  wire        rx_rd_en,
    output wire         rx_fifo_full,
    output wire         rx_fifo_empty,
    output wire [4:0]   rx_fifo_count,
    output wire         rx_at_trigger,

    // ---------------- per-byte RX error pulses (tag the byte just pushed) ----------------
    output wire         rx_parity_error,
    output wire         rx_framing_error,
    output wire         rx_break_detect,
    output wire         rx_overrun_error,  // fifo was full when a new byte completed

    // ---------------- serial pins ----------------
    output wire         uart_txd,
    input  wire         uart_rxd
);

    wire baud_tick_x16, baud_tick_x1;

    uart_baud_gen_dyn u_baud (
        .clk           (clk),
        .rst_n         (rst_n),
        .divisor       (divisor),
        .baud_tick_x16 (baud_tick_x16),
        .baud_tick_x1  (baud_tick_x1)
    );

    // -----------------------------------------------------------------
    // TX path: tx_fifo -> uart_tx_engine -> uart_txd
    // -----------------------------------------------------------------
    wire [7:0] tx_fifo_rd_data;
    wire       tx_fifo_rd_en;
    wire       tx_serial_internal;

    // Connected status outputs retained for complete submodule port mapping.
    // TX trigger level is 1, so this status is equivalent to !tx_fifo_empty.
    wire       tx_fifo_at_trigger_unused;
    wire       tx_engine_busy_unused;

    sync_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH)) u_tx_fifo (
        .clk            (clk),
        .rst_n          (rst_n),
        .flush          (tx_fifo_reset),
        .wr_en          (tx_wr_en),
        .wr_data        (tx_wr_data),
        .full           (tx_fifo_full),
        .rd_en          (tx_fifo_rd_en),
        .rd_data        (tx_fifo_rd_data),
        .empty          (tx_fifo_empty),
        .trigger_level  (5'd1),
        .at_or_above_trigger (tx_fifo_at_trigger_unused),
        .count          (tx_fifo_count)
    );

    uart_tx_engine u_tx_engine (
        .clk           (clk),
        .rst_n         (rst_n),
        .baud_tick_x16 (baud_tick_x16),
        .word_len      (word_len),
        .stop_bits2    (stop_bits2),
        .parity_en     (parity_en),
        .parity_even   (parity_even),
        .parity_stick  (parity_stick),
        .break_ctrl    (break_ctrl),
        .fifo_rd_data  (tx_fifo_rd_data),
        .fifo_empty    (tx_fifo_empty),
        .fifo_rd_en    (tx_fifo_rd_en),
        .tx_serial     (tx_serial_internal),
        .tx_busy       (tx_engine_busy_unused),
        .tx_idle_line  (tx_idle_line)
    );

    // In loopback mode the external pin is held idle (mark) and the
    // internal serial data is looped straight into the receiver.
    assign uart_txd = loopback_en ? 1'b1 : tx_serial_internal;

    wire rx_serial_mux = loopback_en ? tx_serial_internal : uart_rxd;

    // -----------------------------------------------------------------
    // RX path: uart_rx_engine -> rx_fifo -> rx_rd_data
    // -----------------------------------------------------------------
    wire [7:0] rx_fifo_wr_data;
    wire       rx_fifo_wr_en;

    uart_rx_engine u_rx_engine (
        .clk            (clk),
        .rst_n          (rst_n),
        .baud_tick_x16  (baud_tick_x16),
        .rx_serial      (rx_serial_mux),
        .word_len       (word_len),
        .stop_bits2     (stop_bits2),
        .parity_en      (parity_en),
        .parity_even    (parity_even),
        .parity_stick   (parity_stick),
        .fifo_wr_data   (rx_fifo_wr_data),
        .fifo_wr_en     (rx_fifo_wr_en),
        .parity_error   (rx_parity_error),
        .framing_error  (rx_framing_error),
        .break_detect   (rx_break_detect)
    );

    assign rx_overrun_error = rx_fifo_wr_en & rx_fifo_full;

    sync_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH)) u_rx_fifo (
        .clk            (clk),
        .rst_n          (rst_n),
        .flush          (rx_fifo_reset),
        .wr_en          (rx_fifo_wr_en & !rx_fifo_full),
        .wr_data        (rx_fifo_wr_data),
        .full           (rx_fifo_full),
        .rd_en          (rx_rd_en),
        .rd_data        (rx_rd_data),
        .empty          (rx_fifo_empty),
        .trigger_level  (rx_trigger_level),
        .at_or_above_trigger (rx_at_trigger),
        .count          (rx_fifo_count)
    );

endmodule
