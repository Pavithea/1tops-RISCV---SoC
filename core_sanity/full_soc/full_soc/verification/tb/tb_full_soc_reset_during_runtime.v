`timescale 1ns/1ps

module tb_full_soc_reset_during_runtime;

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
    integer first_boot_cycles;
    integer second_boot_cycles;
    integer flash_select_count;

    reg first_program_execution_seen;
    reg second_program_execution_seen;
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

    always #20 clk = ~clk;

    always @(negedge spi_flash_cs_n)
        flash_select_count = flash_select_count + 1;

    always @(posedge clk) begin
        if ((spi_flash_cs_n === 1'b0) &&
            (spi_peripheral_cs_n === 1'b0))
            chip_select_collision <= 1'b1;

        if (!cpu_rst_dbg &&
            (pc_debug >= 32'h0001_0000) &&
            (pc_debug <  32'h0001_4000)) begin
            if (flash_select_count < 2)
                first_program_execution_seen <= 1'b1;
            else
                second_program_execution_seen <= 1'b1;
        end
    end

    task check_bit;
        input [8*72-1:0] test_name;
        input actual;
        input expected;
        begin
            if (actual === expected) begin
                $display("[PASS] %0s actual=%b", test_name, actual);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %0s actual=%b expected=%b",
                         test_name, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check_word;
        input [8*72-1:0] test_name;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("[PASS] %0s actual=%08h", test_name, actual);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %0s actual=%08h expected=%08h",
                         test_name, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check_true;
        input [8*72-1:0] test_name;
        input condition;
        begin
            if (condition === 1'b1) begin
                $display("[PASS] %0s", test_name);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %0s", test_name);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        clk                           = 1'b0;
        rst_n                         = 1'b0;
        gpio_in                       = 32'h0000_0000;
        uart0_rx                      = 1'b1;
        uart1_rx                      = 1'b1;

        pass_count                    = 0;
        fail_count                    = 0;
        first_boot_cycles             = 0;
        second_boot_cycles            = 0;
        flash_select_count            = 0;
        first_program_execution_seen  = 1'b0;
        second_program_execution_seen = 1'b0;
        chip_select_collision         = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC RESET-DURING-RUNTIME TEST STARTED");
        $display("==================================================");

        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst_n = 1'b1;

        /*
         * Wait for the first complete SPI boot and firmware execution.
         */
        while ((first_boot_cycles < 20000) &&
               (debug_out !== 32'h0000_0001) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            first_boot_cycles = first_boot_cycles + 1;
        end

        repeat (3)
            @(posedge clk);

        $display("");
        $display("First boot completed after %0d cycles",
                 first_boot_cycles);
        $display("loader_done         = %b", loader_done);
        $display("loader_error        = %b", loader_error);
        $display("loader_words_loaded = %0d", loader_words_loaded);
        $display("cpu_rst_dbg         = %b", cpu_rst_dbg);
        $display("debug_out           = %08h", debug_out);
        $display("");

        check_bit(
            "First loader completed",
            loader_done,
            1'b1
        );

        check_bit(
            "First loader reported no error",
            loader_error,
            1'b0
        );

        check_word(
            "First loader error code is zero",
            {28'd0, loader_error_code},
            32'h0000_0000
        );

        check_word(
            "First loader loaded all four words",
            {19'd0, loader_words_loaded},
            32'h0000_0004
        );

        check_bit(
            "CPU released for first execution",
            cpu_rst_dbg,
            1'b0
        );

        check_true(
            "First Program SRAM execution observed",
            first_program_execution_seen
        );

        check_word(
            "First firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        /*
         * Inject reset while firmware is already running.
         */
        @(negedge clk);
        rst_n = 1'b0;

        #1;

        check_bit(
            "Flash deselected immediately during runtime reset",
            spi_flash_cs_n,
            1'b1
        );

        check_bit(
            "Runtime SPI peripheral deselected during reset",
            spi_peripheral_cs_n,
            1'b1
        );

        check_bit(
            "CPU reset asserted immediately during runtime reset",
            cpu_rst_dbg,
            1'b1
        );

        repeat (3)
            @(posedge clk);

        #1;

        check_bit(
            "Loader done cleared by runtime reset",
            loader_done,
            1'b0
        );

        check_bit(
            "Loader error cleared by runtime reset",
            loader_error,
            1'b0
        );

        check_word(
            "Loader error code cleared by runtime reset",
            {28'd0, loader_error_code},
            32'h0000_0000
        );

        check_bit(
            "Loader busy cleared while reset is active",
            loader_busy,
            1'b0
        );

        check_word(
            "Loaded-word counter cleared by runtime reset",
            {19'd0, loader_words_loaded},
            32'h0000_0000
        );

        check_word(
            "DEBUG_OUT reset before second boot",
            debug_out,
            32'h0000_0000
        );

        check_word(
            "GPIO output reset before second boot",
            gpio_out,
            32'h0000_0000
        );

        check_word(
            "GPIO output enable reset before second boot",
            gpio_oe,
            32'h0000_0000
        );

        /*
         * Release reset and wait for a full second SPI reload.
         */
        @(negedge clk);
        rst_n = 1'b1;

        while ((second_boot_cycles < 20000) &&
               (debug_out !== 32'h0000_0001) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            second_boot_cycles = second_boot_cycles + 1;
        end

        repeat (3)
            @(posedge clk);

        $display("");
        $display("Second boot completed after %0d cycles",
                 second_boot_cycles);
        $display("flash_select_count  = %0d", flash_select_count);
        $display("loader_done         = %b", loader_done);
        $display("loader_error        = %b", loader_error);
        $display("loader_error_code   = %h", loader_error_code);
        $display("loader_words_loaded = %0d", loader_words_loaded);
        $display("cpu_rst_dbg         = %b", cpu_rst_dbg);
        $display("debug_out           = %08h", debug_out);
        $display("");

        check_true(
            "Second SPI flash boot transaction occurred",
            (flash_select_count >= 2)
        );

        check_bit(
            "Second loader completed",
            loader_done,
            1'b1
        );

        check_bit(
            "Second loader reported no error",
            loader_error,
            1'b0
        );

        check_word(
            "Second loader error code is zero",
            {28'd0, loader_error_code},
            32'h0000_0000
        );

        check_word(
            "Second loader loaded all four words",
            {19'd0, loader_words_loaded},
            32'h0000_0004
        );

        check_bit(
            "CPU released after second boot",
            cpu_rst_dbg,
            1'b0
        );

        check_true(
            "Second Program SRAM execution observed",
            second_program_execution_seen
        );

        check_word(
            "Second firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        check_bit(
            "Flash deselected after second boot",
            spi_flash_cs_n,
            1'b1
        );

        check_bit(
            "Runtime SPI peripheral idle after second boot",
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
        $display("RESET-DURING-RUNTIME SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC RESET-DURING-RUNTIME TEST PASSED");
        else
            $display("[FAIL] FULL SOC RESET-DURING-RUNTIME TEST FAILED");

        $finish;
    end

    initial begin
        #2000000;
        $display("[FAIL] FULL SOC RESET-DURING-RUNTIME TEST TIMEOUT");
        $finish;
    end

endmodule
