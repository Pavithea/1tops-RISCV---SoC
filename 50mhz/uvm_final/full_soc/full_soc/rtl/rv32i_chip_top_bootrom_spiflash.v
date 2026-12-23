`timescale 1ns/1fs

// ============================================================================
// Module : rv32i_chip_top_bootrom_spiflash
// Purpose:
//   Production logical top before foundry pad-ring and JTAG integration.
//
// Safe asynchronous external-reset behavior is enforced at this boundary:
//   SPI chip selects high, SCLK/MOSI low, UART TX high, GPIO OE/output low.
// ============================================================================
module rv32i_chip_top_bootrom_spiflash #(
    parameter integer SYS_CLK_HZ            = 25_000_000,
    parameter [15:0] FLASH_CLK_DIV           = 16'd1,
    parameter integer BOOT_TIMEOUT_MS        = 100,
    parameter [31:0] BOOT_TIMEOUT_CYCLES     =
        (SYS_CLK_HZ / 1000) * BOOT_TIMEOUT_MS
)(
    input             clk_pad,
    input             rst_n_pad,

    output            spi_flash_sclk_pad,
    output            spi_flash_mosi_pad,
    input             spi_flash_miso_pad,
    output            spi_flash_cs_n_pad,
    output            spi_peripheral_cs_n_pad,

    input      [31:0] gpio_in_pad,
    output     [31:0] gpio_out_pad,
    output     [31:0] gpio_oe_pad,

    input             uart0_rx_pad,
    output            uart0_tx_pad,
    input             uart1_rx_pad,
    output            uart1_tx_pad
);
    wire soc_spi_sclk;
    wire soc_spi_mosi;
    wire soc_flash_cs_n;
    wire soc_peripheral_cs_n;
    wire [31:0] soc_gpio_out;
    wire [31:0] soc_gpio_oe;
    wire soc_uart0_tx;
    wire soc_uart1_tx;
    wire soc_cpu_reset;

    // These assignments guarantee safe values immediately when the external
    // reset pin is asserted, even before any clock edge reaches synchronous RTL.
    assign spi_flash_sclk_pad      = rst_n_pad ? soc_spi_sclk          : 1'b0;
    assign spi_flash_mosi_pad      = rst_n_pad ? soc_spi_mosi          : 1'b0;
    assign spi_flash_cs_n_pad      = rst_n_pad ? soc_flash_cs_n        : 1'b1;
    assign spi_peripheral_cs_n_pad = rst_n_pad ? soc_peripheral_cs_n   : 1'b1;
    // CPU/system reset remains asserted through reset synchronization and
    // SPI boot. Keeping normal peripheral outputs gated until it clears
    // prevents unknown values if external reset is released before a clock.
    assign gpio_out_pad = (!rst_n_pad || soc_cpu_reset) ? 32'd0 : soc_gpio_out;
    assign gpio_oe_pad  = (!rst_n_pad || soc_cpu_reset) ? 32'd0 : soc_gpio_oe;
    assign uart0_tx_pad = (!rst_n_pad || soc_cpu_reset) ? 1'b1  : soc_uart0_tx;
    assign uart1_tx_pad = (!rst_n_pad || soc_cpu_reset) ? 1'b1  : soc_uart1_tx;

    rv32i_soc_top_bootrom_spiflash #(
        .SYS_CLK_HZ(SYS_CLK_HZ),
        .FLASH_CLK_DIV(FLASH_CLK_DIV),
        .BOOT_TIMEOUT_MS(BOOT_TIMEOUT_MS),
        .BOOT_TIMEOUT_CYCLES(BOOT_TIMEOUT_CYCLES)
    ) soc_i (
        .clk(clk_pad),
        .rst_n(rst_n_pad),
        .spi_flash_sclk(soc_spi_sclk),
        .spi_flash_mosi(soc_spi_mosi),
        .spi_flash_miso(spi_flash_miso_pad),
        .spi_flash_cs_n(soc_flash_cs_n),
        .spi_peripheral_cs_n(soc_peripheral_cs_n),
        .gpio_in(gpio_in_pad),
        .gpio_out(soc_gpio_out),
        .gpio_oe(soc_gpio_oe),
        .uart0_rx(uart0_rx_pad),
        .uart0_tx(soc_uart0_tx),
        .uart1_rx(uart1_rx_pad),
        .uart1_tx(soc_uart1_tx),

        .debug_out(), .pc_debug(), .inst_debug(), .rf_we(), .rf_waddr(),
        .rf_wdata(), .mem_we(), .mem_re(), .mem_addr(), .mem_wdata(),
        .mem_rdata(), .br_taken_dbg(), .trap_taken(), .epc_debug(),
        .timer_irq_dbg(), .loader_done(), .loader_error(),
        .loader_error_code(), .loader_busy(), .loader_words_loaded(),
        .cpu_rst_dbg(soc_cpu_reset)
    );
endmodule
