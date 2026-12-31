
`timescale 1ns/1ps

// =============================================================================
// Testbench : tb_uart16550_core
// DUT       : uart16550_core
//
// Tests:
//   1. Reset and default FIFO status
//   2. TX serial transmission (8N1)
//   3. RX serial reception (8N1)
//   4. Internal loopback transmission and reception
//   5. RX FIFO trigger-level operation
//   6. RX FIFO reset
//   7. TX FIFO reset
//   8. TX idle and TEMT status
//   9. RX error outputs in normal operation
//
// Note:
//   Compile this testbench with:
//     uart16550_core.v
//     uart_baud_gen_dyn.v
//     uart_tx_engine.v
//     uart_rx_engine.v
//     sync_fifo.v
//
//   This testbench uses the internal baud_tick_x16 signal for serial
//   bit timing. The default divisor is 1.
// =============================================================================

module tb_uart16550_core;

    parameter FIFO_DEPTH = 16;

    // -------------------------------------------------------------------------
    // Clock and reset
    // -------------------------------------------------------------------------
    reg clk;
    reg rst_n;

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // -------------------------------------------------------------------------
    // DUT input signals
    // -------------------------------------------------------------------------
    reg [15:0] divisor;

    reg [1:0] word_len;
    reg       stop_bits2;
    reg       parity_en;
    reg       parity_even;
    reg       parity_stick;
    reg       break_ctrl;

    reg       loopback_en;

    reg       tx_fifo_reset;
    reg       rx_fifo_reset;
    reg [4:0] rx_trigger_level;

    reg [7:0] tx_wr_data;
    reg       tx_wr_en;

    reg       rx_rd_en;

    reg       uart_rxd;

    // -------------------------------------------------------------------------
    // DUT output signals
    // -------------------------------------------------------------------------
    wire       tx_fifo_full;
    wire       tx_fifo_empty;
    wire [4:0] tx_fifo_count;
    wire       tx_idle_line;

    wire [7:0] rx_rd_data;
    wire       rx_fifo_full;
    wire       rx_fifo_empty;
    wire [4:0] rx_fifo_count;
    wire       rx_at_trigger;

    wire rx_parity_error;
    wire rx_framing_error;
    wire rx_break_detect;
    wire rx_overrun_error;

    wire uart_txd;

    // -------------------------------------------------------------------------
    // DUT
    // -------------------------------------------------------------------------
    uart16550_core #(
        .FIFO_DEPTH (FIFO_DEPTH)
    ) DUT (
        .clk               (clk),
        .rst_n             (rst_n),

        .divisor           (divisor),

        .word_len          (word_len),
        .stop_bits2        (stop_bits2),
        .parity_en         (parity_en),
        .parity_even       (parity_even),
        .parity_stick      (parity_stick),
        .break_ctrl        (break_ctrl),

        .loopback_en       (loopback_en),

        .tx_fifo_reset     (tx_fifo_reset),
        .rx_fifo_reset     (rx_fifo_reset),
        .rx_trigger_level  (rx_trigger_level),

        .tx_wr_data        (tx_wr_data),
        .tx_wr_en          (tx_wr_en),
        .tx_fifo_full      (tx_fifo_full),
        .tx_fifo_empty     (tx_fifo_empty),
        .tx_fifo_count     (tx_fifo_count),
        .tx_idle_line      (tx_idle_line),

        .rx_rd_data        (rx_rd_data),
        .rx_rd_en          (rx_rd_en),
        .rx_fifo_full      (rx_fifo_full),
        .rx_fifo_empty     (rx_fifo_empty),
        .rx_fifo_count     (rx_fifo_count),
        .rx_at_trigger     (rx_at_trigger),

        .rx_parity_error   (rx_parity_error),
        .rx_framing_error  (rx_framing_error),
        .rx_break_detect   (rx_break_detect),
        .rx_overrun_error  (rx_overrun_error),

        .uart_txd          (uart_txd),
        .uart_rxd          (uart_rxd)
    );

    // -------------------------------------------------------------------------
    // Test counters and variables
    // -------------------------------------------------------------------------
    integer total_tests;
    integer passed_tests;
    integer failed_tests;

    integer i;
    integer timeout_count;

    reg [7:0] received_byte;
    reg [7:0] transmitted_byte;

    reg [7:0] decoded_tx_byte;
    reg       decoded_start;
    reg       decoded_stop;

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

    // -------------------------------------------------------------------------
    // Wait for a specified number of 16x baud ticks.
    //
    // The baud generator produces baud_tick_x16. Each UART bit is 16
    // oversampling ticks long.
    // -------------------------------------------------------------------------
    task wait_x16_ticks;
        input integer number_of_ticks;
        integer k;
        begin
            for (k = 0; k < number_of_ticks; k = k + 1)
                @(posedge DUT.baud_tick_x16);
        end
    endtask

    // -------------------------------------------------------------------------
    // Reset task
    // -------------------------------------------------------------------------
    task apply_reset;
        begin
            @(negedge clk);

            rst_n = 1'b0;

            divisor          = 16'd1;

            word_len         = 2'b11;  // 8 data bits
            stop_bits2       = 1'b0;   // 1 stop bit
            parity_en        = 1'b0;
            parity_even      = 1'b0;
            parity_stick     = 1'b0;
            break_ctrl       = 1'b0;

            loopback_en      = 1'b0;

            tx_fifo_reset    = 1'b0;
            rx_fifo_reset    = 1'b0;
            rx_trigger_level = 5'd1;

            tx_wr_data       = 8'h00;
            tx_wr_en         = 1'b0;

            rx_rd_en         = 1'b0;

            uart_rxd         = 1'b1;

            repeat (5) @(posedge clk);

            @(negedge clk);
            rst_n = 1'b1;

            repeat (5) @(posedge clk);
        end
    endtask

    // -------------------------------------------------------------------------
    // TX FIFO write task
    // -------------------------------------------------------------------------
    task tx_write_byte;
        input [7:0] data;
        begin
            @(negedge clk);

            tx_wr_data = data;
            tx_wr_en   = 1'b1;

            @(negedge clk);

            tx_wr_en   = 1'b0;
            tx_wr_data = 8'h00;
        end
    endtask

    // -------------------------------------------------------------------------
    // RX serial byte task
    //
    // Sends an 8N1 frame:
    //   Start bit = 0
    //   Data bits = LSB first
    //   Stop bit  = 1
    //
    // Each serial bit lasts 16 x16 baud ticks.
    // -------------------------------------------------------------------------
    task send_rx_byte;
        input [7:0] data;
        integer bit_number;
        begin
            // Idle before frame.
            uart_rxd = 1'b1;
            wait_x16_ticks(4);

            // Start bit.
            uart_rxd = 1'b0;
            wait_x16_ticks(16);

            // Eight data bits, LSB first.
            for (bit_number = 0;
                 bit_number < 8;
                 bit_number = bit_number + 1) begin

                uart_rxd = data[bit_number];
                wait_x16_ticks(16);
            end

            // Stop bit.
            uart_rxd = 1'b1;
            wait_x16_ticks(20);
        end
    endtask

    // -------------------------------------------------------------------------
    // RX FIFO read task
    //
    // The FIFO read data is checked before asserting rd_en. This assumes
    // sync_fifo uses first-word-fall-through (combinational head data).
    // -------------------------------------------------------------------------
    task rx_read_check;
        input [255:0] test_name;
        input [7:0] expected_data;
        begin
            if (rx_fifo_empty === 1'b1) begin
                total_tests = total_tests + 1;
                failed_tests = failed_tests + 1;

                $display("[FAIL] %0s | RX FIFO is empty",
                         test_name);
            end
            else begin
                check_value(test_name,
                            {24'h000000, rx_rd_data},
                            {24'h000000, expected_data},
                            32'h000000FF);

                @(negedge clk);
                rx_rd_en = 1'b1;

                @(negedge clk);
                rx_rd_en = 1'b0;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Wait until RX FIFO becomes non-empty.
    // -------------------------------------------------------------------------
    task wait_rx_data;
        integer count;
        begin
            count = 0;

            while ((rx_fifo_empty !== 1'b0) && count < 100000) begin
                @(posedge clk);
                count = count + 1;
            end

            if (count >= 100000) begin
                $display("[FAIL] Timeout waiting for RX FIFO data");
                total_tests = total_tests + 1;
                failed_tests = failed_tests + 1;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // TX serial decoder
    //
    // Waits for the falling edge of TXD (start bit), samples the start
    // bit at its center, then samples eight data bits and the stop bit.
    // -------------------------------------------------------------------------
    task decode_tx_frame;
        output [7:0] data;
        output       start_value;
        output       stop_value;
        integer bit_number;
        begin
            data        = 8'h00;
            start_value = 1'b1;
            stop_value  = 1'b0;

            @(negedge uart_txd);

            // Sample the center of the start bit.
            wait_x16_ticks(8);
            start_value = uart_txd;

            // Sample each data bit at its center.
            for (bit_number = 0;
                 bit_number < 8;
                 bit_number = bit_number + 1) begin

                wait_x16_ticks(16);
                data[bit_number] = uart_txd;
            end

            // Sample stop bit.
            wait_x16_ticks(16);
            stop_value = uart_txd;
        end
    endtask

    // -------------------------------------------------------------------------
    // Wait until transmitter becomes idle.
    // -------------------------------------------------------------------------
    task wait_tx_idle;
        integer count;
        begin
            count = 0;

            while ((tx_idle_line !== 1'b1) && count < 100000) begin
                @(posedge clk);
                count = count + 1;
            end

            if (count >= 100000) begin
                $display("[FAIL] Timeout waiting for TX idle");
                total_tests = total_tests + 1;
                failed_tests = failed_tests + 1;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin

        total_tests  = 0;
        passed_tests = 0;
        failed_tests = 0;

        $display("");
        $display("====================================================");
        $display("       UART16550 CORE TESTBENCH STARTED");
        $display("====================================================");

        // Initialize inputs.
        rst_n = 1'b0;

        divisor          = 16'd1;

        word_len         = 2'b11;
        stop_bits2       = 1'b0;
        parity_en        = 1'b0;
        parity_even      = 1'b0;
        parity_stick     = 1'b0;
        break_ctrl       = 1'b0;

        loopback_en      = 1'b0;

        tx_fifo_reset    = 1'b0;
        rx_fifo_reset    = 1'b0;
        rx_trigger_level = 5'd1;

        tx_wr_data       = 8'h00;
        tx_wr_en         = 1'b0;

        rx_rd_en         = 1'b0;

        uart_rxd         = 1'b1;

        // =====================================================================
        // TEST 1: RESET AND DEFAULT STATUS
        // =====================================================================
        $display("");
        $display("---- TEST 1: RESET AND DEFAULT STATUS ----");

        apply_reset;

        check_bit("TXD idle high after reset",
                  uart_txd, 1'b1);

        check_bit("TX FIFO empty after reset",
                  tx_fifo_empty, 1'b1);

        check_bit("TX FIFO not full after reset",
                  tx_fifo_full, 1'b0);

        check_value("TX FIFO count after reset",
                    {27'h0, tx_fifo_count},
                    32'h00000000,
                    32'h0000001F);

        check_bit("RX FIFO empty after reset",
                  rx_fifo_empty, 1'b1);

        check_bit("RX FIFO not full after reset",
                  rx_fifo_full, 1'b0);

        check_value("RX FIFO count after reset",
                    {27'h0, rx_fifo_count},
                    32'h00000000,
                    32'h0000001F);

        check_bit("TX idle after reset",
                  tx_idle_line, 1'b1);

        // =====================================================================
        // TEST 2: TX SERIAL TRANSMISSION
        // =====================================================================
        $display("");
        $display("---- TEST 2: TX SERIAL TRANSMISSION ----");

        transmitted_byte = 8'hA5;

        // Start TX frame decoder before writing the byte.
        fork
            begin
                decode_tx_frame(decoded_tx_byte,
                                decoded_start,
                                decoded_stop);
            end

            begin
                tx_write_byte(transmitted_byte);
            end
        join

        check_bit("TX start bit is low",
                  decoded_start, 1'b0);

        check_value("TX transmitted data byte",
                    {24'h0, decoded_tx_byte},
                    {24'h0, transmitted_byte},
                    32'h000000FF);

        check_bit("TX stop bit is high",
                  decoded_stop, 1'b1);

        wait_tx_idle;

        check_bit("TX FIFO empty after transmission",
                  tx_fifo_empty, 1'b1);

        check_bit("TEMT asserted after transmission",
                  tx_idle_line, 1'b1);

        // =====================================================================
        // TEST 3: RX SERIAL RECEPTION
        // =====================================================================
        $display("");
        $display("---- TEST 3: RX SERIAL RECEPTION ----");

        apply_reset;

        rx_trigger_level = 5'd1;
        received_byte = 8'h3C;

        send_rx_byte(received_byte);

        wait_rx_data;

        check_bit("RX FIFO becomes non-empty",
                  rx_fifo_empty, 1'b0);

        check_value("RX FIFO count after one byte",
                    {27'h0, rx_fifo_count},
                    32'h00000001,
                    32'h0000001F);

        rx_read_check("RX received byte 3C",
                      received_byte);

        repeat (3) @(posedge clk);

        check_bit("RX FIFO empty after reading byte",
                  rx_fifo_empty, 1'b1);

        // =====================================================================
        // TEST 4: INTERNAL LOOPBACK
        // =====================================================================
        $display("");
        $display("---- TEST 4: INTERNAL LOOPBACK ----");

        apply_reset;

        loopback_en = 1'b1;

        // External TXD should remain at mark (logic high) in loopback.
        check_bit("External TXD high in loopback",
                  uart_txd, 1'b1);

        transmitted_byte = 8'h96;

        tx_write_byte(transmitted_byte);

        wait_rx_data;

        check_value("Loopback RX FIFO count",
                    {27'h0, rx_fifo_count},
                    32'h00000001,
                    32'h0000001F);

        rx_read_check("Loopback received byte 96",
                      transmitted_byte);

        wait_tx_idle;

        check_bit("Loopback TX idle",
                  tx_idle_line, 1'b1);

        loopback_en = 1'b0;

        // =====================================================================
        // TEST 5: RX FIFO TRIGGER LEVEL
        // =====================================================================
        $display("");
        $display("---- TEST 5: RX FIFO TRIGGER LEVEL ----");

        apply_reset;

        // Configure trigger level to 2 bytes.
        rx_trigger_level = 5'd2;

        send_rx_byte(8'h55);
        send_rx_byte(8'hAA);

        wait_rx_data;

        check_value("RX FIFO contains two bytes",
                    {27'h0, rx_fifo_count},
                    32'h00000002,
                    32'h0000001F);

        check_bit("RX trigger asserted at two bytes",
                  rx_at_trigger, 1'b1);

        rx_read_check("RX FIFO first byte",
                      8'h55);

        check_bit("RX trigger deasserted below threshold",
                  rx_at_trigger, 1'b0);

        rx_read_check("RX FIFO second byte",
                      8'hAA);

        check_bit("RX FIFO empty after two reads",
                  rx_fifo_empty, 1'b1);

        // =====================================================================
        // TEST 6: RX FIFO RESET
        // =====================================================================
        $display("");
        $display("---- TEST 6: RX FIFO RESET ----");

        apply_reset;

        send_rx_byte(8'hC3);
        wait_rx_data;

        check_bit("RX FIFO contains data before reset",
                  rx_fifo_empty, 1'b0);

        @(negedge clk);
        rx_fifo_reset = 1'b1;

        @(negedge clk);
        rx_fifo_reset = 1'b0;

        repeat (3) @(posedge clk);

        check_bit("RX FIFO empty after reset pulse",
                  rx_fifo_empty, 1'b1);

        check_value("RX FIFO count cleared",
                    {27'h0, rx_fifo_count},
                    32'h00000000,
                    32'h0000001F);

        // =====================================================================
        // TEST 7: TX FIFO RESET
        // =====================================================================
        $display("");
        $display("---- TEST 7: TX FIFO RESET ----");

        apply_reset;

        // Use a large divisor to keep the transmitter from consuming
        // queued data immediately while the FIFO reset is applied.
        divisor = 16'hFFFF;

        tx_write_byte(8'h12);
        tx_write_byte(8'h34);

        check_value("TX FIFO count before reset",
                    {27'h0, tx_fifo_count},
                    32'h00000002,
                    32'h0000001F);

        @(negedge clk);
        tx_fifo_reset = 1'b1;

        @(negedge clk);
        tx_fifo_reset = 1'b0;

        repeat (3) @(posedge clk);

        check_bit("TX FIFO empty after reset pulse",
                  tx_fifo_empty, 1'b1);

        check_value("TX FIFO count cleared",
                    {27'h0, tx_fifo_count},
                    32'h00000000,
                    32'h0000001F);

        // =====================================================================
        // TEST 8: RX ERROR OUTPUTS DURING NORMAL OPERATION
        // =====================================================================
        $display("");
        $display("---- TEST 8: RX ERROR OUTPUTS ----");

        apply_reset;

        send_rx_byte(8'h69);

        wait_rx_data;

        check_bit("No parity error for normal 8N1 frame",
                  rx_parity_error, 1'b0);

        check_bit("No framing error for normal 8N1 frame",
                  rx_framing_error, 1'b0);

        check_bit("No break detected for normal 8N1 frame",
                  rx_break_detect, 1'b0);

        check_bit("No overrun for normal RX frame",
                  rx_overrun_error, 1'b0);

        rx_read_check("RX normal frame data",
                      8'h69);

        // =====================================================================
        // FINAL SUMMARY
        // =====================================================================
        repeat (5) @(posedge clk);

        $display("");
        $display("====================================================");
        $display("          UART16550 CORE TEST SUMMARY");
        $display("====================================================");
        $display("Total tests  : %0d", total_tests);
        $display("Passed tests : %0d", passed_tests);
        $display("Failed tests : %0d", failed_tests);
        $display("====================================================");

        if (failed_tests == 0)
            $display("              ALL TESTS PASSED");
        else
            $display("              TEST FAILED");

        $display("====================================================");

        $finish;
    end

    // -------------------------------------------------------------------------
    // Global simulation timeout
    // -------------------------------------------------------------------------
    initial begin
        #50000000;

        $display("");
        $display("[FATAL] Simulation timeout!");
        $display("Total tests  : %0d", total_tests);
        $display("Passed tests : %0d", passed_tests);
        $display("Failed tests : %0d", failed_tests);

        $finish;
    end

endmodule

