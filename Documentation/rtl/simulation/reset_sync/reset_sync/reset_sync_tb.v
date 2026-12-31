
`timescale 1ns/1fs

// ============================================================================
// Testbench : tb_reset_sync
// Module    : reset_sync
// Purpose   : Comprehensive verification of asynchronous assertion and
//             two-clock synchronous deassertion of reset.
// ============================================================================

module tb_reset_sync;

    reg clk;
    reg arst_n;

    wire srst;

    integer pass_count;
    integer fail_count;
    integer test_count;

    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;
    integer delay_cycles;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    reset_sync dut (
        .clk   (clk),
        .arst_n(arst_n),
        .srst  (srst)
    );

    //------------------------------------------------------------
    // Clock generation
    //------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    //------------------------------------------------------------
    // Self-checking task
    //------------------------------------------------------------
    task check_reset;
        input expected_srst;
        input [8*40-1:0] test_name;

        begin
            #1;

            test_count = test_count + 1;

            if (srst === expected_srst) begin

                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-30s arst_n=%b expected=%b actual=%b",
                        test_name,
                        arst_n,
                        expected_srst,
                        srst
                    );
                end

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-30s test=%0d",
                    test_name,
                    test_count
                );

                $display(
                    "       arst_n=%b expected=%b actual=%b",
                    arst_n,
                    expected_srst,
                    srst
                );

            end
        end
    endtask

    //------------------------------------------------------------
    // Main verification sequence
    //------------------------------------------------------------
    initial begin

        arst_n = 1'b1;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 12;
        random_count = 1000;

        seed = 1;
        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display("       RESET SYNCHRONIZER UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // TEST 1: Initial asynchronous reset assertion
        //--------------------------------------------------------

        #2 arst_n = 1'b0;

        check_reset(
            1'b1,
            "ASYNC_RESET_ASSERTION"
        );

        //--------------------------------------------------------
        // TEST 2: Reset remains asserted
        //--------------------------------------------------------

        repeat (3) begin
            @(posedge clk);
            check_reset(
                1'b1,
                "RESET_HELD_ACTIVE"
            );
        end

        //--------------------------------------------------------
        // TEST 3: Deassert reset
        //--------------------------------------------------------

        @(negedge clk);
        arst_n = 1'b1;

        check_reset(
            1'b1,
            "RESET_AFTER_DEASSERTION"
        );

        //--------------------------------------------------------
        // TEST 4: First clock edge
        //--------------------------------------------------------

        @(posedge clk);

        check_reset(
            1'b1,
            "FIRST_CLOCK_EDGE"
        );

        //--------------------------------------------------------
        // TEST 5: Second clock edge
        //--------------------------------------------------------

        @(posedge clk);

        check_reset(
            1'b0,
            "SECOND_CLOCK_EDGE"
        );

        //--------------------------------------------------------
        // TEST 6: Normal operation
        //--------------------------------------------------------

        repeat (3) begin
            @(posedge clk);

            check_reset(
                1'b0,
                "NORMAL_OPERATION"
            );
        end

        //--------------------------------------------------------
        // TEST 7: Asynchronous assertion during operation
        //--------------------------------------------------------

        #2 arst_n = 1'b0;

        check_reset(
            1'b1,
            "ASYNC_ASSERT_DURING_OPERATION"
        );

        //--------------------------------------------------------
        // TEST 8: Hold reset for multiple clock cycles
        //--------------------------------------------------------

        repeat (5) begin
            @(posedge clk);

            check_reset(
                1'b1,
                "MULTIPLE_CYCLE_RESET"
            );
        end

        //--------------------------------------------------------
        // TEST 9: Second reset release
        //--------------------------------------------------------

        @(negedge clk);
        arst_n = 1'b1;

        check_reset(
            1'b1,
            "SECOND_RESET_RELEASE"
        );

        @(posedge clk);

        check_reset(
            1'b1,
            "SECOND_RELEASE_FIRST_EDGE"
        );

        @(posedge clk);

        check_reset(
            1'b0,
            "SECOND_RELEASE_SECOND_EDGE"
        );

        //--------------------------------------------------------
        // TEST 10: Randomized reset verification
        //--------------------------------------------------------

        $display("------------------------------------------------------------");
        $display("Starting %0d randomized reset tests", random_count);
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            // Wait for a random number of clock cycles
            delay_cycles = ($random(seed) & 32'h00000003);

            repeat (delay_cycles) begin
                @(negedge clk);
            end

            // Asynchronous reset assertion
            #2 arst_n = 1'b0;

            check_reset(
                1'b1,
                "RANDOM_ASYNC_ASSERTION"
            );

            // Hold reset for 1 to 4 clock cycles
            delay_cycles = (($random(seed) & 32'h00000003) + 1);

            repeat (delay_cycles) begin
                @(posedge clk);

                check_reset(
                    1'b1,
                    "RANDOM_RESET_HOLD"
                );
            end

            // Release reset asynchronously
            @(negedge clk);
            arst_n = 1'b1;

            check_reset(
                1'b1,
                "RANDOM_RESET_RELEASE"
            );

            // First rising edge: reset must remain active
            @(posedge clk);

            check_reset(
                1'b1,
                "RANDOM_FIRST_CLOCK"
            );

            // Second rising edge: reset must deassert
            @(posedge clk);

            check_reset(
                1'b0,
                "RANDOM_SECOND_CLOCK"
            );

        end

        //--------------------------------------------------------
        // Final verification summary
        //--------------------------------------------------------

        $display("");
        $display("============================================================");
        $display("          RESET_SYNC UNIT TEST SUMMARY");
        $display("============================================================");

        $display("Directed tests : %0d", directed_count);
        $display("Random cycles  : %0d", random_count);
        $display("Total checks   : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);
        $display("Initial seed   : %0d", initial_seed);

        $display("============================================================");

        if (fail_count == 0) begin
            $display("[PASS] RESET_SYNC UNIT SIGNOFF");
            $display("* TEST PASS *");
        end
        else begin
            $display("[FAIL] RESET_SYNC UNIT SIGNOFF");
            $display("* TEST FAIL *");
        end

        $display("============================================================");

        $finish;

    end

endmodule

