`timescale 1ns/1ps

module tb_full_soc_bad_magic_spi_boot;

    reg         clk;
    reg         rst_n;
    reg  [31:0] gpio_in;
    reg         uart0_rx;
    reg         uart1_rx;

    wire        spi_flash_sclk;
    wire        spi_flash_mosi;
    wire        spi_flash_miso;
    wire        spi_flash_cs_n;
    wire        spi_peripheral_cs_n;

    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;
    wire [31:0] debug_out;

    wire        loader_done;
    wire        loader_error;
    wire [ 3:0] loader_error_code;
    wire        loader_busy;
    wire [12:0] loader_words_loaded;
    wire        cpu_rst_dbg;

    wire        uart0_tx;
    wire        uart1_tx;

    integer pass_count;
    integer fail_count;
    integer cycle_count;

    reg saw_flash_selected;
    reg saw_cpu_reset_release;
    reg chip_select_collision;

    rv32i_soc_top_bootrom_spiflash #(
        .SYS_CLK_HZ          (25_000_000),
        .FLASH_CLK_DIV       (16'd1),
        .BOOT_TIMEOUT_CYCLES (32'd20000)
    ) dut (
        .clk                     (clk),
        .rst_n                   (rst_n),

        .spi_flash_sclk          (spi_flash_sclk),
        .spi_flash_mosi          (spi_flash_mosi),
        .spi_flash_miso          (spi_flash_miso),
        .spi_flash_cs_n          (spi_flash_cs_n),
        .spi_peripheral_cs_n     (spi_peripheral_cs_n),

        .gpio_in                 (gpio_in),
        .gpio_out                (gpio_out),
        .gpio_oe                 (gpio_oe),
        .debug_out               (debug_out),

        .loader_done             (loader_done),
        .loader_error            (loader_error),
        .loader_error_code       (loader_error_code),
        .loader_busy             (loader_busy),
        .loader_words_loaded     (loader_words_loaded),
        .cpu_rst_dbg             (cpu_rst_dbg),

        .uart0_rx                (uart0_rx),
        .uart0_tx                (uart0_tx),
        .uart1_rx                (uart1_rx),
        .uart1_tx                (uart1_tx)
    );

    spi_flash_model #(
        .ADDR_WIDTH (16),
        .INIT_VALUE (8'hFF)
    ) flash_model (
        .spi_sclk (spi_flash_sclk),
        .spi_mosi (spi_flash_mosi),
        .spi_miso (spi_flash_miso),
        .spi_cs_n (spi_flash_cs_n)
    );

    /* 25 MHz clock: 40 ns period. */
    always #20 clk = ~clk;

    always @(posedge clk) begin
        if (!rst_n) begin
            saw_flash_selected    <= 1'b0;
            saw_cpu_reset_release <= 1'b0;
            chip_select_collision <= 1'b0;
        end
        else begin
            if (spi_flash_cs_n === 1'b0)
                saw_flash_selected <= 1'b1;

            if (cpu_rst_dbg === 1'b0)
                saw_cpu_reset_release <= 1'b1;

            if ((spi_flash_cs_n === 1'b0) &&
                (spi_peripheral_cs_n === 1'b0))
                chip_select_collision <= 1'b1;
        end
    end

    task check_bit;
        input [8*56-1:0] test_name;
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
        input [8*56-1:0] test_name;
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

    initial begin
        clk       = 1'b0;
        rst_n     = 1'b0;
        gpio_in   = 32'h0000_0000;
        uart0_rx  = 1'b1;
        uart1_rx  = 1'b1;

        pass_count  = 0;
        fail_count  = 0;
        cycle_count = 0;

        saw_flash_selected    = 1'b0;
        saw_cpu_reset_release = 1'b0;
        chip_select_collision = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC BAD-MAGIC SPI BOOT TEST STARTED");
        $display("==================================================");

        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst_n = 1'b1;

        /*
         * Wait for the expected loader error or timeout.
         */
        while ((cycle_count < 20000) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        /*
         * Coverage boot 2: reload an all-ones malformed magic word.
         *
         * The intervening reset returns magic_q to zero. Loading FFFFFFFF
         * and then observing the terminal header error exercises every
         * magic_q bit without changing the RTL.
         */
        @(negedge clk);
        rst_n = 1'b0;

        flash_model.mem[0] = 8'hFF;
        flash_model.mem[1] = 8'hFF;
        flash_model.mem[2] = 8'hFF;
        flash_model.mem[3] = 8'hFF;

        repeat (5)
            @(posedge clk);

        cycle_count = 0;

        @(negedge clk);
        rst_n = 1'b1;

        /*
         * Wait for synchronized reset release to clear the first boot error.
         * Without this wait, the second error loop exits immediately because
         * loader_error can still be high from the first malformed boot.
         */
        while ((cycle_count < 100) &&
               (loader_error !== 1'b0)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        if (loader_error !== 1'b0)
            $display("[FAIL] Loader error did not clear before second boot");

        cycle_count = 0;

        while ((cycle_count < 20000) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        /*
         * Allow ST_ERROR outputs to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("Loader stopped after %0d monitored cycles",
                 cycle_count);
        $display("loader_done         = %b", loader_done);
        $display("loader_error        = %b", loader_error);
        $display("loader_error_code   = %h", loader_error_code);
        $display("loader_busy         = %b", loader_busy);
        $display("loader_words_loaded = %0d", loader_words_loaded);
        $display("cpu_rst_dbg         = %b", cpu_rst_dbg);
        $display("debug_out           = %08h", debug_out);
        $display("");

        check_bit(
            "SPI flash selected during header read",
            saw_flash_selected,
            1'b1
        );

        check_bit(
            "Loader reached terminal done state",
            loader_done,
            1'b1
        );

        check_bit(
            "Loader reported an error",
            loader_error,
            1'b1
        );

        check_word(
            "Loader reported header error code 2",
            {28'd0, loader_error_code},
            32'h0000_0002
        );

        check_bit(
            "Loader is no longer busy",
            loader_busy,
            1'b0
        );

        check_word(
            "No payload words were loaded",
            {19'd0, loader_words_loaded},
            32'h0000_0000
        );

        check_bit(
            "CPU remains in reset",
            cpu_rst_dbg,
            1'b1
        );

        check_bit(
            "CPU reset was never released",
            saw_cpu_reset_release,
            1'b0
        );

        check_word(
            "Firmware did not modify DEBUG_OUT",
            debug_out,
            32'h0000_0000
        );

        check_bit(
            "Flash deselected after loader error",
            spi_flash_cs_n,
            1'b1
        );

        check_bit(
            "Runtime SPI peripheral remains idle",
            spi_peripheral_cs_n,
            1'b1
        );

        check_bit(
            "No simultaneous SPI chip selects",
            chip_select_collision,
            1'b0
        );

        $display("");
        $display("==================================================");
        $display("BAD-MAGIC SPI BOOT SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC BAD-MAGIC SPI BOOT TEST PASSED");
        else
            $display("[FAIL] FULL SOC BAD-MAGIC SPI BOOT TEST FAILED");

        /*
         * Final reset returns the all-ones magic_q value to zero,
         * closing the remaining 1-to-0 toggle directions.
         */
        @(negedge clk);
        rst_n = 1'b0;

        repeat (5)
            @(posedge clk);

        #1;
        $finish;
    end

endmodule
