
`timescale 1ns/1ps

// =============================================================================
// Testbench : tb_uart16550_apb
// DUT       : uart16550_apb
//
// Tests:
//   1. Reset and default register values
//   2. APB register read/write operations
//   3. DLAB and divisor latch access
//   4. IER read/write
//   5. FCR FIFO enable, trigger selection and reset pulses
//   6. LCR configuration
//   7. MCR outputs and loopback output behavior
//   8. MSR modem status and delta-bit clearing
//   9. LSR default status
//  10. THRE interrupt generation
//  11. Invalid/read-only register accesses
//
// Note:
//   uart16550_core must be compiled along with this testbench.
// =============================================================================

module tb_uart16550_apb;

    parameter ADDR_WIDTH = 8;
    parameter FIFO_DEPTH = 16;

    // -------------------------------------------------------------------------
    // Clock and reset
    // -------------------------------------------------------------------------
    reg PCLK;
    reg PRESETn;

    initial begin
        PCLK = 1'b0;
        forever #5 PCLK = ~PCLK;
    end

    // -------------------------------------------------------------------------
    // APB signals
    // -------------------------------------------------------------------------
    reg                  PSEL;
    reg                  PENABLE;
    reg                  PWRITE;
    reg  [ADDR_WIDTH-1:0] PADDR;
    reg  [31:0]          PWDATA;

    wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;

    // -------------------------------------------------------------------------
    // UART and modem signals
    // -------------------------------------------------------------------------
    wire uart_txd;
    reg  uart_rxd;

    wire uart_rts_n;
    wire uart_dtr_n;
    wire uart_out1_n;
    wire uart_out2_n;

    reg uart_cts_n;
    reg uart_dsr_n;
    reg uart_ri_n;
    reg uart_dcd_n;

    wire uart_irq;

    // -------------------------------------------------------------------------
    // DUT
    // -------------------------------------------------------------------------
    uart16550_apb #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .FIFO_DEPTH (FIFO_DEPTH)
    ) DUT (
        .PCLK       (PCLK),
        .PRESETn    (PRESETn),

        .PSEL       (PSEL),
        .PENABLE    (PENABLE),
        .PWRITE     (PWRITE),
        .PADDR      (PADDR),
        .PWDATA     (PWDATA),
        .PRDATA     (PRDATA),
        .PREADY     (PREADY),
        .PSLVERR    (PSLVERR),

        .uart_txd   (uart_txd),
        .uart_rxd   (uart_rxd),

        .uart_rts_n (uart_rts_n),
        .uart_dtr_n (uart_dtr_n),
        .uart_out1_n(uart_out1_n),
        .uart_out2_n(uart_out2_n),

        .uart_cts_n (uart_cts_n),
        .uart_dsr_n (uart_dsr_n),
        .uart_ri_n  (uart_ri_n),
        .uart_dcd_n (uart_dcd_n),

        .uart_irq   (uart_irq)
    );

    // -------------------------------------------------------------------------
    // Register addresses
    // -------------------------------------------------------------------------
    localparam ADDR_RBR_THR_DLL = 8'h00;
    localparam ADDR_IER_DLM     = 8'h04;
    localparam ADDR_IIR_FCR     = 8'h08;
    localparam ADDR_LCR         = 8'h0C;
    localparam ADDR_MCR         = 8'h10;
    localparam ADDR_LSR         = 8'h14;
    localparam ADDR_MSR         = 8'h18;
    localparam ADDR_SCR         = 8'h1C;

    // -------------------------------------------------------------------------
    // Test counters
    // -------------------------------------------------------------------------
    integer total_tests;
    integer passed_tests;
    integer failed_tests;

    integer seed;
    integer i;

    reg [31:0] read_value;

    // -------------------------------------------------------------------------
    // Test reporting
    // -------------------------------------------------------------------------
    task check_value;
        input [255:0] test_name;
        input [31:0] actual;
        input [31:0] expected;
        input [31:0] mask;
        begin
            total_tests = total_tests + 1;

            if ((actual & mask) === (expected & mask)) begin
                passed_tests = passed_tests + 1;
                $display("[PASS] %0s | Actual=0x%08h Expected=0x%08h Mask=0x%08h",
                         test_name, actual, expected, mask);
            end
            else begin
                failed_tests = failed_tests + 1;
                $display("[FAIL] %0s | Actual=0x%08h Expected=0x%08h Mask=0x%08h",
                         test_name, actual, expected, mask);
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

    // -------------------------------------------------------------------------
    // APB write task
    //
    // Setup phase:
    //   PSEL=1, PENABLE=0
    //
    // Access phase:
    //   PSEL=1, PENABLE=1
    //
    // Waits for PREADY before completing the transfer.
    // -------------------------------------------------------------------------
    task apb_write;
        input [ADDR_WIDTH-1:0] address;
        input [31:0] data;
        integer timeout_count;
        begin
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b1;
            PADDR   = address;
            PWDATA  = data;

            @(negedge PCLK);
            PENABLE = 1'b1;

            timeout_count = 0;

            while (PREADY !== 1'b1 && timeout_count < 100) begin
                @(negedge PCLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100) begin
                $display("[FAIL] APB WRITE TIMEOUT at address 0x%02h",
                         address);
                failed_tests = failed_tests + 1;
                total_tests  = total_tests + 1;
            end
            else begin
                @(posedge PCLK);
            end

            @(negedge PCLK);
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = {ADDR_WIDTH{1'b0}};
            PWDATA  = 32'h0000_0000;
        end
    endtask

    // -------------------------------------------------------------------------
    // APB read task
    // -------------------------------------------------------------------------
    task apb_read;
        input  [ADDR_WIDTH-1:0] address;
        output [31:0] data;
        integer timeout_count;
        begin
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = address;
            PWDATA  = 32'h0000_0000;

            @(negedge PCLK);
            PENABLE = 1'b1;

            timeout_count = 0;

            while (PREADY !== 1'b1 && timeout_count < 100) begin
                @(negedge PCLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100) begin
                $display("[FAIL] APB READ TIMEOUT at address 0x%02h",
                         address);
                failed_tests = failed_tests + 1;
                total_tests  = total_tests + 1;
                data = 32'hXXXX_XXXX;
            end
            else begin
                // PRDATA is combinationally valid during the access phase.
                #1 data = PRDATA;
                @(posedge PCLK);
            end

            @(negedge PCLK);
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = {ADDR_WIDTH{1'b0}};
        end
    endtask

    // -------------------------------------------------------------------------
    // APB read and compare
    // -------------------------------------------------------------------------
    task apb_read_check;
        input [255:0] test_name;
        input [ADDR_WIDTH-1:0] address;
        input [31:0] expected;
        input [31:0] mask;
        begin
            apb_read(address, read_value);
            check_value(test_name, read_value, expected, mask);
        end
    endtask

    // -------------------------------------------------------------------------
    // Reset task
    // -------------------------------------------------------------------------
    task apply_reset;
        begin
            @(negedge PCLK);
            PRESETn = 1'b0;

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = {ADDR_WIDTH{1'b0}};
            PWDATA  = 32'h0000_0000;

            uart_rxd = 1'b1;

            uart_cts_n = 1'b1;
            uart_dsr_n = 1'b1;
            uart_ri_n  = 1'b1;
            uart_dcd_n = 1'b1;

            repeat (5) @(posedge PCLK);

            @(negedge PCLK);
            PRESETn = 1'b1;

            repeat (3) @(posedge PCLK);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin

        total_tests  = 0;
        passed_tests = 0;
        failed_tests = 0;

        seed = 32'h1234_5678;

        if ($value$plusargs("SEED=%d", seed))
            $display("[INFO] Random seed = %0d", seed);

        $display("");
        $display("====================================================");
        $display("       UART16550 APB TESTBENCH STARTED");
        $display("====================================================");

        // Initial values
        PRESETn = 1'b0;

        PSEL    = 1'b0;
        PENABLE = 1'b0;
        PWRITE  = 1'b0;
        PADDR   = {ADDR_WIDTH{1'b0}};
        PWDATA  = 32'h0000_0000;

        uart_rxd = 1'b1;

        uart_cts_n = 1'b1;
        uart_dsr_n = 1'b1;
        uart_ri_n  = 1'b1;
        uart_dcd_n = 1'b1;

        // =====================================================================
        // TEST 1: RESET
        // =====================================================================
        $display("");
        $display("---- TEST 1: RESET AND DEFAULT VALUES ----");

        apply_reset;
        apb_read_check("Default LCR = 8N1",
                       ADDR_LCR, 32'h0000_0003, 32'h0000_00FF);

        apb_read_check("Default IER = 0",
                       ADDR_IER_DLM, 32'h0000_0000, 32'h0000_000F);

        apb_read_check("Default MCR = 0",
                       ADDR_MCR, 32'h0000_0000, 32'h0000_001F);

        apb_read_check("Default SCR = 0",
                       ADDR_SCR, 32'h0000_0000, 32'h0000_00FF);

        // Enable DLAB to access DLL.
apb_write(ADDR_LCR, 32'h0000_0083);

apb_read_check("Default DLL = 1",
               ADDR_RBR_THR_DLL, 32'h0000_0001, 32'h0000_00FF);

// Restore normal register access.
apb_write(ADDR_LCR, 32'h0000_0003);

        // LSR: THRE=1 and TEMT=1 after reset.
        apb_read_check("Default LSR THRE and TEMT",
                       ADDR_LSR, 32'h0000_0060, 32'h0000_0060);

        check_bit("UART TX idle high", uart_txd, 1'b1);
        check_bit("UART IRQ inactive after reset", uart_irq, 1'b0);

        // =====================================================================
        // TEST 2: SCR REGISTER
        // =====================================================================
        $display("");
        $display("---- TEST 2: SCRATCH REGISTER ----");

        apb_write(ADDR_SCR, 32'h0000_00A5);

        apb_read_check("SCR write/read A5",
                       ADDR_SCR, 32'h0000_00A5, 32'h0000_00FF);

        apb_write(ADDR_SCR, 32'h0000_005A);

        apb_read_check("SCR write/read 5A",
                       ADDR_SCR, 32'h0000_005A, 32'h0000_00FF);

        // =====================================================================
        // TEST 3: LCR REGISTER
        // =====================================================================
        $display("");
        $display("---- TEST 3: LINE CONTROL REGISTER ----");

        apb_write(ADDR_LCR, 32'h0000_0000);
        apb_read_check("LCR 5-bit configuration",
                       ADDR_LCR, 32'h0000_0000, 32'h0000_00FF);

        apb_write(ADDR_LCR, 32'h0000_0001);
        apb_read_check("LCR 6-bit configuration",
                       ADDR_LCR, 32'h0000_0001, 32'h0000_00FF);

        apb_write(ADDR_LCR, 32'h0000_0002);
        apb_read_check("LCR 7-bit configuration",
                       ADDR_LCR, 32'h0000_0002, 32'h0000_00FF);

        apb_write(ADDR_LCR, 32'h0000_0003);
        apb_read_check("LCR 8-bit configuration",
                       ADDR_LCR, 32'h0000_0003, 32'h0000_00FF);

        apb_write(ADDR_LCR, 32'h0000_001B);
        apb_read_check("LCR parity and stop configuration",
                       ADDR_LCR, 32'h0000_001B, 32'h0000_00FF);

        // Restore 8N1.
        apb_write(ADDR_LCR, 32'h0000_0003);

        // =====================================================================
        // TEST 4: DLAB AND DIVISOR REGISTERS
        // =====================================================================
        $display("");
        $display("---- TEST 4: DLAB AND DIVISOR LATCH ----");

        // Enable DLAB.
        apb_write(ADDR_LCR, 32'h0000_0083);

        // Write DLL.
        apb_write(ADDR_RBR_THR_DLL, 32'h0000_0034);

        // Write DLM.
        apb_write(ADDR_IER_DLM, 32'h0000_0012);

        apb_read_check("Read DLL",
                       ADDR_RBR_THR_DLL, 32'h0000_0034, 32'h0000_00FF);

        apb_read_check("Read DLM",
                       ADDR_IER_DLM, 32'h0000_0012, 32'h0000_00FF);

        // Disable DLAB.
        apb_write(ADDR_LCR, 32'h0000_0003);

        // IER should still be zero; DLM write must not modify IER.
        apb_read_check("IER unchanged after DLM write",
                       ADDR_IER_DLM, 32'h0000_0000, 32'h0000_000F);

        // Restore a small divisor for subsequent UART operation.
        apb_write(ADDR_LCR, 32'h0000_0083);
        apb_write(ADDR_RBR_THR_DLL, 32'h0000_0001);
        apb_write(ADDR_IER_DLM, 32'h0000_0000);
        apb_write(ADDR_LCR, 32'h0000_0003);

        // =====================================================================
        // TEST 5: IER REGISTER
        // =====================================================================
        $display("");
        $display("---- TEST 5: INTERRUPT ENABLE REGISTER ----");

        apb_write(ADDR_IER_DLM, 32'h0000_000F);

        apb_read_check("IER all interrupt enables",
                       ADDR_IER_DLM, 32'h0000_000F, 32'h0000_000F);

        apb_write(ADDR_IER_DLM, 32'h0000_0005);

        apb_read_check("IER RDA and RLS enables",
                       ADDR_IER_DLM, 32'h0000_0005, 32'h0000_000F);

        apb_write(ADDR_IER_DLM, 32'h0000_0000);

        apb_read_check("IER cleared",
                       ADDR_IER_DLM, 32'h0000_0000, 32'h0000_000F);

        // =====================================================================
        // TEST 6: FCR REGISTER
        // =====================================================================
        $display("");
        $display("---- TEST 6: FIFO CONTROL REGISTER ----");

        // FIFO disabled.
        apb_write(ADDR_IIR_FCR, 32'h0000_0000);

        apb_read_check("IIR FIFO bits disabled",
                       ADDR_IIR_FCR, 32'h0000_0001, 32'h0000_00C0);

        // FIFO enabled, trigger level 1.
        apb_write(ADDR_IIR_FCR, 32'h0000_0001);

        apb_read_check("IIR FIFO bits enabled",
                       ADDR_IIR_FCR, 32'h0000_00C1, 32'h0000_00C0);

        // FIFO enabled, trigger level 4.
        apb_write(ADDR_IIR_FCR, 32'h0000_0041);

        apb_read_check("FCR trigger level 4 selected",
                       ADDR_IIR_FCR, 32'h0000_00C1, 32'h0000_00C0);

        // FIFO enabled, trigger level 8.
        apb_write(ADDR_IIR_FCR, 32'h0000_0081);

        apb_read_check("FCR trigger level 8 selected",
                       ADDR_IIR_FCR, 32'h0000_00C1, 32'h0000_00C0);

        // FIFO enabled, trigger level 14.
        apb_write(ADDR_IIR_FCR, 32'h0000_00C1);

        apb_read_check("FCR trigger level 14 selected",
                       ADDR_IIR_FCR, 32'h0000_00C1, 32'h0000_00C0);

        // Exercise RX and TX FIFO reset pulse generation.
        apb_write(ADDR_IIR_FCR, 32'h0000_0007);

        // Reset pulses are one-cycle pulses; after the APB transfer they
        // should have returned low.
        @(posedge PCLK);
        #1;
        check_bit("RX FIFO reset pulse deasserted",
                  DUT.rx_fifo_reset_pulse, 1'b0);

        check_bit("TX FIFO reset pulse deasserted",
                  DUT.tx_fifo_reset_pulse, 1'b0);

        // =====================================================================
        // TEST 7: MCR REGISTER AND OUTPUT PINS
        // =====================================================================
        $display("");
        $display("---- TEST 7: MODEM CONTROL REGISTER ----");

        // DTR=1, RTS=1, OUT1=0, OUT2=1, LOOP=0.
        apb_write(ADDR_MCR, 32'h0000_000B);

        apb_read_check("MCR write/read",
                       ADDR_MCR, 32'h0000_000B, 32'h0000_001F);

        check_bit("DTR active-low output",
                  uart_dtr_n, 1'b0);

        check_bit("RTS active-low output",
                  uart_rts_n, 1'b0);

        check_bit("OUT1 active-low output",
                  uart_out1_n, 1'b1);

        check_bit("OUT2 active-low output",
                  uart_out2_n, 1'b0);

        // Enable loopback.
        apb_write(ADDR_MCR, 32'h0000_001F);

        apb_read_check("MCR loopback enabled",
                       ADDR_MCR, 32'h0000_001F, 32'h0000_001F);

        check_bit("DTR deasserted externally in loopback",
                  uart_dtr_n, 1'b1);

        check_bit("RTS deasserted externally in loopback",
                  uart_rts_n, 1'b1);

        check_bit("OUT1 deasserted externally in loopback",
                  uart_out1_n, 1'b1);

        check_bit("OUT2 deasserted externally in loopback",
                  uart_out2_n, 1'b1);

        // Disable loopback.
        apb_write(ADDR_MCR, 32'h0000_0000);

        // =====================================================================
        // TEST 8: MODEM STATUS REGISTER
        // =====================================================================
        $display("");
        $display("---- TEST 8: MODEM STATUS REGISTER ----");

        // External active-low inputs:
        // CTS=1, DSR=1, RI=0, DCD=1.
        // Therefore modem status high nibble = 1011.


// Clear any stale modem delta bits generated during
// the previous MCR loopback test.
apb_read(ADDR_MSR, read_value);

repeat (2) @(posedge PCLK);
        @(negedge PCLK);
        uart_cts_n = 1'b0;
        uart_dsr_n = 1'b0;
        uart_ri_n  = 1'b1;
        uart_dcd_n = 1'b0;

        repeat (3) @(posedge PCLK);

        apb_read(ADDR_MSR, read_value);

        check_value("MSR current modem status",
                    read_value, 32'h0000_00B0, 32'h0000_00F0);

        // Delta bits should have been set by the input transitions.
        check_value("MSR delta bits after modem transitions",
                    read_value, 32'h0000_000B, 32'h0000_000F);

        // Reading MSR clears delta bits.
        apb_read(ADDR_MSR, read_value);

        check_value("MSR delta bits cleared after read",
                    read_value, 32'h0000_0000, 32'h0000_000F);

        // Change RI from low to high, then high to low.
        // Only the high-to-low transition sets TERI.
        @(negedge PCLK);
        uart_ri_n = 1'b0;
        repeat (3) @(posedge PCLK);

        @(negedge PCLK);
        uart_ri_n = 1'b1;
        repeat (3) @(posedge PCLK);

        apb_read(ADDR_MSR, read_value);

        check_value("MSR TERI trailing-edge detection",
                    read_value, 32'h0000_0004, 32'h0000_0004);

        // Clear delta bits.
        apb_read(ADDR_MSR, read_value);

        // =====================================================================
        // TEST 9: LSR DEFAULT STATUS
        // =====================================================================
        $display("");
        $display("---- TEST 9: LINE STATUS REGISTER ----");

        // Disable IER and clear FIFO state.
        apb_write(ADDR_IER_DLM, 32'h0000_0000);
        apb_write(ADDR_IIR_FCR, 32'h0000_0007);

        repeat (3) @(posedge PCLK);

        apb_read(ADDR_LSR, read_value);

        check_value("LSR no RX data and no errors",
                    read_value, 32'h0000_0060, 32'h0000_001F);

        check_bit("LSR THRE set",
                  read_value[5], 1'b1);

        check_bit("LSR TEMT set",
                  read_value[6], 1'b1);

        // =====================================================================
        // TEST 10: THRE INTERRUPT
        // =====================================================================
        $display("");
        $display("---- TEST 10: THRE INTERRUPT ----");

        // Ensure TX FIFO is empty.
        apb_write(ADDR_IER_DLM, 32'h0000_0000);
        apb_write(ADDR_IIR_FCR, 32'h0000_0007);

        repeat (3) @(posedge PCLK);

        // Enable THRE interrupt.
        apb_write(ADDR_IER_DLM, 32'h0000_0002);

        repeat (2) @(posedge PCLK);

        check_bit("THRE interrupt asserted when TX FIFO empty",
                  uart_irq, 1'b1);

        apb_read(ADDR_IIR_FCR, read_value);

        check_value("IIR reports THRE interrupt",
                    read_value, 32'h0000_0002, 32'h0000_000F);

        // Disable THRE interrupt.
        apb_write(ADDR_IER_DLM, 32'h0000_0000);

        repeat (2) @(posedge PCLK);

        check_bit("IRQ inactive after disabling THRE interrupt",
                  uart_irq, 1'b0);

        // =====================================================================
        // TEST 11: READ-ONLY AND INVALID REGISTER WRITES
        // =====================================================================
        $display("");
        $display("---- TEST 11: READ-ONLY AND INVALID REGISTERS ----");

        // Write to LSR address; should not alter LSR status.
        apb_write(ADDR_LSR, 32'h0000_00FF);

        apb_read(ADDR_LSR, read_value);

        check_value("LSR ignores write operation",
                    read_value, 32'h0000_0060, 32'h0000_001F);

        // Write to MSR address; should not alter modem status.
        apb_write(ADDR_MSR, 32'h0000_00FF);

        apb_read(ADDR_MSR, read_value);

        check_value("MSR ignores write operation",
                    read_value, 32'h0000_00B0, 32'h0000_00F0);

        // Write to IIR/FCR address is FCR behavior, not an IIR write.
        // The following write disables FIFO.
        apb_write(ADDR_IIR_FCR, 32'h0000_0000);

        apb_read_check("FCR write updates FIFO enable",
                       ADDR_IIR_FCR, 32'h0000_0001, 32'h0000_00C0);

        // Invalid address should return zero.
        apb_read_check("Invalid address returns zero",
                       8'h20, 32'h0000_0000, 32'hFFFF_FFFF);

        // =====================================================================
        // TEST 12: RANDOM SCR REGISTER ACCESS
        // =====================================================================
        $display("");
        $display("---- TEST 12: RANDOM SCR REGISTER ACCESS ----");

        for (i = 0; i < 20; i = i + 1) begin
            seed = $random(seed);

            apb_write(ADDR_SCR, {24'h0, seed[7:0]});

            apb_read(ADDR_SCR, read_value);

            check_value("Random SCR read/write",
                        read_value,
                        {24'h0, seed[7:0]},
                        32'h0000_00FF);
        end

        // =====================================================================
        // FINAL SUMMARY
        // =====================================================================
        repeat (5) @(posedge PCLK);

        $display("");
        $display("====================================================");
        $display("           UART16550 APB TEST SUMMARY");
        $display("====================================================");
        $display("Total tests  : %0d", total_tests);
        $display("Passed tests : %0d", passed_tests);
        $display("Failed tests : %0d", failed_tests);
        $display("====================================================");

        if (failed_tests == 0) begin
            $display("                 ALL TESTS PASSED");
        end
        else begin
            $display("                 TEST FAILED");
        end

        $display("====================================================");

        $finish;
    end

    // -------------------------------------------------------------------------
    // Global timeout
    // -------------------------------------------------------------------------
    initial begin
        #5000000;
        $display("[FATAL] Simulation timeout!");
        $finish;
    end

endmodule

