
`timescale 1ns/1ps

// ============================================================================
// Testbench : tb_apb_uart_soc_wrapper
// DUT       : apb_uart_soc_wrapper
//
// Tests:
//   1. Reset and default register values
//   2. SCR register access
//   3. DLAB, DLL and DLM
//   4. Valid register offsets
//   5. Invalid address below UART window
//   6. Invalid address above UART window
//   7. Invalid register offset
//   8. PSTRB = 0000
//   9. PSTRB = 0010
//  10. PSTRB = 0001
//  11. Read operations with different PSTRB values
//  12. Address aliasing
//  13. UART TX
//  14. UART RX loopback
//  15. UART interrupt
//
// ============================================================================

module tb_apb_uart_soc_wrapper;

    parameter [31:0] BASE_ADDR = 32'h1000_3000;

    // Clock and reset
    reg clk;
    reg rst;

    // APB signals
    reg         PSEL;
    reg         PENABLE;
    reg         PWRITE;
    reg  [31:0] PADDR;
    reg  [31:0] PWDATA;
    reg  [3:0]  PSTRB;

    wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;

    // UART signals
    reg  uart_rx;
    wire uart_tx;
    wire uart_irq;

    // DUT
    apb_uart_soc_wrapper #(
        .BASE_ADDR(BASE_ADDR)
    ) DUT (
        .clk      (clk),
        .rst      (rst),
        .PSEL     (PSEL),
        .PENABLE  (PENABLE),
        .PWRITE   (PWRITE),
        .PADDR    (PADDR),
        .PWDATA   (PWDATA),
        .PSTRB    (PSTRB),
        .PRDATA   (PRDATA),
        .PREADY   (PREADY),
        .PSLVERR  (PSLVERR),
        .uart_rx  (uart_rx),
        .uart_tx  (uart_tx),
        .uart_irq (uart_irq)
    );

    // Register offsets
    localparam [31:0] ADDR_RBR_THR_DLL = 32'h00;
    localparam [31:0] ADDR_IER_DLM     = 32'h04;
    localparam [31:0] ADDR_IIR_FCR     = 32'h08;
    localparam [31:0] ADDR_LCR         = 32'h0C;
    localparam [31:0] ADDR_MCR         = 32'h10;
    localparam [31:0] ADDR_LSR         = 32'h14;
    localparam [31:0] ADDR_MSR         = 32'h18;
    localparam [31:0] ADDR_SCR         = 32'h1C;

    // Counters
    integer total_tests;
    integer passed_tests;
    integer failed_tests;
    integer timeout_count;

    reg [31:0] read_value;
    reg        read_error;

    // Clock generation: 100 MHz
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ========================================================================
    // CHECK TASKS
    // ========================================================================

    task check_value;
        input [255:0] test_name;
        input [31:0] actual;
        input [31:0] expected;
        input [31:0] mask;
        begin
            total_tests = total_tests + 1;

            if ((actual & mask) === (expected & mask)) begin
                passed_tests = passed_tests + 1;
                $display("[PASS] %0s | Actual=0x%08h Expected=0x%08h",
                         test_name, actual, expected);
            end
            else begin
                failed_tests = failed_tests + 1;
                $display("[FAIL] %0s | Actual=0x%08h Expected=0x%08h",
                         test_name, actual, expected);
            end
        end
    endtask

    task check_bit;
        input [255:0] test_name;
        input actual;
        input expected;
        begin
            total_tests = total_tests + 1;

            if (actual === expected) begin
                passed_tests = passed_tests + 1;
                $display("[PASS] %0s | Actual=%b Expected=%b",
                         test_name, actual, expected);
            end
            else begin
                failed_tests = failed_tests + 1;
                $display("[FAIL] %0s | Actual=%b Expected=%b",
                         test_name, actual, expected);
            end
        end
    endtask

    // ========================================================================
    // RESET TASK
    // ========================================================================

    task apply_reset;
        begin
            @(negedge clk);

            rst     = 1'b1;
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = 32'h0000_0000;
            PWDATA  = 32'h0000_0000;
            PSTRB   = 4'b0000;
            uart_rx = 1'b1;

            repeat (5) @(posedge clk);

            @(negedge clk);
            rst = 1'b0;

            repeat (5) @(posedge clk);
        end
    endtask

    // ========================================================================
    // APB WRITE TASK
    // ========================================================================

    task apb_write;
        input [31:0] address;
        input [31:0] data;
        input [3:0]  strobe;
        input        expected_error;

        integer wait_count;

        begin
            // Setup phase
            @(negedge clk);

            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b1;
            PADDR   = address;
            PWDATA  = data;
            PSTRB   = strobe;

            // Access phase
            @(negedge clk);
            PENABLE = 1'b1;

            wait_count = 0;

            // Allow combinational response to settle.
            #1;

            while ((PREADY !== 1'b1) && (wait_count < 100)) begin
                @(negedge clk);
                #1;
                wait_count = wait_count + 1;
            end

            if (wait_count >= 100) begin
                total_tests = total_tests + 1;
                failed_tests = failed_tests + 1;
                $display("[FAIL] APB WRITE TIMEOUT at %08h", address);
            end
            else begin
                // Check error during the APB access phase.
                check_bit("APB write PSLVERR",
                          PSLVERR, expected_error);

                @(posedge clk);
            end

            // Return to idle
            @(negedge clk);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = 32'h0000_0000;
            PWDATA  = 32'h0000_0000;
            PSTRB   = 4'b0000;
        end
    endtask

    // ========================================================================
    // APB READ TASK
    // ========================================================================

    task apb_read;
        input  [31:0] address;
        input  [3:0]  strobe;
        output [31:0] data;
        output        error;

        integer wait_count;

        begin
            // Setup phase
            @(negedge clk);

            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = address;
            PWDATA  = 32'h0000_0000;
            PSTRB   = strobe;

            // Access phase
            @(negedge clk);
            PENABLE = 1'b1;

            wait_count = 0;

            #1;

            while ((PREADY !== 1'b1) && (wait_count < 100)) begin
                @(negedge clk);
                #1;
                wait_count = wait_count + 1;
            end

            if (wait_count >= 100) begin
                total_tests = total_tests + 1;
                failed_tests = failed_tests + 1;

                $display("[FAIL] APB READ TIMEOUT at %08h", address);

                data  = 32'hXXXX_XXXX;
                error = 1'b1;
            end
            else begin
                // Sample after combinational logic settles.
                data  = PRDATA;
                error = PSLVERR;

                @(posedge clk);
            end

            // Return to idle
            @(negedge clk);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = 32'h0000_0000;
            PSTRB   = 4'b0000;
        end
    endtask

    // ========================================================================
    // VALID READ AND COMPARE
    // ========================================================================

    task apb_read_check;
        input [255:0] test_name;
        input [31:0] address;
        input [3:0] strobe;
        input [31:0] expected;
        input [31:0] mask;

        reg local_error;

        begin
            apb_read(address, strobe, read_value, local_error);

            check_bit("APB read PSLVERR", local_error, 1'b0);

            check_value(test_name,
                        read_value,
                        expected,
                        mask);
        end
    endtask

    // ========================================================================
    // INVALID READ CHECK
    // ========================================================================

    task apb_invalid_read_check;
        input [255:0] test_name;
        input [31:0] address;

        reg local_error;
        reg [31:0] local_data;

        begin
            apb_read(address, 4'b0001, local_data, local_error);

            check_bit("Invalid read PSLVERR", local_error, 1'b1);

            check_value(test_name,
                        local_data,
                        32'h0000_0000,
                        32'hFFFF_FFFF);
        end
    endtask

    // ========================================================================
    // MAIN TEST SEQUENCE
    // ========================================================================

    initial begin

        total_tests  = 0;
        passed_tests = 0;
        failed_tests = 0;

        rst     = 1'b1;
        PSEL    = 1'b0;
        PENABLE = 1'b0;
        PWRITE  = 1'b0;
        PADDR   = 32'h0000_0000;
        PWDATA  = 32'h0000_0000;
        PSTRB   = 4'b0000;
        uart_rx = 1'b1;

        $display("");
        $display("================================================");
        $display("     APB UART SOC WRAPPER TEST STARTED");
        $display("================================================");

        // ====================================================================
        // TEST 1: RESET AND DEFAULT VALUES
        // ====================================================================

        $display("\n---- TEST 1: RESET AND DEFAULT VALUES ----");

        apply_reset;

        check_bit("UART TX idle after reset", uart_tx, 1'b1);

        apb_read_check("Default LCR",
                       BASE_ADDR + ADDR_LCR,
                       4'b0001,
                       32'h0000_0003,
                       32'h0000_00FF);

        apb_read_check("Default SCR",
                       BASE_ADDR + ADDR_SCR,
                       4'b0001,
                       32'h0000_0000,
                       32'h0000_00FF);

        apb_read_check("Default IER",
                       BASE_ADDR + ADDR_IER_DLM,
                       4'b0001,
                       32'h0000_0000,
                       32'h0000_000F);

        // ====================================================================
        // TEST 2: SCR REGISTER
        // ====================================================================

        $display("\n---- TEST 2: SCR REGISTER ACCESS ----");

        apb_write(BASE_ADDR + ADDR_SCR,
                  32'h0000_00A5, 4'b0001, 1'b0);

        apb_read_check("SCR readback A5",
                       BASE_ADDR + ADDR_SCR,
                       4'b0001,
                       32'h0000_00A5,
                       32'h0000_00FF);

        apb_write(BASE_ADDR + ADDR_SCR,
                  32'h0000_005A, 4'b0001, 1'b0);

        apb_read_check("SCR readback 5A",
                       BASE_ADDR + ADDR_SCR,
                       4'b0001,
                       32'h0000_005A,
                       32'h0000_00FF);

        // ====================================================================
        // TEST 3: DLAB, DLL AND DLM
        // ====================================================================

        $display("\n---- TEST 3: DLAB AND DIVISOR ACCESS ----");

        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_0083, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_RBR_THR_DLL,
                  32'h0000_0034, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_IER_DLM,
                  32'h0000_0012, 4'b0001, 1'b0);

        apb_read_check("DLL readback",
                       BASE_ADDR + ADDR_RBR_THR_DLL,
                       4'b0001,
                       32'h0000_0034,
                       32'h0000_00FF);

        apb_read_check("DLM readback",
                       BASE_ADDR + ADDR_IER_DLM,
                       4'b0001,
                       32'h0000_0012,
                       32'h0000_00FF);

        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_0003, 4'b0001, 1'b0);

        apb_read_check("IER remains zero",
                       BASE_ADDR + ADDR_IER_DLM,
                       4'b0001,
                       32'h0000_0000,
                       32'h0000_000F);

        // ====================================================================
        // TEST 4: VALID REGISTER OFFSETS
        // ====================================================================

        $display("\n---- TEST 4: VALID REGISTER OFFSETS ----");

        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_001B, 4'b0001, 1'b0);

        apb_read_check("Valid LCR",
                       BASE_ADDR + ADDR_LCR,
                       4'b0001,
                       32'h0000_001B,
                       32'h0000_00FF);

        apb_write(BASE_ADDR + ADDR_MCR,
                  32'h0000_000B, 4'b0001, 1'b0);

        apb_read_check("Valid MCR",
                       BASE_ADDR + ADDR_MCR,
                       4'b0001,
                       32'h0000_000B,
                       32'h0000_001F);

        apb_write(BASE_ADDR + ADDR_IIR_FCR,
                  32'h0000_0001, 4'b0001, 1'b0);

        apb_read_check("Valid IIR/FCR",
                       BASE_ADDR + ADDR_IIR_FCR,
                       4'b0001,
                       32'h0000_00C1,
                       32'h0000_00C0);

        // MSR: verify access without assuming modem status reset values.
        apb_read(BASE_ADDR + ADDR_MSR,
                 4'b0001,
                 read_value,
                 read_error);

        check_bit("Valid MSR access", read_error, 1'b0);

        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_0003, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_MCR,
                  32'h0000_0000, 4'b0001, 1'b0);

        // ====================================================================
        // TEST 5: ADDRESS BELOW WINDOW
        // ====================================================================

        $display("\n---- TEST 5: ADDRESS BELOW WINDOW ----");

        apb_invalid_read_check("Below-window PRDATA",
                               BASE_ADDR - 32'h0000_0004);

        // ====================================================================
        // TEST 6: ADDRESS ABOVE WINDOW
        // ====================================================================

        $display("\n---- TEST 6: ADDRESS ABOVE WINDOW ----");

        apb_invalid_read_check("Above-window PRDATA",
                               BASE_ADDR + 32'h0000_1000);

        // ====================================================================
        // TEST 7: INVALID OFFSET
        // ====================================================================

        $display("\n---- TEST 7: INVALID REGISTER OFFSET ----");

        apb_invalid_read_check("Invalid offset PRDATA",
                               BASE_ADDR + 32'h0000_0020);

        apb_write(BASE_ADDR + 32'h0000_0020,
                  32'h1234_5678,
                  4'b0001,
                  1'b1);

        // ====================================================================
        // TEST 8: PSTRB = 0000
        // ====================================================================

        $display("\n---- TEST 8: PSTRB = 0000 ----");

        apb_write(BASE_ADDR + ADDR_SCR,
                  32'h0000_00FF,
                  4'b0000,
                  1'b1);

        apb_read_check("SCR unchanged after rejected write",
                       BASE_ADDR + ADDR_SCR,
                       4'b0001,
                       32'h0000_005A,
                       32'h0000_00FF);

        // ====================================================================
        // TEST 9: PSTRB = 0010
        // ====================================================================

        $display("\n---- TEST 9: PSTRB = 0010 ----");

        apb_write(BASE_ADDR + ADDR_SCR,
                  32'h0000_00CC,
                  4'b0010,
                  1'b1);

        apb_read_check("SCR unchanged after lane-1 write",
                       BASE_ADDR + ADDR_SCR,
                       4'b0001,
                       32'h0000_005A,
                       32'h0000_00FF);

        // ====================================================================
        // TEST 10: PSTRB = 0001
        // ====================================================================

        $display("\n---- TEST 10: PSTRB = 0001 ----");

        apb_write(BASE_ADDR + ADDR_SCR,
                  32'h0000_00C3,
                  4'b0001,
                  1'b0);

        apb_read_check("SCR updated with lane-0 write",
                       BASE_ADDR + ADDR_SCR,
                       4'b0001,
                       32'h0000_00C3,
                       32'h0000_00FF);

        // ====================================================================
        // TEST 11: READ OPERATIONS IGNORE PSTRB
        // ====================================================================

        $display("\n---- TEST 11: READ OPERATIONS IGNORE PSTRB ----");

        apb_read_check("Read with PSTRB 0000",
                       BASE_ADDR + ADDR_SCR,
                       4'b0000,
                       32'h0000_00C3,
                       32'h0000_00FF);

        apb_read_check("Read with PSTRB 0010",
                       BASE_ADDR + ADDR_SCR,
                       4'b0010,
                       32'h0000_00C3,
                       32'h0000_00FF);

        apb_read_check("Read with PSTRB 1111",
                       BASE_ADDR + ADDR_SCR,
                       4'b1111,
                       32'h0000_00C3,
                       32'h0000_00FF);

        // ====================================================================
        // TEST 12: ADDRESS ALIASING
        // ====================================================================

        $display("\n---- TEST 12: ADDRESS ALIASING ----");

        apb_write(BASE_ADDR + 32'h0000_0100,
                  32'h0000_00AA,
                  4'b0001,
                  1'b1);

        apb_read_check("SCR unchanged after alias access",
                       BASE_ADDR + ADDR_SCR,
                       4'b0001,
                       32'h0000_00C3,
                       32'h0000_00FF);

        // ====================================================================
        // TEST 13: UART TX
        // ====================================================================

        $display("\n---- TEST 13: UART TX CONNECTIVITY ----");

        apply_reset;

        // Configure divisor = 1, 8N1.
        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_0083, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_RBR_THR_DLL,
                  32'h0000_0001, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_IER_DLM,
                  32'h0000_0000, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_0003, 4'b0001, 1'b0);

        check_bit("TX idle before transmission", uart_tx, 1'b1);

        apb_write(BASE_ADDR + ADDR_RBR_THR_DLL,
                  32'h0000_00A5, 4'b0001, 1'b0);

        // Detect start bit.
        timeout_count = 0;

        while ((uart_tx !== 1'b0) && (timeout_count < 10000)) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        if (timeout_count < 10000)
            check_bit("UART TX start bit", uart_tx, 1'b0);
        else begin
            total_tests = total_tests + 1;
            failed_tests = failed_tests + 1;
            $display("[FAIL] UART TX start bit timeout");
        end

        // Divisor 1: allow enough time for a complete 8N1 frame.
        // This avoids treating a data-bit high level as frame completion.
        repeat (3000) @(posedge clk);

        // Read LSR after allowing the complete frame to finish.
        apb_read(BASE_ADDR + ADDR_LSR,
                 4'b0001,
                 read_value,
                 read_error);

        check_bit("LSR read successful", read_error, 1'b0);

        check_value("LSR THRE after TX",
                    read_value,
                    32'h0000_0020,
                    32'h0000_0020);

        check_value("LSR TEMT after TX",
                    read_value,
                    32'h0000_0040,
                    32'h0000_0040);

        check_bit("UART TX idle after complete frame",
                  uart_tx, 1'b1);

        // ====================================================================
        // TEST 14: UART RX LOOPBACK
        // ====================================================================

        $display("\n---- TEST 14: UART RX LOOPBACK ----");

        apply_reset;

        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_0083, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_RBR_THR_DLL,
                  32'h0000_0001, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_IER_DLM,
                  32'h0000_0000, 4'b0001, 1'b0);

        apb_write(BASE_ADDR + ADDR_LCR,
                  32'h0000_0003, 4'b0001, 1'b0);

        // Enable FIFO.
        apb_write(BASE_ADDR + ADDR_IIR_FCR,
                  32'h0000_0001, 4'b0001, 1'b0);

        // Enable internal loopback.
        apb_write(BASE_ADDR + ADDR_MCR,
                  32'h0000_0010, 4'b0001, 1'b0);

        // Transmit byte.
        apb_write(BASE_ADDR + ADDR_RBR_THR_DLL,
                  32'h0000_005A, 4'b0001, 1'b0);

        // Poll LSR data-ready.
        timeout_count = 0;
        read_value = 32'h0000_0000;

        while ((read_value[0] !== 1'b1) &&
               (timeout_count < 100000)) begin

            apb_read(BASE_ADDR + ADDR_LSR,
                     4'b0001,
                     read_value,
                     read_error);

            timeout_count = timeout_count + 1;
        end

        if (timeout_count < 100000) begin

            check_bit("RX data ready",
                      read_value[0], 1'b1);

            apb_read(BASE_ADDR + ADDR_RBR_THR_DLL,
                     4'b0001,
                     read_value,
                     read_error);

            check_bit("RBR read successful", read_error, 1'b0);

            check_value("Loopback received byte",
                        read_value,
                        32'h0000_005A,
                        32'h0000_00FF);
        end
        else begin
            total_tests = total_tests + 1;
            failed_tests = failed_tests + 1;
            $display("[FAIL] UART RX loopback timeout");
        end

        // ====================================================================
        // TEST 15: UART INTERRUPT
        // ====================================================================

        $display("\n---- TEST 15: UART INTERRUPT ----");

        apply_reset;

        // Enable THRE interrupt.
        apb_write(BASE_ADDR + ADDR_IER_DLM,
                  32'h0000_0002, 4'b0001, 1'b0);

        repeat (5) @(posedge clk);

        check_bit("UART IRQ asserted",
                  uart_irq, 1'b1);

        // Disable interrupt.
        apb_write(BASE_ADDR + ADDR_IER_DLM,
                  32'h0000_0000, 4'b0001, 1'b0);

        repeat (5) @(posedge clk);

        check_bit("UART IRQ deasserted",
                  uart_irq, 1'b0);

        // ====================================================================
        // FINAL SUMMARY
        // ====================================================================

        repeat (5) @(posedge clk);

        $display("");
        $display("================================================");
        $display("       APB UART SOC WRAPPER TEST SUMMARY");
        $display("================================================");

        $display("Total tests  : %0d", total_tests);
        $display("Passed tests : %0d", passed_tests);
        $display("Failed tests : %0d", failed_tests);

        $display("================================================");

        if (failed_tests == 0)
            $display("          ALL TESTS PASSED");
        else
            $display("          TEST FAILED");

        $display("================================================");

        $finish;
    end

    // ========================================================================
    // GLOBAL SIMULATION TIMEOUT
    // ========================================================================

    initial begin
        #50000000;

        $display("[FATAL] Simulation timeout");
        $display("Total=%0d Passed=%0d Failed=%0d",
                 total_tests, passed_tests, failed_tests);

        $finish;
    end

endmodule

