`timescale 1ns/1ps

module tb_chip_reset_safety;

    reg         clk_pad;
    reg         rst_n_pad;
    reg         spi_flash_miso_pad;
    reg  [31:0] gpio_in_pad;
    reg         uart0_rx_pad;
    reg         uart1_rx_pad;

    wire        spi_flash_sclk_pad;
    wire        spi_flash_mosi_pad;
    wire        spi_flash_cs_n_pad;
    wire        spi_peripheral_cs_n_pad;
    wire [31:0] gpio_out_pad;
    wire [31:0] gpio_oe_pad;
    wire        uart0_tx_pad;
    wire        uart1_tx_pad;

    integer pass_count;
    integer fail_count;

    rv32i_chip_top_bootrom_spiflash #(
        .SYS_CLK_HZ          (25_000_000),
        .FLASH_CLK_DIV       (16'd1),
        .BOOT_TIMEOUT_CYCLES (32'd64)
    ) dut (
        .clk_pad                 (clk_pad),
        .rst_n_pad               (rst_n_pad),

        .spi_flash_sclk_pad      (spi_flash_sclk_pad),
        .spi_flash_mosi_pad      (spi_flash_mosi_pad),
        .spi_flash_miso_pad      (spi_flash_miso_pad),
        .spi_flash_cs_n_pad      (spi_flash_cs_n_pad),
        .spi_peripheral_cs_n_pad (spi_peripheral_cs_n_pad),

        .gpio_in_pad             (gpio_in_pad),
        .gpio_out_pad            (gpio_out_pad),
        .gpio_oe_pad             (gpio_oe_pad),

        .uart0_rx_pad            (uart0_rx_pad),
        .uart0_tx_pad            (uart0_tx_pad),
        .uart1_rx_pad            (uart1_rx_pad),
        .uart1_tx_pad            (uart1_tx_pad)
    );

    /* 25 MHz clock: period = 40 ns */
    always #20 clk_pad = ~clk_pad;

    task check_bit;
        input [8*40-1:0] test_name;
        input actual;
        input expected;
        begin
            if (actual === expected) begin
                $display("[PASS] %0s actual=%b",
                         test_name, actual);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] %0s actual=%b expected=%b",
                         test_name, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check_word;
        input [8*40-1:0] test_name;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("[PASS] %0s actual=%08h",
                         test_name, actual);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] %0s actual=%08h expected=%08h",
                         test_name, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check_safe_pads;
        input [8*40-1:0] phase_name;
        begin
            $display("");
            $display("Checking safe pads: %0s at time %0t",
                     phase_name, $time);

            check_bit(
                "SPI flash SCLK low",
                spi_flash_sclk_pad,
                1'b0
            );

            check_bit(
                "SPI flash MOSI low",
                spi_flash_mosi_pad,
                1'b0
            );

            check_bit(
                "SPI flash CS inactive",
                spi_flash_cs_n_pad,
                1'b1
            );

            check_bit(
                "SPI peripheral CS inactive",
                spi_peripheral_cs_n_pad,
                1'b1
            );

            check_word(
                "GPIO output zero",
                gpio_out_pad,
                32'h0000_0000
            );

            check_word(
                "GPIO output enable zero",
                gpio_oe_pad,
                32'h0000_0000
            );

            check_bit(
                "UART0 TX idle high",
                uart0_tx_pad,
                1'b1
            );

            check_bit(
                "UART1 TX idle high",
                uart1_tx_pad,
                1'b1
            );
        end
    endtask

    initial begin
        clk_pad            = 1'b0;
        rst_n_pad          = 1'b0;
        spi_flash_miso_pad = 1'b1;
        gpio_in_pad        = 32'hA5A5_5A5A;
        uart0_rx_pad       = 1'b1;
        uart1_rx_pad       = 1'b1;

        pass_count = 0;
        fail_count = 0;

        /*
         * Check asynchronous external reset before the
         * first positive clock edge.
         */
        #1;
        check_safe_pads("initial asynchronous reset");

        /*
         * Keep reset active for multiple clock cycles and
         * confirm that all external outputs remain safe.
         */
        repeat (4) begin
            @(posedge clk_pad);
            #1;
            check_safe_pads("reset held across clock");
        end

        /*
         * Release reset briefly without reaching a positive
         * clock edge, then asynchronously assert it again.
         */
        #5;
        rst_n_pad = 1'b1;

        #3;
        rst_n_pad = 1'b0;

        #1;
        check_safe_pads("asynchronous reset reassertion");

        repeat (2)
            @(posedge clk_pad);

        $display("");
        $display("==============================================");
        $display("RESET SAFETY SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==============================================");

        if (fail_count == 0)
            $display("[PASS] CHIP RESET SAFETY TEST PASSED");
        else
            $display("[FAIL] CHIP RESET SAFETY TEST FAILED");

        $finish;
    end

endmodule
