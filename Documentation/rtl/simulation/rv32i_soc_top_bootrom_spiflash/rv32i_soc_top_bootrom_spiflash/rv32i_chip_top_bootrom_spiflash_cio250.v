`timescale 1ns/1fs

// ============================================================================
// Module : rv32i_chip_top_bootrom_spiflash
// Purpose:
//   Production logical top before foundry pad-ring and JTAG integration.
//
// Safe asynchronous external-reset behavior is enforced at this boundary:
//   SPI chip selects high, SCLK/MOSI low, UART TX high, GPIO OE/output low.
// ============================================================================
module rv32i_chip_top_bootrom_spiflash_cio250 #(
    parameter integer SYS_CLK_HZ            = 50_000_000,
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

    inout wire [31:0] gpio_pad,

    input             uart0_rx_pad,
    output            uart0_tx_pad,
    input             uart1_rx_pad,
    output            uart1_tx_pad,
    output            boot_ok_pad,
    output            boot_error_pad,

    // Dedicated external DFT/test package pads. These are intentionally
    // isolated from functional RTL; Genus DFT must bind to the core-side
    // pins/nets of these pad cells during scan insertion.
    input             scan_en_pad,
    input             test_mode_pad,
    input             DFT_sdi_1_pad,
    input             DFT_sdi_2_pad,
    output            DFT_sdo_1_pad,
    output            DFT_sdo_2_pad
);
    wire clk_core;
    wire rst_n_core;

    pc3d01 u_clk_pad (
        .PAD (clk_pad),
        .CIN (clk_core)
    );

    pc3d21 u_rst_n_pad (
        .PAD (rst_n_pad),
        .CIN (rst_n_core)
    );

    // ------------------------------------------------------------------------
    // Dedicated DFT/test pads
    // ------------------------------------------------------------------------
    // pc3d01: PAD = package/tester side input, CIN = core-side output.
    // pc3o01: I   = core-side input,         PAD = package/tester side output.
    //
    // These six core-side nets are deliberately not connected to functional
    // SoC logic here. The DFT flow must use the pad core-side pins as the scan
    // enable, test mode, scan inputs, and scan outputs. This keeps functional
    // logic unchanged while providing real chip-level test access.
    wire scan_en_core;
    wire test_mode_core;
    wire DFT_sdi_1_core;
    wire DFT_sdi_2_core;
    wire DFT_sdo_1_core;
    wire DFT_sdo_2_core;

    pc3d01 u_scan_en_pad (
        .PAD (scan_en_pad),
        .CIN (scan_en_core)
    );

    pc3d01 u_test_mode_pad (
        .PAD (test_mode_pad),
        .CIN (test_mode_core)
    );

    pc3d01 u_DFT_sdi_1_pad (
        .PAD (DFT_sdi_1_pad),
        .CIN (DFT_sdi_1_core)
    );

    pc3d01 u_DFT_sdi_2_pad (
        .PAD (DFT_sdi_2_pad),
        .CIN (DFT_sdi_2_core)
    );

    pc3o01 u_DFT_sdo_1_pad (
        .PAD (DFT_sdo_1_pad),
        .I   (DFT_sdo_1_core)
    );

    pc3o01 u_DFT_sdo_2_pad (
        .PAD (DFT_sdo_2_pad),
        .I   (DFT_sdo_2_core)
    );

    wire spi_flash_miso_core;

    pc3d01 u_spi_flash_miso_pad (
        .PAD (spi_flash_miso_pad),
        .CIN (spi_flash_miso_core)
    );

    wire spi_flash_sclk_safe;

    pc3o01 u_spi_flash_sclk_pad (
        .PAD (spi_flash_sclk_pad),
        .I   (spi_flash_sclk_safe)
    );

    wire soc_spi_sclk;
    wire spi_flash_mosi_safe;

    pc3o01 u_spi_flash_mosi_pad (
        .PAD (spi_flash_mosi_pad),
        .I   (spi_flash_mosi_safe)
    );

    wire soc_spi_mosi;
    wire spi_flash_cs_n_safe;

    pc3o01 u_spi_flash_cs_n_pad (
        .PAD (spi_flash_cs_n_pad),
        .I   (spi_flash_cs_n_safe)
    );

    wire soc_flash_cs_n;
    wire spi_peripheral_cs_n_safe;

    pc3o01 u_spi_peripheral_cs_n_pad (
        .PAD (spi_peripheral_cs_n_pad),
        .I   (spi_peripheral_cs_n_safe)
    );

    wire soc_peripheral_cs_n;
    wire [31:0] soc_gpio_out;
    wire [31:0] soc_gpio_oe;
    wire uart0_rx_core;

    pc3d01 u_uart0_rx_pad (
        .PAD (uart0_rx_pad),
        .CIN (uart0_rx_core)
    );

    wire uart0_tx_safe;

    pc3o01 u_uart0_tx_pad (
        .PAD (uart0_tx_pad),
        .I   (uart0_tx_safe)
    );


    wire soc_uart0_tx;
    wire uart1_rx_core;

    pc3d01 u_uart1_rx_pad (
        .PAD (uart1_rx_pad),
        .CIN (uart1_rx_core)
    );

    wire uart1_tx_safe;

    pc3o01 u_uart1_tx_pad (
        .PAD (uart1_tx_pad),
        .I   (uart1_tx_safe)
    );

    wire soc_uart1_tx;
    wire soc_cpu_reset;

    wire boot_ok_safe;

    pc3o01 u_boot_ok_pad (
        .PAD (boot_ok_pad),
        .I   (boot_ok_safe)
    );

    wire boot_error_safe;

    pc3o01 u_boot_error_pad (
        .PAD (boot_error_pad),
        .I   (boot_error_safe)
    );

    wire       soc_loader_done;
   wire       soc_loader_error;
   wire [3:0] soc_loader_error_code;
   wire [31:0] soc_gpio_in;
   wire [31:0] gpio_drive_enable;

   assign boot_ok_safe = rst_n_core && soc_loader_done && !soc_loader_error;

   assign boot_error_safe = rst_n_core && soc_loader_done && soc_loader_error;
    // These assignments guarantee safe values immediately when the external
    // reset pin is asserted, even before any clock edge reaches synchronous RTL.
    assign spi_flash_sclk_safe = rst_n_core ? soc_spi_sclk : 1'b0;
    assign spi_flash_mosi_safe = rst_n_core ? soc_spi_mosi : 1'b0;
    assign spi_flash_cs_n_safe = rst_n_core ? soc_flash_cs_n : 1'b1;
    assign spi_peripheral_cs_n_safe = rst_n_core ? soc_peripheral_cs_n : 1'b1;
    // CPU/system reset remains asserted through reset synchronization and
    // SPI boot. Keeping normal peripheral outputs gated until it clears
    // prevents unknown values if external reset is released before a clock.
assign gpio_drive_enable =
    {32{rst_n_core && !soc_cpu_reset}} & soc_gpio_oe;

genvar gpio_i;
generate
    for (gpio_i = 0; gpio_i < 32; gpio_i = gpio_i + 1) begin : GPIO_PAD_LOGIC
        pc3b01 u_gpio_pad (
            .PAD  (gpio_pad[gpio_i]),
            .OEN  (~gpio_drive_enable[gpio_i]),
            .I    (soc_gpio_out[gpio_i]),
            .CIN  (soc_gpio_in[gpio_i])
        );
    end
endgenerate
    assign uart0_tx_safe = (!rst_n_core || soc_cpu_reset) ? 1'b1 : soc_uart0_tx;
    assign uart1_tx_safe = (!rst_n_core || soc_cpu_reset) ? 1'b1 : soc_uart1_tx;

    rv32i_soc_top_bootrom_spiflash #(
        .SYS_CLK_HZ(SYS_CLK_HZ),
        .FLASH_CLK_DIV(FLASH_CLK_DIV),
        .BOOT_TIMEOUT_MS(BOOT_TIMEOUT_MS),
        .BOOT_TIMEOUT_CYCLES(BOOT_TIMEOUT_CYCLES)
    ) soc_i (
        .clk(clk_core),
        .rst_n(rst_n_core),
        .spi_flash_sclk(soc_spi_sclk),
        .spi_flash_mosi(soc_spi_mosi),
        .spi_flash_miso(spi_flash_miso_core),
        .spi_flash_cs_n(soc_flash_cs_n),
        .spi_peripheral_cs_n(soc_peripheral_cs_n),
        .gpio_in(soc_gpio_in),
        .gpio_out(soc_gpio_out),
        .gpio_oe(soc_gpio_oe),
        .uart0_rx(uart0_rx_core),
        .uart0_tx(soc_uart0_tx),
        .uart1_rx(uart1_rx_core),
        .uart1_tx(soc_uart1_tx),

        .debug_out(), .pc_debug(), .inst_debug(), .rf_we(), .rf_waddr(),
        .rf_wdata(), .mem_we(), .mem_re(), .mem_addr(), .mem_wdata(),
        .mem_rdata(), .br_taken_dbg(), .trap_taken(), .epc_debug(),
        .timer_irq_dbg(),.loader_done   (soc_loader_done),.loader_error (soc_loader_error), 
        .loader_error_code (soc_loader_error_code), .loader_busy(), .loader_words_loaded(),
        .cpu_rst_dbg(soc_cpu_reset)
    );
endmodule
