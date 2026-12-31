
`timescale 1ns/1fs

module tb_uart_rx_engine;

    //------------------------------------------------------------
    // DUT signals
    //------------------------------------------------------------
    reg clk;
    reg rst_n;

    reg baud_tick_x16;
    reg rx_serial;

    reg [1:0] word_len;
    reg stop_bits2;
    reg parity_en;
    reg parity_even;
    reg parity_stick;

    wire [7:0] fifo_wr_data;
    wire fifo_wr_en;

    wire parity_error;
    wire framing_error;
    wire break_detect;

    //------------------------------------------------------------
    // Verification counters
    //------------------------------------------------------------
    integer pass_count;
    integer fail_count;
    integer test_count;

    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    //------------------------------------------------------------
    // Reference model
    //------------------------------------------------------------
    reg [7:0] expected_data;
    reg expected_parity_error;
    reg expected_framing_error;
    reg expected_break_detect;

    reg expected_parity_bit;
    reg received_parity_bit;

    reg [7:0] random_data;

    integer data_bits;
    integer k;

    integer received_count;
    integer expected_count;

    reg expected_valid;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    uart_rx_engine dut (
        .clk          (clk),
        .rst_n        (rst_n),

        .baud_tick_x16(baud_tick_x16),
        .rx_serial    (rx_serial),

        .word_len     (word_len),
        .stop_bits2   (stop_bits2),
        .parity_en    (parity_en),
        .parity_even  (parity_even),
        .parity_stick (parity_stick),

        .fifo_wr_data (fifo_wr_data),
        .fifo_wr_en   (fifo_wr_en),

        .parity_error (parity_error),
        .framing_error(framing_error),
        .break_detect (break_detect)
    );

    //------------------------------------------------------------
    // Clock generation: 100 MHz
    // Clock period = 10 ns
    //------------------------------------------------------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    //------------------------------------------------------------
    // 16x baud tick generation
    // One tick every two clock cycles
    //------------------------------------------------------------
    always @(negedge clk) begin
        if (!rst_n)
            baud_tick_x16 <= 1'b0;
        else
            baud_tick_x16 <= ~baud_tick_x16;
    end

    //------------------------------------------------------------
    // Calculate number of active data bits
    //------------------------------------------------------------
    function integer get_data_bits;
        input [1:0] length;

        begin
            case (length)
                2'b00: get_data_bits = 5;
                2'b01: get_data_bits = 6;
                2'b10: get_data_bits = 7;
                default: get_data_bits = 8;
            endcase
        end
    endfunction

    //------------------------------------------------------------
    // Calculate expected parity
    //------------------------------------------------------------
    function calculate_parity;
        input [7:0] data;
        input [1:0] length;
        input even_mode;
        input stick_mode;

        integer n;
        integer bits;
        reg parity_value;

        begin
            bits = get_data_bits(length);
            parity_value = 0;

            for (n = 0; n < bits; n = n + 1)
                parity_value = parity_value ^ data[n];

            if (stick_mode)
                calculate_parity = even_mode ? 1'b0 : 1'b1;
            else
                calculate_parity = even_mode ?
                                   parity_value : ~parity_value;
        end
    endfunction

    //------------------------------------------------------------
    // Reset task
    //------------------------------------------------------------
    task apply_reset;
        begin
            @(negedge clk);

            rst_n = 0;
            rx_serial = 1;

            expected_valid = 0;

            repeat (4) @(posedge clk);

            #1;

            test_count = test_count + 1;

            if ((fifo_wr_en === 1'b0) &&
                (parity_error === 1'b0) &&
                (framing_error === 1'b0) &&
                (break_detect === 1'b0) &&
                (dut.state === 3'd0) &&
                (dut.rx_sync0 === 1'b1) &&
                (dut.rx_sync1 === 1'b1)) begin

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
    // Wait for one 16x baud tick
    //------------------------------------------------------------
    task wait_baud_tick;
        begin
            @(posedge baud_tick_x16);
            #1;
        end
    endtask

    //------------------------------------------------------------
    // Hold serial line for one UART bit period
    // One bit = 16 oversampling ticks
    //------------------------------------------------------------
    task send_bit;
        input bit_value;

        integer n;

        begin
            @(negedge clk);
            rx_serial = bit_value;

            for (n = 0; n < 16; n = n + 1)
                wait_baud_tick;
        end
    endtask

    //------------------------------------------------------------
    // Monitor received FIFO data and error flags
    //------------------------------------------------------------
    always @(posedge clk) begin
        #1;

        if (rst_n && fifo_wr_en) begin

            received_count = received_count + 1;

            test_count = test_count + 1;

            if (expected_valid &&
                (fifo_wr_data === expected_data) &&
                (parity_error === expected_parity_error) &&
                (framing_error === expected_framing_error) &&
                (break_detect === expected_break_detect)) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] RX_FRAME_%0d DATA=%02h PE=%b FE=%b BREAK=%b",
                    received_count,
                    fifo_wr_data,
                    parity_error,
                    framing_error,
                    break_detect
                );
            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] RX_FRAME_%0d",
                    received_count
                );

                $display(
                    "       Expected DATA=%02h PE=%b FE=%b BREAK=%b",
                    expected_data,
                    expected_parity_error,
                    expected_framing_error,
                    expected_break_detect
                );

                $display(
                    "       Actual   DATA=%02h PE=%b FE=%b BREAK=%b",
                    fifo_wr_data,
                    parity_error,
                    framing_error,
                    break_detect
                );
            end

        end
    end

    //------------------------------------------------------------
    // Send complete UART frame
    //
    // Frame:
    // START + DATA + OPTIONAL PARITY + STOP
    //
    // bad_parity : intentionally corrupt parity bit
    // bad_stop   : force first stop bit low
    //------------------------------------------------------------
    task send_uart_frame;

        input [7:0] data;
        input [1:0] length;
        input two_stops;
        input enable_parity;
        input even_mode;
        input stick_mode;

        input bad_parity;
        input bad_stop;

        input [8*48-1:0] test_name;

        integer n;
        integer bits;

        reg parity_value;

        begin

            //----------------------------------------------------
            // Configure receiver
            //----------------------------------------------------
            @(negedge clk);

            word_len     = length;
            stop_bits2   = two_stops;

            parity_en    = enable_parity;
            parity_even  = even_mode;
            parity_stick = stick_mode;

            bits = get_data_bits(length);

            //----------------------------------------------------
            // Prepare expected reference values
            //----------------------------------------------------
            expected_data = data & (8'hFF >> (8-bits));

            parity_value = calculate_parity(
                data,
                length,
                even_mode,
                stick_mode
            );

            received_parity_bit = parity_value ^ bad_parity;

            expected_parity_error =
                enable_parity && bad_parity;

            expected_framing_error = bad_stop;

            expected_break_detect =
                bad_stop &&
                (expected_data == 8'h00) &&
                (!enable_parity ||
                 received_parity_bit == 1'b0);

            expected_valid = 1;

            expected_count = expected_count + 1;

            $display("------------------------------------------------------------");
            $display("Sending frame: %0s", test_name);
            $display(
                "Data=%02h Bits=%0d Parity=%b Even=%b Stick=%b Stops=%0d",
                data,
                bits,
                enable_parity,
                even_mode,
                stick_mode,
                two_stops ? 2 : 1
            );

            //----------------------------------------------------
            // START BIT
            //----------------------------------------------------
            send_bit(1'b0);

            //----------------------------------------------------
            // DATA BITS - LSB FIRST
            //----------------------------------------------------
            for (n = 0; n < bits; n = n + 1)
                send_bit(data[n]);

            //----------------------------------------------------
            // PARITY BIT
            //----------------------------------------------------
            if (enable_parity)
                send_bit(received_parity_bit);

            //----------------------------------------------------
            // FIRST STOP BIT
            //----------------------------------------------------
            send_bit(bad_stop ? 1'b0 : 1'b1);

            //----------------------------------------------------
            // SECOND STOP BIT
            // Receiver uses this for timing only.
            //----------------------------------------------------
            if (two_stops)
                send_bit(1'b1);

            //----------------------------------------------------
            // Return to idle
            //----------------------------------------------------
            @(negedge clk);
            rx_serial = 1'b1;

            // Allow receiver to complete and return to idle.
            repeat (10) wait_baud_tick;

            //----------------------------------------------------
            // Check that exactly one byte was received.
            //----------------------------------------------------
            if (received_count != expected_count) begin

                test_count = test_count + 1;
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %0s: expected one received byte",
                    test_name
                );
            end
            else begin

                test_count = test_count + 1;
                pass_count = pass_count + 1;

                $display(
                    "[PASS] %0s: RECEIVE_COUNT",
                    test_name
                );
            end

            expected_valid = 0;

        end
    endtask

    //------------------------------------------------------------
    // False start / glitch verification
    //------------------------------------------------------------
    task check_false_start;

        integer previous_count;

        begin

            $display("------------------------------------------------------------");
            $display("Testing false start / short glitch");

            previous_count = received_count;

            @(negedge clk);
            rx_serial = 0;

            // Hold low briefly, then return high before
            // the start-bit confirmation sample.
            repeat (4) wait_baud_tick;

            @(negedge clk);
            rx_serial = 1;

            repeat (20) wait_baud_tick;

            test_count = test_count + 1;

            if (received_count == previous_count) begin

                pass_count = pass_count + 1;

                $display("[PASS] FALSE_START_REJECTION");
            end
            else begin

                fail_count = fail_count + 1;

                $display("[FAIL] FALSE_START_REJECTION");
            end

        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        //--------------------------------------------------------
        // Initialize inputs
        //--------------------------------------------------------
        rst_n = 0;

        baud_tick_x16 = 0;
        rx_serial = 1;

        word_len = 2'b11;
        stop_bits2 = 0;

        parity_en = 0;
        parity_even = 0;
        parity_stick = 0;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 0;
        random_count = 100;

        received_count = 0;
        expected_count = 0;

        expected_valid = 0;

        expected_data = 0;
        expected_parity_error = 0;
        expected_framing_error = 0;
        expected_break_detect = 0;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display(" UART RX ENGINE UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Reset verification
        //--------------------------------------------------------
        apply_reset();

        //--------------------------------------------------------
        // Idle line verification
        //--------------------------------------------------------
        rx_serial = 1;

        repeat (20) wait_baud_tick;

        test_count = test_count + 1;

        if ((received_count == 0) &&
            (fifo_wr_en == 0)) begin

            pass_count = pass_count + 1;

            $display("[PASS] IDLE_LINE_NO_RECEPTION");
        end
        else begin

            fail_count = fail_count + 1;

            $display("[FAIL] IDLE_LINE_NO_RECEPTION");
        end

        //--------------------------------------------------------
        // False start detection
        //--------------------------------------------------------
        check_false_start();

        //--------------------------------------------------------
        // Basic 8-bit reception
        //--------------------------------------------------------
        send_uart_frame(
            8'hA5, 2'b11,
            0, 0, 0, 0,
            0, 0,
            "8BIT_NO_PARITY"
        );

        //--------------------------------------------------------
        // All supported word lengths
        //--------------------------------------------------------
        send_uart_frame(
            8'h1B, 2'b00,
            0, 0, 0, 0,
            0, 0,
            "5BIT_NO_PARITY"
        );

        send_uart_frame(
            8'h2D, 2'b01,
            0, 0, 0, 0,
            0, 0,
            "6BIT_NO_PARITY"
        );

        send_uart_frame(
            8'h55, 2'b10,
            0, 0, 0, 0,
            0, 0,
            "7BIT_NO_PARITY"
        );

        send_uart_frame(
            8'h96, 2'b11,
            0, 0, 0, 0,
            0, 0,
            "8BIT_NO_PARITY_2"
        );

        //--------------------------------------------------------
        // Even parity
        //--------------------------------------------------------
        send_uart_frame(
            8'hA5, 2'b11,
            0, 1, 1, 0,
            0, 0,
            "8BIT_EVEN_PARITY"
        );

        //--------------------------------------------------------
        // Odd parity
        //--------------------------------------------------------
        send_uart_frame(
            8'hA5, 2'b11,
            0, 1, 0, 0,
            0, 0,
            "8BIT_ODD_PARITY"
        );

        //--------------------------------------------------------
        // Stick parity: space
        //--------------------------------------------------------
        send_uart_frame(
            8'h3C, 2'b11,
            0, 1, 1, 1,
            0, 0,
            "STICK_SPACE_PARITY"
        );

        //--------------------------------------------------------
        // Stick parity: mark
        //--------------------------------------------------------
        send_uart_frame(
            8'h3C, 2'b11,
            0, 1, 0, 1,
            0, 0,
            "STICK_MARK_PARITY"
        );

        //--------------------------------------------------------
        // Two stop bits
        //--------------------------------------------------------
        send_uart_frame(
            8'hC3, 2'b11,
            1, 0, 0, 0,
            0, 0,
            "TWO_STOP_BITS"
        );

        //--------------------------------------------------------
        // Parity and two stop bits
        //--------------------------------------------------------
        send_uart_frame(
            8'h69, 2'b11,
            1, 1, 1, 0,
            0, 0,
            "EVEN_PARITY_TWO_STOPS"
        );

        //--------------------------------------------------------
        // Parity error detection
        //--------------------------------------------------------
        send_uart_frame(
            8'hA5, 2'b11,
            0, 1, 1, 0,
            1, 0,
            "PARITY_ERROR_TEST"
        );

        //--------------------------------------------------------
        // Framing error detection
        //--------------------------------------------------------
        send_uart_frame(
            8'h55, 2'b11,
            0, 0, 0, 0,
            0, 1,
            "FRAMING_ERROR_TEST"
        );

        //--------------------------------------------------------
        // BREAK detection
        //--------------------------------------------------------
        send_uart_frame(
            8'h00, 2'b11,
            0, 0, 0, 0,
            0, 1,
            "BREAK_DETECTION"
        );

        //--------------------------------------------------------
        // 5-bit even parity
        //--------------------------------------------------------
        send_uart_frame(
            8'h1F, 2'b00,
            0, 1, 1, 0,
            0, 0,
            "5BIT_EVEN_PARITY"
        );

        //--------------------------------------------------------
        // 6-bit odd parity
        //--------------------------------------------------------
        send_uart_frame(
            8'h2A, 2'b01,
            0, 1, 0, 0,
            0, 0,
            "6BIT_ODD_PARITY"
        );

        //--------------------------------------------------------
        // 7-bit even parity
        //--------------------------------------------------------
        send_uart_frame(
            8'h55, 2'b10,
            0, 1, 1, 0,
            0, 0,
            "7BIT_EVEN_PARITY"
        );

        //--------------------------------------------------------
        // Back-to-back frames
        //--------------------------------------------------------
        send_uart_frame(
            8'hAA, 2'b11,
            0, 0, 0, 0,
            0, 0,
            "BACK_TO_BACK_FRAME_1"
        );

        send_uart_frame(
            8'h55, 2'b11,
            0, 0, 0, 0,
            0, 0,
            "BACK_TO_BACK_FRAME_2"
        );

        //--------------------------------------------------------
        // Randomized regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d randomized UART RX tests",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            random_data = $random(seed);

            send_uart_frame(
                random_data,
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                1'b0,
                1'b0,
                "RANDOM_UART_FRAME"
            );

        end

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" UART_RX_ENGINE UNIT TEST SUMMARY");
        $display("============================================================");

        $display("Directed frames : %0d", expected_count - random_count);
        $display("Random frames   : %0d", random_count);

        $display("Total tests     : %0d", test_count);
        $display("Received frames : %0d", received_count);

        $display("Pass count      : %0d", pass_count);
        $display("Fail count      : %0d", fail_count);

        $display("Initial seed    : %0d", initial_seed);

        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count) &&
            (received_count == expected_count)) begin

            $display("[PASS] UART_RX_ENGINE UNIT SIGNOFF");
            $display("* TEST PASS *");

            $finish;
        end
        else begin

            $display("[FAIL] UART_RX_ENGINE UNIT SIGNOFF");
            $display("* TEST FAIL *");

            $finish(1);
        end

    end

endmodule

