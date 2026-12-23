`timescale 1ns/1ps

module tb_full_soc_reset_during_spi_boot;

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

    wire [31:0] pc_debug;
    wire [31:0] inst_debug;
    wire        rf_we;
    wire [ 4:0] rf_waddr;
    wire [31:0] rf_wdata;

    wire        mem_we;
    wire        mem_re;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [31:0] mem_rdata;

    wire        br_taken_dbg;
    wire        trap_taken;
    wire [31:0] epc_debug;
    wire        timer_irq_dbg;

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
    integer wait_count;
    integer reboot_cycle_count;
    integer flash_select_count;

    reg [12:0] words_before_reset;
    reg        chip_select_collision;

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

        .pc_debug                (pc_debug),
        .inst_debug              (inst_debug),
        .rf_we                   (rf_we),
        .rf_waddr                (rf_waddr),
        .rf_wdata                (rf_wdata),

        .mem_we                  (mem_we),
        .mem_re                  (mem_re),
        .mem_addr                (mem_addr),
        .mem_wdata               (mem_wdata),
        .mem_rdata               (mem_rdata),

        .br_taken_dbg            (br_taken_dbg),
        .trap_taken              (trap_taken),
        .epc_debug               (epc_debug),
        .timer_irq_dbg           (timer_irq_dbg),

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

    /*
     * Count each SPI flash transaction.
     * One transaction should occur before reset and another after restart.
     */
    always @(negedge spi_flash_cs_n)
        flash_select_count = flash_select_count + 1;

    always @(posedge clk) begin
        if ((spi_flash_cs_n === 1'b0) &&
            (spi_peripheral_cs_n === 1'b0))
            chip_select_collision <= 1'b1;
    end

    task check_bit;
        input [8*64-1:0] test_name;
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
        input [8*64-1:0] test_name;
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

    task check_true;
        input [8*64-1:0] test_name;
        input condition;
        begin
            if (condition === 1'b1) begin
                $display("[PASS] %0s", test_name);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] %0s", test_name);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        clk                   = 1'b0;
        rst_n                 = 1'b0;
        gpio_in               = 32'h0000_0000;
        uart0_rx              = 1'b1;
        uart1_rx              = 1'b1;

        pass_count            = 0;
        fail_count            = 0;
        wait_count            = 0;
        reboot_cycle_count    = 0;
        flash_select_count    = 0;
        words_before_reset    = 13'd0;
        chip_select_collision = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC RESET-DURING-SPI-BOOT TEST STARTED");
        $display("==================================================");

        /*
         * Initial external reset.
         */
        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst_n = 1'b1;

        /*
         * Wait until at least one payload word has been written.
         * The reset is injected while boot loading is still active.
         */
        while ((wait_count < 10000) &&
               (loader_words_loaded < 13'd1) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            wait_count = wait_count + 1;
        end

        words_before_reset = loader_words_loaded;

        $display("");
        $display("Injecting reset after %0d cycles",
                 wait_count);
        $display("words_before_reset = %0d",
                 words_before_reset);
        $display("loader_busy        = %b",
                 loader_busy);
        $display("");

        check_true(
            "Loader made partial progress before reset",
            (words_before_reset >= 13'd1)
        );

        check_bit(
            "Loader was active before reset",
            loader_busy,
            1'b1
        );

        check_bit(
            "CPU was held in reset during loading",
            cpu_rst_dbg,
            1'b1
        );

        /*
         * Assert external reset in the middle of the boot transfer.
         */
        @(negedge clk);
        rst_n = 1'b0;

        /*
         * rst_raw asserts asynchronously, so external safety signals
         * must respond without waiting for another rising clock.
         */
        #1;

        check_bit(
            "Flash deselected immediately on reset assertion",
            spi_flash_cs_n,
            1'b1
        );

        check_bit(
            "CPU reset asserted immediately",
            cpu_rst_dbg,
            1'b1
        );

        /*
         * Hold reset long enough for the synchronous loader-reset branch.
         */
        repeat (3)
            @(posedge clk);

        #1;

        check_bit(
            "Loader done cleared by reset",
            loader_done,
            1'b0
        );

        check_bit(
            "Loader error cleared by reset",
            loader_error,
            1'b0
        );

        check_word(
            "Loader error code cleared by reset",
            {28'd0, loader_error_code},
            32'h0000_0000
        );

        check_bit(
            "Loader busy cleared by reset",
            loader_busy,
            1'b0
        );

        check_word(
            "Loaded-word counter cleared by reset",
            {19'd0, loader_words_loaded},
            32'h0000_0000
        );

        check_word(
            "DEBUG_OUT remained unchanged during interrupted boot",
            debug_out,
            32'h0000_0000
        );

        /*
         * Release reset. reset_sync keeps internal reset active for
         * two additional rising clock edges.
         */
        @(negedge clk);
        rst_n = 1'b1;

        /*
         * Wait for the restarted valid boot to complete.
         */
        while ((reboot_cycle_count < 20000) &&
               (debug_out !== 32'h0000_0001) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            reboot_cycle_count = reboot_cycle_count + 1;
        end

        repeat (3)
            @(posedge clk);

        $display("");
        $display("Restarted boot completed after %0d cycles",
                 reboot_cycle_count);
        $display("flash_select_count  = %0d", flash_select_count);
        $display("loader_done         = %b", loader_done);
        $display("loader_error        = %b", loader_error);
        $display("loader_error_code   = %h", loader_error_code);
        $display("loader_words_loaded = %0d", loader_words_loaded);
        $display("cpu_rst_dbg         = %b", cpu_rst_dbg);
        $display("debug_out           = %08h", debug_out);
        $display("");

        check_true(
            "SPI flash transaction restarted after reset",
            (flash_select_count >= 2)
        );

        check_bit(
            "Restarted loader completed",
            loader_done,
            1'b1
        );

        check_bit(
            "Restarted loader reported no error",
            loader_error,
            1'b0
        );

        check_word(
            "Restarted loader error code is zero",
            {28'd0, loader_error_code},
            32'h0000_0000
        );

        check_word(
            "Restarted loader loaded all four words",
            {19'd0, loader_words_loaded},
            32'h0000_0004
        );

        check_bit(
            "CPU reset released after successful restart",
            cpu_rst_dbg,
            1'b0
        );

        check_word(
            "Restarted firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        check_bit(
            "Flash deselected after successful restart",
            spi_flash_cs_n,
            1'b1
        );

        check_bit(
            "Runtime SPI peripheral idle",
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
        $display("RESET-DURING-BOOT SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC RESET-DURING-SPI-BOOT TEST PASSED");
        else
            $display("[FAIL] FULL SOC RESET-DURING-SPI-BOOT TEST FAILED");

        $finish;
    end

endmodule
