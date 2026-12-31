
`timescale 1ns/1fs

module tb_uart_tx_engine;

    //------------------------------------------------------------
    // DUT signals
    //------------------------------------------------------------
    reg clk;
    reg rst_n;

    reg baud_tick_x16;

    reg [1:0] word_len;
    reg stop_bits2;
    reg parity_en;
    reg parity_even;
    reg parity_stick;
    reg break_ctrl;

    reg [7:0] fifo_rd_data;
    reg fifo_empty;

    wire fifo_rd_en;
    wire tx_serial;
    wire tx_busy;
    wire tx_idle_line;

    //------------------------------------------------------------
    // Verification counters
    //------------------------------------------------------------
    integer pass_count;
    integer fail_count;
    integer test_count;

    integer directed_count;
    integer random_count;

    integer i;
    integer j;
    integer seed;
    integer initial_seed;

    //------------------------------------------------------------
    // Reference model variables
    //------------------------------------------------------------
    reg [7:0] test_data;

    reg [7:0] expected_mask;
    reg expected_parity;

    reg expected_bit;
    reg [7:0] random_data;

    integer data_bits;
    integer frame_timeout;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    uart_tx_engine dut (
        .clk           (clk),
        .rst_n         (rst_n),

        .baud_tick_x16 (baud_tick_x16),

        .word_len      (word_len),
        .stop_bits2    (stop_bits2),
        .parity_en     (parity_en),
        .parity_even   (parity_even),
        .parity_stick  (parity_stick),
        .break_ctrl    (break_ctrl),

        .fifo_rd_data  (fifo_rd_data),
        .fifo_empty    (fifo_empty),
        .fifo_rd_en    (fifo_rd_en),

        .tx_serial     (tx_serial),
        .tx_busy       (tx_busy),
        .tx_idle_line  (tx_idle_line)
    );

    //------------------------------------------------------------
    // Clock generation: 100 MHz
    // Clock period = 10 ns
    //------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    //------------------------------------------------------------
    // Baud tick generation
    // One baud_tick_x16 pulse every two clock cycles.
    //------------------------------------------------------------
    reg tick_div;

    initial begin
        tick_div = 0;
        baud_tick_x16 = 0;
    end

    always @(negedge clk) begin
        if (!rst_n) begin
            tick_div = 0;
            baud_tick_x16 = 0;
        end
        else begin
            tick_div = ~tick_div;
            baud_tick_x16 = tick_div;
        end
    end

    //------------------------------------------------------------
    // Reset task
    //------------------------------------------------------------
    task apply_reset;
        begin
            @(negedge clk);

            rst_n = 0;

            fifo_empty = 1;
            fifo_rd_data = 0;

            break_ctrl = 0;

            repeat (3) @(posedge clk);

            #1;

            test_count = test_count + 1;

            if ((tx_busy === 1'b0) &&
                (fifo_rd_en === 1'b0) &&
                (tx_serial === 1'b1) &&
                (tx_idle_line === 1'b1)) begin

                pass_count = pass_count + 1;

                $display("[PASS] ASYNCHRONOUS_RESET");
            end
            else begin

                fail_count = fail_count + 1;

                $display("[FAIL] ASYNCHRONOUS_RESET");
            end

            @(negedge clk);
            rst_n = 1;
        end
    endtask

    //------------------------------------------------------------
    // Compare serial output
    //------------------------------------------------------------
    task check_serial;
        input expected;
        input [8*48-1:0] test_name;

        begin
            test_count = test_count + 1;

            if (tx_serial === expected) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-28s expected=%b actual=%b",
                    test_name,
                    expected,
                    tx_serial
                );
            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s expected=%b actual=%b",
                    test_name,
                    expected,
                    tx_serial
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Calculate expected parity
    //------------------------------------------------------------
    task calculate_parity;
        input [7:0] data;
        input [1:0] length;
        input even_mode;
        input stick_mode;

        integer k;
        reg parity_value;

        begin
            case (length)
                2'b00: data_bits = 5;
                2'b01: data_bits = 6;
                2'b10: data_bits = 7;
                default: data_bits = 8;
            endcase

            parity_value = 0;

            for (k = 0; k < data_bits; k = k + 1)
                parity_value = parity_value ^ data[k];

            if (stick_mode) begin
                expected_parity = even_mode ? 1'b0 : 1'b1;
            end
            else begin
                expected_parity = even_mode ?
                                  parity_value : ~parity_value;
            end
        end
    endtask

    //------------------------------------------------------------
    // Wait for expected FSM state with timeout
    //------------------------------------------------------------
    task wait_for_state;
        input [2:0] expected_state;
        input [8*48-1:0] test_name;

        integer timeout_count;
        reg found;

        begin
            timeout_count = 0;
            found = 0;

            while ((timeout_count < 20000) && !found) begin

                @(posedge clk);
                #1;

                if (dut.state == expected_state)
                    found = 1;

                timeout_count = timeout_count + 1;
            end

            if (!found) begin
                fail_count = fail_count + 1;
                test_count = test_count + 1;

                $display(
                    "[FAIL] STATE_TIMEOUT: %0s",
                    test_name
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Complete UART frame verification
    //
    // Checks:
    // 1. FIFO read enable
    // 2. Start bit
    // 3. Every data bit
    // 4. Optional parity bit
    // 5. One/two stop bits
    // 6. Return to idle
    //------------------------------------------------------------
    task check_uart_frame;

        input [7:0] data;
        input [1:0] length;
        input two_stops;
        input enable_parity;
        input even_mode;
        input stick_mode;

        input [8*48-1:0] test_name;

        integer k;
        integer timeout_count;

        reg [2:0] expected_state;
        reg found;

        begin

            //----------------------------------------------------
            // Configure UART
            //----------------------------------------------------
            @(negedge clk);

            word_len     = length;
            stop_bits2   = two_stops;
            parity_en    = enable_parity;
            parity_even  = even_mode;
            parity_stick = stick_mode;

            break_ctrl   = 0;

            fifo_rd_data = data;
            fifo_empty   = 0;

            test_data = data;

            calculate_parity(
                data,
                length,
                even_mode,
                stick_mode
            );

            //----------------------------------------------------
            // Check FIFO read request
            //----------------------------------------------------
            timeout_count = 0;
            found = 0;

            while ((timeout_count < 100) && !found) begin

                @(posedge clk);
                #1;

                if (fifo_rd_en === 1'b1)
                    found = 1;

                timeout_count = timeout_count + 1;
            end

            test_count = test_count + 1;

            if (found) begin
                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-28s FIFO_READ_ENABLE",
                    test_name
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s FIFO_READ_TIMEOUT",
                    test_name
                );
            end

            // FIFO becomes empty after the requested byte is popped.
            @(negedge clk);
            fifo_empty = 1;

            //----------------------------------------------------
            // START BIT
            //----------------------------------------------------
            wait_for_state(
                3'd1,
                "START_STATE"
            );

            @(posedge clk);
            #1;

            check_serial(
                1'b0,
                "START_BIT"
            );

            //----------------------------------------------------
            // DATA BITS (LSB FIRST)
            //----------------------------------------------------
            case (length)
                2'b00: data_bits = 5;
                2'b01: data_bits = 6;
                2'b10: data_bits = 7;
                default: data_bits = 8;
            endcase

            for (k = 0; k < data_bits; k = k + 1) begin

                // Wait until the DUT enters DATA state and
                // selects the required bit.
                found = 0;
                timeout_count = 0;

                while ((timeout_count < 1000) && !found) begin

                    @(posedge clk);
                    #1;

                    if ((dut.state == 3'd2) &&
                        (dut.bit_idx == k))
                        found = 1;

                    timeout_count = timeout_count + 1;
                end

                if (found) begin

                    // Allow line_out to update from shift_reg.
                    @(posedge clk);
                    #1;

                    check_serial(
                        data[k],
                        "DATA_BIT"
                    );
                end
                else begin

                    test_count = test_count + 1;
                    fail_count = fail_count + 1;

                    $display(
                        "[FAIL] DATA_BIT_TIMEOUT index=%0d",
                        k
                    );
                end
            end

            //----------------------------------------------------
            // PARITY BIT
            //----------------------------------------------------
            if (enable_parity) begin

                wait_for_state(
                    3'd3,
                    "PARITY_STATE"
                );

                @(posedge clk);
                #1;

                check_serial(
                    expected_parity,
                    "PARITY_BIT"
                );
            end

            //----------------------------------------------------
            // STOP BIT 1
            //----------------------------------------------------
            wait_for_state(
                3'd4,
                "STOP1_STATE"
            );

            @(posedge clk);
            #1;

            check_serial(
                1'b1,
                "STOP_BIT_1"
            );

            //----------------------------------------------------
            // STOP BIT 2
            //----------------------------------------------------
            if (two_stops) begin

                wait_for_state(
                    3'd5,
                    "STOP2_STATE"
                );

                @(posedge clk);
                #1;

                check_serial(
                    1'b1,
                    "STOP_BIT_2"
                );
            end

            //----------------------------------------------------
            // Wait until transmission completes
            //----------------------------------------------------
            timeout_count = 0;
            found = 0;

            while ((timeout_count < 1000) && !found) begin

                @(posedge clk);
                #1;

                if (tx_busy === 1'b0)
                    found = 1;

                timeout_count = timeout_count + 1;
            end

            test_count = test_count + 1;

            if (found) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-28s TRANSMISSION_COMPLETE",
                    test_name
                );
            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s TRANSMISSION_TIMEOUT",
                    test_name
                );
            end

            //----------------------------------------------------
            // Verify idle line
            //----------------------------------------------------
            #1;

            test_count = test_count + 1;

            if ((tx_serial === 1'b1) &&
                (tx_idle_line === 1'b1)) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-28s IDLE_LINE",
                    test_name
                );
            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s IDLE_LINE",
                    test_name
                );
            end

            $display(
                "       DATA=%02h WORD_LENGTH=%0d PARITY=%b STOPS=%0d",
                data,
                data_bits,
                enable_parity,
                two_stops ? 2 : 1
            );

        end
    endtask

    //------------------------------------------------------------
    // BREAK control verification
    //------------------------------------------------------------
    task check_break_control;
        begin

            @(negedge clk);
            break_ctrl = 1;

            #1;

            check_serial(
                1'b0,
                "BREAK_ASSERTED"
            );

            test_count = test_count + 1;

            if (tx_idle_line === 1'b0) begin

                pass_count = pass_count + 1;

                $display("[PASS] BREAK_IDLE_STATUS");
            end
            else begin

                fail_count = fail_count + 1;

                $display("[FAIL] BREAK_IDLE_STATUS");
            end

            @(negedge clk);
            break_ctrl = 0;

            #1;

            check_serial(
                1'b1,
                "BREAK_RELEASED"
            );

            test_count = test_count + 1;

            if (tx_idle_line === 1'b1) begin

                pass_count = pass_count + 1;

                $display("[PASS] BREAK_RELEASE_IDLE");
            end
            else begin

                fail_count = fail_count + 1;

                $display("[FAIL] BREAK_RELEASE_IDLE");
            end
        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        //--------------------------------------------------------
        // Initial values
        //--------------------------------------------------------
        rst_n = 0;

        baud_tick_x16 = 0;

        word_len = 2'b11;
        stop_bits2 = 0;

        parity_en = 0;
        parity_even = 0;
        parity_stick = 0;

        break_ctrl = 0;

        fifo_rd_data = 0;
        fifo_empty = 1;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 0;
        random_count = 100;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display(" UART TX ENGINE UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Reset
        //--------------------------------------------------------
        apply_reset();

        //--------------------------------------------------------
        // FIFO empty verification
        //--------------------------------------------------------
        @(negedge clk);

        fifo_empty = 1;

        repeat (5) @(posedge clk);

        #1;

        test_count = test_count + 1;

        if ((fifo_rd_en === 1'b0) &&
            (tx_busy === 1'b0) &&
            (tx_serial === 1'b1) &&
            (tx_idle_line === 1'b1)) begin

            pass_count = pass_count + 1;

            $display("[PASS] FIFO_EMPTY_IDLE");
        end
        else begin

            fail_count = fail_count + 1;

            $display("[FAIL] FIFO_EMPTY_IDLE");
        end

        //--------------------------------------------------------
        // Basic 8-bit transmission
        //--------------------------------------------------------
        check_uart_frame(
            8'hA5,
            2'b11,
            1'b0,
            1'b0,
            1'b0,
            1'b0,
            "8BIT_NO_PARITY"
        );

        //--------------------------------------------------------
        // All word lengths
        //--------------------------------------------------------
        check_uart_frame(
            8'h1B,
            2'b00,
            1'b0,
            1'b0,
            1'b0,
            1'b0,
            "5BIT_NO_PARITY"
        );

        check_uart_frame(
            8'h2D,
            2'b01,
            1'b0,
            1'b0,
            1'b0,
            1'b0,
            "6BIT_NO_PARITY"
        );

        check_uart_frame(
            8'h55,
            2'b10,
            1'b0,
            1'b0,
            1'b0,
            1'b0,
            "7BIT_NO_PARITY"
        );

        check_uart_frame(
            8'h96,
            2'b11,
            1'b0,
            1'b0,
            1'b0,
            1'b0,
            "8BIT_NO_PARITY_2"
        );

        //--------------------------------------------------------
        // Even parity
        //--------------------------------------------------------
        check_uart_frame(
            8'hA5,
            2'b11,
            1'b0,
            1'b1,
            1'b1,
            1'b0,
            "8BIT_EVEN_PARITY"
        );

        //--------------------------------------------------------
        // Odd parity
        //--------------------------------------------------------
        check_uart_frame(
            8'hA5,
            2'b11,
            1'b0,
            1'b1,
            1'b0,
            1'b0,
            "8BIT_ODD_PARITY"
        );

        //--------------------------------------------------------
        // Stick parity - Space
        //--------------------------------------------------------
        check_uart_frame(
            8'h3C,
            2'b11,
            1'b0,
            1'b1,
            1'b1,
            1'b1,
            "STICK_SPACE_PARITY"
        );

        //--------------------------------------------------------
        // Stick parity - Mark
        //--------------------------------------------------------
        check_uart_frame(
            8'h3C,
            2'b11,
            1'b0,
            1'b1,
            1'b0,
            1'b1,
            "STICK_MARK_PARITY"
        );

        //--------------------------------------------------------
        // Two stop bits
        //--------------------------------------------------------
        check_uart_frame(
            8'hC3,
            2'b11,
            1'b1,
            1'b0,
            1'b0,
            1'b0,
            "8BIT_TWO_STOP_BITS"
        );

        //--------------------------------------------------------
        // Parity + two stop bits
        //--------------------------------------------------------
        check_uart_frame(
            8'h69,
            2'b11,
            1'b1,
            1'b1,
            1'b1,
            1'b0,
            "EVEN_PARITY_TWO_STOPS"
        );

        //--------------------------------------------------------
        // 5-bit parity configuration
        //--------------------------------------------------------
        check_uart_frame(
            8'h1F,
            2'b00,
            1'b0,
            1'b1,
            1'b1,
            1'b0,
            "5BIT_EVEN_PARITY"
        );

        //--------------------------------------------------------
        // 6-bit odd parity
        //--------------------------------------------------------
        check_uart_frame(
            8'h2A,
            2'b01,
            1'b0,
            1'b1,
            1'b0,
            1'b0,
            "6BIT_ODD_PARITY"
        );

        //--------------------------------------------------------
        // 7-bit parity
        //--------------------------------------------------------
        check_uart_frame(
            8'h55,
            2'b10,
            1'b0,
            1'b1,
            1'b1,
            1'b0,
            "7BIT_EVEN_PARITY"
        );

        //--------------------------------------------------------
        // BREAK control
        //--------------------------------------------------------
        check_break_control();

        //--------------------------------------------------------
        // Randomized regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d randomized UART frame tests",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            random_data = $random(seed);

            check_uart_frame(
                random_data,
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                "RANDOM_UART_FRAME"
            );
        end

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" UART_TX_ENGINE UNIT TEST SUMMARY");
        $display("============================================================");

        $display("Random tests   : %0d", random_count);
        $display("Total tests    : %0d", test_count);

        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);

        $display("Initial seed   : %0d", initial_seed);

        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count)) begin

            $display("[PASS] UART_TX_ENGINE UNIT SIGNOFF");
            $display("* TEST PASS *");

            $finish;
        end
        else begin

            $display("[FAIL] UART_TX_ENGINE UNIT SIGNOFF");
            $display("* TEST FAIL *");

            $finish(1);
        end

    end

endmodule


