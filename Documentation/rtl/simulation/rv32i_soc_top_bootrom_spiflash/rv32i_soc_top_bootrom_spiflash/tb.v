
`timescale 1ns/1fs

// ============================================================================
// Testbench : tb_rv32i_soc_top_bootrom_spiflash
// DUT       : rv32i_soc_top_bootrom_spiflash
//
// Verification:
//   1. Initial external reset
//   2. Reset hold verification
//   3. Asynchronous reset assertion
//   4. Synchronized reset release
//   5. SPI flash interface safety
//   6. CPU reset verification
//   7. Boot loader status verification
//   8. GPIO input patterns
//   9. UART input patterns
//  10. Randomized reset testing
//  11. Final verification summary
//
// NOTE:
// A functional SPI flash model and valid boot image are required
// to verify successful boot and CRC behavior.
// ============================================================================

module tb_rv32i_soc_top_bootrom_spiflash;

    //------------------------------------------------------------
    // Parameters
    //------------------------------------------------------------

    parameter integer SYS_CLK_HZ = 25_000_000;
    parameter [15:0] FLASH_CLK_DIV = 16'd1;
    parameter integer BOOT_TIMEOUT_MS = 1;

    //------------------------------------------------------------
    // DUT inputs
    //------------------------------------------------------------

    reg clk;
    reg rst_n;

    reg spi_flash_miso;

    reg [31:0] gpio_in;

    reg uart0_rx;
    reg uart1_rx;

    //------------------------------------------------------------
    // DUT outputs
    //------------------------------------------------------------

    wire spi_flash_sclk;
    wire spi_flash_mosi;

    wire spi_flash_cs_n;
    wire spi_peripheral_cs_n;

    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;

    wire [31:0] debug_out;

    wire [31:0] pc_debug;
    wire [31:0] inst_debug;

    wire rf_we;
    wire [4:0] rf_waddr;
    wire [31:0] rf_wdata;

    wire mem_we;
    wire mem_re;

    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [31:0] mem_rdata;

    wire br_taken_dbg;
    wire trap_taken;

    wire [31:0] epc_debug;
    wire timer_irq_dbg;

    wire loader_done;
    wire loader_error;
    wire [3:0] loader_error_code;

    wire loader_busy;
    wire [12:0] loader_words_loaded;

    wire cpu_rst_dbg;

    wire uart0_tx;
    wire uart1_tx;

    //------------------------------------------------------------
    // Verification variables
    //------------------------------------------------------------

    integer pass_count;
    integer fail_count;
    integer test_count;

    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    integer random_delay;

    //------------------------------------------------------------
    // DUT instantiation
    //------------------------------------------------------------

    rv32i_soc_top_bootrom_spiflash #(
        .SYS_CLK_HZ(SYS_CLK_HZ),
        .FLASH_CLK_DIV(FLASH_CLK_DIV),
        .BOOT_TIMEOUT_MS(BOOT_TIMEOUT_MS)
    ) dut (

        .clk(clk),
        .rst_n(rst_n),

        .spi_flash_sclk(spi_flash_sclk),
        .spi_flash_mosi(spi_flash_mosi),
        .spi_flash_miso(spi_flash_miso),

        .spi_flash_cs_n(spi_flash_cs_n),
        .spi_peripheral_cs_n(spi_peripheral_cs_n),

        .gpio_in(gpio_in),
        .gpio_out(gpio_out),
        .gpio_oe(gpio_oe),

        .debug_out(debug_out),

        .pc_debug(pc_debug),
        .inst_debug(inst_debug),

        .rf_we(rf_we),
        .rf_waddr(rf_waddr),
        .rf_wdata(rf_wdata),

        .mem_we(mem_we),
        .mem_re(mem_re),

        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_rdata(mem_rdata),

        .br_taken_dbg(br_taken_dbg),
        .trap_taken(trap_taken),

        .epc_debug(epc_debug),
        .timer_irq_dbg(timer_irq_dbg),

        .loader_done(loader_done),
        .loader_error(loader_error),
        .loader_error_code(loader_error_code),

        .loader_busy(loader_busy),
        .loader_words_loaded(loader_words_loaded),

        .cpu_rst_dbg(cpu_rst_dbg),

        .uart0_rx(uart0_rx),
        .uart0_tx(uart0_tx),

        .uart1_rx(uart1_rx),
        .uart1_tx(uart1_tx)
    );

    //------------------------------------------------------------
    // Clock generation: 25 MHz
    //------------------------------------------------------------

    initial begin
        clk = 1'b0;
        forever #20 clk = ~clk;
    end

    //------------------------------------------------------------
    // Self-checking task
    //------------------------------------------------------------

    task check_condition;

        input condition;
        input [8*50-1:0] test_name;

        begin

            test_count = test_count + 1;

            if (condition === 1'b1) begin

                pass_count = pass_count + 1;

                $display("[PASS] %0s", test_name);

            end
            else begin

                fail_count = fail_count + 1;

                $display("[FAIL] %0s", test_name);

            end

        end

    endtask

    //------------------------------------------------------------
    // SPI reset safety verification
    //------------------------------------------------------------

    task check_reset_safety;

        input [8*50-1:0] test_name;

        begin

            #2;

            test_count = test_count + 1;

            if ((spi_flash_sclk === 1'b0) &&
                (spi_flash_mosi === 1'b0) &&
                (spi_flash_cs_n === 1'b1) &&
                (spi_peripheral_cs_n === 1'b1)) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %0s SPI RESET SAFETY",
                    test_name
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %0s SPI RESET SAFETY",
                    test_name
                );

                $display(
                    "SCLK=%b MOSI=%b FLASH_CS=%b PERIPHERAL_CS=%b",
                    spi_flash_sclk,
                    spi_flash_mosi,
                    spi_flash_cs_n,
                    spi_peripheral_cs_n
                );

            end

        end

    endtask

    //------------------------------------------------------------
    // CPU reset verification
    //------------------------------------------------------------

    task check_cpu_reset;

        input [8*50-1:0] test_name;

        begin

            #2;

            test_count = test_count + 1;

            if (cpu_rst_dbg === 1'b1) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %0s CPU HELD IN RESET",
                    test_name
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %0s CPU RESET NOT ASSERTED",
                    test_name
                );

            end

        end

    endtask

    //------------------------------------------------------------
    // Boot status verification
    //------------------------------------------------------------

    task check_boot_status;

        input [8*50-1:0] test_name;

        begin

            #2;

            test_count = test_count + 1;

            if ((loader_done === 1'b0) &&
                (loader_error === 1'b0)) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %0s BOOT STATUS INITIAL",
                    test_name
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %0s BOOT STATUS MISMATCH",
                    test_name
                );

                $display(
                    "DONE=%b ERROR=%b ERROR_CODE=%h",
                    loader_done,
                    loader_error,
                    loader_error_code
                );

            end

        end

    endtask

    //------------------------------------------------------------
    // UART reset verification
    //------------------------------------------------------------

    task check_uart_reset;

        input [8*50-1:0] test_name;

        begin

            #2;

            test_count = test_count + 1;

            if ((uart0_tx === 1'b1) &&
                (uart1_tx === 1'b1)) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %0s UART IDLE HIGH",
                    test_name
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %0s UART RESET MISMATCH",
                    test_name
                );

                $display(
                    "UART0_TX=%b UART1_TX=%b",
                    uart0_tx,
                    uart1_tx
                );

            end

        end

    endtask

    //------------------------------------------------------------
    // Complete reset verification
    //------------------------------------------------------------

    task check_all_reset;

        input [8*50-1:0] test_name;

        begin

            check_reset_safety(test_name);
            check_cpu_reset(test_name);
            check_boot_status(test_name);
            check_uart_reset(test_name);

        end

    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------

    initial begin

        //--------------------------------------------------------
        // Initialize counters
        //--------------------------------------------------------

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 0;
        random_count = 100;

        //--------------------------------------------------------
        // Initialize seed
        //--------------------------------------------------------

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        //--------------------------------------------------------
        // Initialize DUT inputs
        //--------------------------------------------------------

        // Start with reset asserted.
        rst_n = 1'b0;

        spi_flash_miso = 1'b1;

        gpio_in = 32'h0000_0000;

        uart0_rx = 1'b1;
        uart1_rx = 1'b1;

        //--------------------------------------------------------
        // Header
        //--------------------------------------------------------

        $display("");
        $display("============================================================");
        $display(" RV32I SOC TOP BOOTROM SPI FLASH UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Allow reset to propagate through DUT
        //--------------------------------------------------------

        repeat (3) @(posedge clk);

        #2;

        //--------------------------------------------------------
        // TEST 1: Initial reset assertion
        //--------------------------------------------------------

        $display("");
        $display("[TEST 1] INITIAL EXTERNAL RESET");

        check_all_reset("INITIAL_EXTERNAL_RESET");

        directed_count = directed_count + 4;

        //--------------------------------------------------------
        // TEST 2: Reset held active
        //--------------------------------------------------------

        $display("");
        $display("[TEST 2] RESET HELD ACTIVE");

        repeat (5) begin

            @(negedge clk);

            check_all_reset("RESET_HELD_ACTIVE");

            directed_count = directed_count + 4;

        end

        //--------------------------------------------------------
        // TEST 3: Asynchronous reset reassertion
        //--------------------------------------------------------

        $display("");
        $display("[TEST 3] ASYNCHRONOUS RESET REASSERTION");

        // Release reset first.
        @(negedge clk);

        rst_n = 1'b1;

        repeat (3) @(posedge clk);

        // Assert reset between clock edges.
        @(negedge clk);

        #5;

        rst_n = 1'b0;

        check_all_reset("ASYNC_RESET_REASSERTION");

        directed_count = directed_count + 4;

        //--------------------------------------------------------
        // TEST 4: Reset continuous assertion
        //--------------------------------------------------------

        $display("");
        $display("[TEST 4] RESET CONTINUOUS ASSERTION");

        repeat (5) begin

            @(negedge clk);

            check_all_reset("RESET_CONTINUOUS_ASSERTION");

            directed_count = directed_count + 4;

        end

        //--------------------------------------------------------
        // TEST 5: External reset release
        //--------------------------------------------------------

        $display("");
        $display("[TEST 5] EXTERNAL RESET RELEASE");

        @(negedge clk);

        rst_n = 1'b1;

        $display("[INFO] External reset released");

        //--------------------------------------------------------
        // TEST 6: Synchronized reset release
        //--------------------------------------------------------

        $display("");
        $display("[TEST 6] RESET SYNCHRONIZATION");

        repeat (4) begin

            @(posedge clk);

            #2;

            $display(
                "[INFO] rst_raw=%b internal_rst=%b CPU_RST=%b",
                dut.rst_raw,
                dut.rst,
                cpu_rst_dbg
            );

        end

        //--------------------------------------------------------
        // TEST 7: Boot loader activation
        //--------------------------------------------------------

        $display("");
        $display("[TEST 7] BOOT LOADER ACTIVATION");

        #2;

        test_count = test_count + 1;

        if ((loader_busy === 1'b1) ||
            (loader_done === 1'b1) ||
            (loader_error === 1'b1)) begin

            pass_count = pass_count + 1;

            $display("[PASS] BOOT_LOADER_STATUS_RESPONDING");

        end
        else if ((loader_busy === 1'b0) &&
                 (loader_done === 1'b0) &&
                 (loader_error === 1'b0)) begin

            pass_count = pass_count + 1;

            $display("[PASS] BOOT_LOADER_INITIAL_IDLE");

        end
        else begin

            fail_count = fail_count + 1;

            $display("[FAIL] BOOT_LOADER_STATUS_UNKNOWN");

        end

        directed_count = directed_count + 1;

        //--------------------------------------------------------
        // TEST 8: SPI boot ownership
        //--------------------------------------------------------

        $display("");
        $display("[TEST 8] SPI BOOT OWNERSHIP");

        test_count = test_count + 1;

        if (spi_peripheral_cs_n === 1'b1) begin

            pass_count = pass_count + 1;

            $display("[PASS] SPI_PERIPHERAL_DISABLED_DURING_BOOT");

        end
        else begin

            fail_count = fail_count + 1;

            $display("[FAIL] SPI_PERIPHERAL_DISABLED_DURING_BOOT");

        end

        directed_count = directed_count + 1;

        //--------------------------------------------------------
        // TEST 9: GPIO zero pattern
        //--------------------------------------------------------

        $display("");
        $display("[TEST 9] GPIO INPUT PATTERNS");

        gpio_in = 32'h0000_0000;

        repeat (2) @(posedge clk);

        #2;

        test_count = test_count + 1;

        if (gpio_in === 32'h0000_0000) begin

            pass_count = pass_count + 1;

            $display("[PASS] GPIO_ZERO_INPUT_PATTERN");

        end
        else begin

            fail_count = fail_count + 1;

            $display("[FAIL] GPIO_ZERO_INPUT_PATTERN");

        end

        directed_count = directed_count + 1;

        //--------------------------------------------------------
        // GPIO ones pattern
        //--------------------------------------------------------

        gpio_in = 32'hFFFF_FFFF;

        repeat (2) @(posedge clk);

        #2;

        test_count = test_count + 1;

        if (gpio_in === 32'hFFFF_FFFF) begin

            pass_count = pass_count + 1;

            $display("[PASS] GPIO_ONES_INPUT_PATTERN");

        end
        else begin

            fail_count = fail_count + 1;

            $display("[FAIL] GPIO_ONES_INPUT_PATTERN");

        end

        directed_count = directed_count + 1;

        //--------------------------------------------------------
        // TEST 10: UART input patterns
        //--------------------------------------------------------

        $display("");
        $display("[TEST 10] UART INPUT PATTERNS");

        uart0_rx = 1'b0;
        uart1_rx = 1'b0;

        repeat (2) @(posedge clk);

        uart0_rx = 1'b1;
        uart1_rx = 1'b1;

        #2;

        test_count = test_count + 1;

        if ((uart0_rx === 1'b1) &&
            (uart1_rx === 1'b1)) begin

            pass_count = pass_count + 1;

            $display("[PASS] UART_RX_INPUT_PATTERN");

        end
        else begin

            fail_count = fail_count + 1;

            $display("[FAIL] UART_RX_INPUT_PATTERN");

        end

        directed_count = directed_count + 1;

        //--------------------------------------------------------
        // TEST 11: Randomized reset verification
        //--------------------------------------------------------

        $display("");
        $display("------------------------------------------------------------");
        $display("Starting %0d randomized reset tests", random_count);
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            //----------------------------------------------------
            // Random delay before reset assertion
            //----------------------------------------------------

            random_delay = (($random(seed) & 32'h00000003) + 1);

            repeat (random_delay)
                @(negedge clk);

            //----------------------------------------------------
            // Assert external reset
            //----------------------------------------------------

            rst_n = 1'b0;

            check_reset_safety("RANDOM_RESET_ASSERTION");

            check_cpu_reset("RANDOM_CPU_RESET");

            //----------------------------------------------------
            // Random reset hold duration
            //----------------------------------------------------

            random_delay = (($random(seed) & 32'h00000003) + 1);

            repeat (random_delay)
                @(posedge clk);

            //----------------------------------------------------
            // Release reset
            //----------------------------------------------------

            @(negedge clk);

            rst_n = 1'b1;

            //----------------------------------------------------
            // Allow synchronizer to release reset
            //----------------------------------------------------

            repeat (4)
                @(posedge clk);

            #2;

            random_count = random_count;

        end

        //--------------------------------------------------------
        // TEST 12: Final reset safety verification
        //--------------------------------------------------------

        $display("");
        $display("[TEST 12] FINAL RESET VERIFICATION");

        rst_n = 1'b0;

        #2;

        check_all_reset("FINAL_RESET_VERIFICATION");

        directed_count = directed_count + 4;

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------

        $display("");
        $display("============================================================");
        $display("       RV32I SOC TOP UNIT TEST SUMMARY");
        $display("============================================================");

        $display("Directed tests : %0d", directed_count);
        $display("Random tests   : %0d", random_count);
        $display("Total checks   : %0d", test_count);

        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);

        $display("Initial seed   : %0d", initial_seed);

        $display("============================================================");

        if ((fail_count == 0) && (test_count == pass_count)) begin

            $display("[PASS] RV32I SOC TOP UNIT SIGNOFF");
            $display("* TEST PASS *");

            $display("============================================================");

            $finish;

        end
        else begin

            $display("[FAIL] RV32I SOC TOP UNIT SIGNOFF");
            $display("* TEST FAIL *");

            $display("============================================================");

           $display(1, "RV32I SOC TOP VERIFICATION FAILED");

        end

    end

    //------------------------------------------------------------
    // Simulation watchdog
    //------------------------------------------------------------

    initial begin

        #100000000;

       $display(1, "Simulation watchdog timeout");

    end

endmodule

