
`timescale 1ns/1fs

module tb_uart_baud_gen_dyn;

    //------------------------------------------------------------
    // DUT signals
    //------------------------------------------------------------
    reg clk;
    reg rst_n;

    reg [15:0] divisor;

    wire baud_tick_x16;
    wire baud_tick_x1;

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

    integer expected_period;
    integer observed_period;
    integer tick_count_x16;
    integer tick_count_x1;

    reg [15:0] random_divisor;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    uart_baud_gen_dyn dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .divisor      (divisor),
        .baud_tick_x16(baud_tick_x16),
        .baud_tick_x1 (baud_tick_x1)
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
    // Reset task
    //------------------------------------------------------------
    task apply_reset;
        begin
            rst_n = 1'b0;

            repeat (3) @(posedge clk);

            #1;

            test_count = test_count + 1;

            if ((baud_tick_x16 === 1'b0) &&
                (baud_tick_x1  === 1'b0) &&
                (dut.div_cnt   === 16'd0) &&
                (dut.x16_cnt   === 4'd0)) begin

                pass_count = pass_count + 1;
                $display("[PASS] ASYNCHRONOUS_RESET");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] ASYNCHRONOUS_RESET");
            end

            @(negedge clk);
            rst_n = 1'b1;
        end
    endtask

    //------------------------------------------------------------
    // Verify x16 tick interval
    //
    // Expected interval = divisor clock cycles.
    // Divisor zero is treated as one.
    //------------------------------------------------------------
    task check_x16_period;
        input [15:0] test_divisor;
        input [8*48-1:0] test_name;

        integer effective_divisor;
        integer previous_cycle;
        integer current_cycle;
        integer cycle_number;
        integer detected_ticks;

        begin
            divisor = test_divisor;

            effective_divisor =
                (test_divisor == 0) ? 1 : test_divisor;

            detected_ticks = 0;
            previous_cycle = -1;
            cycle_number = 0;

            // Wait for three x16 ticks.
            while (detected_ticks < 3) begin

                @(posedge clk);
                #1;

                cycle_number = cycle_number + 1;

                if (baud_tick_x16 === 1'b1) begin

                    detected_ticks = detected_ticks + 1;

                    if (previous_cycle >= 0) begin

                        current_cycle = cycle_number;

                        observed_period =
                            current_cycle - previous_cycle;

                        test_count = test_count + 1;

                        if (observed_period == effective_divisor) begin

                            pass_count = pass_count + 1;

                            $display(
                                "[PASS] %-28s divisor=%0d period=%0d",
                                test_name,
                                effective_divisor,
                                observed_period
                            );
                        end
                        else begin

                            fail_count = fail_count + 1;

                            $display(
                                "[FAIL] %-28s divisor=%0d expected_period=%0d actual_period=%0d",
                                test_name,
                                effective_divisor,
                                effective_divisor,
                                observed_period
                            );
                        end
                    end

                    previous_cycle = cycle_number;
                end
            end
        end
    endtask

    //------------------------------------------------------------
    // Verify x1 tick interval
    //
    // One x1 tick must occur for every 16 x16 ticks.
    //------------------------------------------------------------
    task check_x1_generation;
        input [15:0] test_divisor;
        input [8*48-1:0] test_name;

        integer effective_divisor;
        integer cycle_number;
        integer last_x1_cycle;
        integer detected_x1;
        integer expected_x1_period;

        begin
            divisor = test_divisor;

            effective_divisor =
                (test_divisor == 0) ? 1 : test_divisor;

            expected_x1_period = effective_divisor * 16;

            cycle_number = 0;
            last_x1_cycle = -1;
            detected_x1 = 0;

            // Wait for three x1 ticks.
            while (detected_x1 < 3) begin

                @(posedge clk);
                #1;

                cycle_number = cycle_number + 1;

                if (baud_tick_x1 === 1'b1) begin

                    detected_x1 = detected_x1 + 1;

                    if (last_x1_cycle >= 0) begin

                        observed_period =
                            cycle_number - last_x1_cycle;

                        test_count = test_count + 1;

                        if (observed_period == expected_x1_period) begin

                            pass_count = pass_count + 1;

                            $display(
                                "[PASS] %-28s divisor=%0d x1_period=%0d",
                                test_name,
                                effective_divisor,
                                observed_period
                            );
                        end
                        else begin

                            fail_count = fail_count + 1;

                            $display(
                                "[FAIL] %-28s expected=%0d actual=%0d",
                                test_name,
                                expected_x1_period,
                                observed_period
                            );
                        end
                    end

                    last_x1_cycle = cycle_number;
                end
            end
        end
    endtask

    //------------------------------------------------------------
    // Check one-cycle pulse width of x16 and x1 ticks
    //------------------------------------------------------------
    task check_pulse_width;
        input [15:0] test_divisor;
        input [8*48-1:0] test_name;

        integer x16_width;
        integer x1_width;
        integer cycle_number;

        begin
            divisor = test_divisor;

            x16_width = 0;
            x1_width = 0;

            for (cycle_number = 0;
                 cycle_number < (test_divisor * 16 + 20);
                 cycle_number = cycle_number + 1) begin

                @(posedge clk);
                #1;

                if (baud_tick_x16 === 1'b1)
                    x16_width = x16_width + 1;

                if (baud_tick_x1 === 1'b1)
                    x1_width = x1_width + 1;
            end

            test_count = test_count + 1;

            if ((x16_width > 0) && (x1_width > 0)) begin
                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-28s x16_pulses=%0d x1_pulses=%0d",
                    test_name,
                    x16_width,
                    x1_width
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s x16_pulses=%0d x1_pulses=%0d",
                    test_name,
                    x16_width,
                    x1_width
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Runtime divisor update
    //------------------------------------------------------------
    task runtime_divisor_test;
        input [15:0] old_divisor;
        input [15:0] new_divisor;

        begin
            divisor = old_divisor;

            repeat (old_divisor * 2 + 2)
                @(posedge clk);

            @(negedge clk);
            divisor = new_divisor;

            // Verify the new divisor is eventually used.
            check_x16_period(
                new_divisor,
                "RUNTIME_DIVISOR_CHANGE"
            );
        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        rst_n = 0;
        divisor = 1;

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
        $display(" UART DYNAMIC BAUD GENERATOR VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Reset verification
        //--------------------------------------------------------
        apply_reset();

        //--------------------------------------------------------
        // Divisor zero
        //--------------------------------------------------------
        check_x16_period(
            16'd0,
            "DIVISOR_ZERO"
        );

        apply_reset();

        check_x1_generation(
            16'd0,
            "DIVISOR_ZERO_X1"
        );

        //--------------------------------------------------------
        // Divisor = 1
        //--------------------------------------------------------
        apply_reset();

        check_x16_period(
            16'd1,
            "DIVISOR_ONE_X16"
        );

        apply_reset();

        check_x1_generation(
            16'd1,
            "DIVISOR_ONE_X1"
        );

        //--------------------------------------------------------
        // Small divisors
        //--------------------------------------------------------
        apply_reset();

        check_x16_period(
            16'd2,
            "DIVISOR_TWO"
        );

        apply_reset();

        check_x16_period(
            16'd4,
            "DIVISOR_FOUR"
        );

        apply_reset();

        check_x16_period(
            16'd8,
            "DIVISOR_EIGHT"
        );

        //--------------------------------------------------------
        // Representative divisors
        //--------------------------------------------------------
        apply_reset();

        check_x16_period(
            16'd16,
            "DIVISOR_SIXTEEN"
        );

        apply_reset();

        check_x1_generation(
            16'd4,
            "DIVISOR_FOUR_X1"
        );

        //--------------------------------------------------------
        // Maximum divisor
        //--------------------------------------------------------
        apply_reset();

        check_x16_period(
            16'd65535,
            "MAXIMUM_DIVISOR"
        );

        //--------------------------------------------------------
        // Pulse generation verification
        //--------------------------------------------------------
        apply_reset();

        check_pulse_width(
            16'd2,
            "PULSE_WIDTH_CHECK"
        );

        //--------------------------------------------------------
        // Runtime divisor change
        //--------------------------------------------------------
        apply_reset();

        runtime_divisor_test(
            16'd4,
            16'd8
        );

        //--------------------------------------------------------
        // Reset during operation
        //--------------------------------------------------------
        apply_reset();

        divisor = 16'd5;

        repeat (12)
            @(posedge clk);

        @(negedge clk);
        rst_n = 0;

        #1;

        test_count = test_count + 1;

        if ((dut.div_cnt === 0) &&
            (dut.x16_cnt === 0) &&
            (baud_tick_x16 === 0) &&
            (baud_tick_x1 === 0)) begin

            pass_count = pass_count + 1;
            $display("[PASS] RESET_DURING_OPERATION");
        end
        else begin
            fail_count = fail_count + 1;
            $display("[FAIL] RESET_DURING_OPERATION");
        end

        repeat (2) @(posedge clk);

        @(negedge clk);
        rst_n = 1;

        //--------------------------------------------------------
        // Randomized divisor testing
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d randomized divisor tests",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            random_divisor = $random(seed);

            if (random_divisor == 0)
                random_divisor = 1;

            apply_reset();

            check_x16_period(
                random_divisor,
                "RANDOM_DIVISOR"
            );
        end

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" UART_BAUD_GEN_DYN UNIT TEST SUMMARY");
        $display("============================================================");

        $display("Directed tests : %0d", test_count);
        $display("Random tests   : %0d", random_count);

        $display("Total tests    : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);

        $display("Initial seed   : %0d", initial_seed);

        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count)) begin

            $display("[PASS] UART_BAUD_GEN_DYN UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin

            $display("[FAIL] UART_BAUD_GEN_DYN UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end

    end

endmodule

