`timescale 1ns/1fs

// ============================================================================
// Module : apb_uart_soc_wrapper
// Purpose:
//   Adapts the teammate uart16550_apb block to the common APB4 interface used
//   by this RV32I SoC. The teammate UART RTL remains unmodified.
//
// Address window:
//   Decoder selects this wrapper for 0x1000_3000 - 0x1000_3FFF.
//   uart16550_apb receives PADDR[7:0] as its local register offset.
//
// Notes:
//   - SoC reset is active high; the UART core reset is active low.
//   - UART registers occupy byte lane 0 of word-aligned 32-bit APB words.
//   - Writes without PSTRB[0] are rejected with PSLVERR and do not reach the
//     teammate UART block.
//   - Optional modem pins are tied inactive because the current chip top only
//     exposes uart_rx and uart_tx.
// ============================================================================

module apb_uart_soc_wrapper #(
    parameter [31:0] BASE_ADDR = 32'h1000_3000
)(
    input             clk,
    input             rst,

    input             PSEL,
    input             PENABLE,
    input             PWRITE,
    input      [31:0] PADDR,
    input      [31:0] PWDATA,
    input      [ 3:0] PSTRB,
    output     [31:0] PRDATA,
    output            PREADY,
    output            PSLVERR,

    input             uart_rx,
    output            uart_tx,
    output            uart_irq
);

    localparam [31:0] APB_SIZE = 32'h0000_1000;

    wire [31:0] addr_offset;
    wire        addr_in_range;
    wire        valid_offset;
    wire        write_lane_error;
    wire        wrapper_access_error;
    wire uart_core_psel;
    wire [31:0] uart_core_prdata;
    wire uart_core_pready;
    wire uart_core_pslverr;

    wire unused_rts_n;
    wire unused_dtr_n;
    wire unused_out1_n;
    wire unused_out2_n;

    assign addr_offset  = PADDR - BASE_ADDR;
    assign addr_in_range = (PADDR >= BASE_ADDR) &&
                           (PADDR < (BASE_ADDR + APB_SIZE));

    // The UART implements eight word-aligned registers at offsets 0x00..0x1C.
    // Compare the complete offset so BASE+0x100 cannot alias offset 0x00.
    assign valid_offset = (addr_offset == 32'h0000_0000) ||
                          (addr_offset == 32'h0000_0004) ||
                          (addr_offset == 32'h0000_0008) ||
                          (addr_offset == 32'h0000_000C) ||
                          (addr_offset == 32'h0000_0010) ||
                          (addr_offset == 32'h0000_0014) ||
                          (addr_offset == 32'h0000_0018) ||
                          (addr_offset == 32'h0000_001C);

    // Every implemented UART register lives in PWDATA[7:0].
    assign write_lane_error   = PWRITE && !PSTRB[0];
    assign wrapper_access_error = !addr_in_range || !valid_offset ||
                                  write_lane_error;
    assign uart_core_psel = PSEL && !wrapper_access_error;

    assign PRDATA = wrapper_access_error ? 32'h0000_0000 :
                                             uart_core_prdata;
    assign PREADY = (PSEL && PENABLE && wrapper_access_error) ? 1'b1 :
                                                                 uart_core_pready;
    assign PSLVERR = (PSEL && PENABLE && wrapper_access_error) ? 1'b1 :
                                                                  uart_core_pslverr;

    uart16550_apb #(
        .ADDR_WIDTH (8),
        .FIFO_DEPTH (16)
    ) uart16550_apb_i (
        .PCLK        (clk),
        .PRESETn     (~rst),
        .PSEL        (uart_core_psel),
        .PENABLE     (PENABLE),
        .PWRITE      (PWRITE),
        .PADDR       (addr_offset[7:0]),
        .PWDATA      (PWDATA),
        .PRDATA      (uart_core_prdata),
        .PREADY      (uart_core_pready),
        .PSLVERR     (uart_core_pslverr),
        .uart_txd    (uart_tx),
        .uart_rxd    (uart_rx),
        .uart_rts_n  (unused_rts_n),
        .uart_dtr_n  (unused_dtr_n),
        .uart_out1_n (unused_out1_n),
        .uart_out2_n (unused_out2_n),
        .uart_cts_n  (1'b1),
        .uart_dsr_n  (1'b1),
        .uart_ri_n   (1'b1),
        .uart_dcd_n  (1'b1),
        .uart_irq    (uart_irq)
    );

endmodule
