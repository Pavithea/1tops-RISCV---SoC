`timescale 1ns/1fs

module tb_mux_2x1;

    reg  [31:0] in_0;
    reg  [31:0] in_1;
    reg         select_line;

    wire [31:0] out;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    reg [31:0] random_in_0;
    reg [31:0] random_in_1;
    reg        random_select;
    reg [31:0] expected_out;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    mux_2x1 dut (
        .in_0        (in_0),
        .in_1        (in_1),
        .select_line (select_line),
        .out         (out)
    );

    //------------------------------------------------------------
    // Apply stimulus and check result
    //------------------------------------------------------------
    task check_mux;
        input [31:0] test_in_0;
        input [31:0] test_in_1;
        input        test_select;
        input [8*40-1:0] test_name;

        begin
            in_0        = test_in_0;
            in_1        = test_in_1;
            select_line = test_select;

            #1;

            test_count = test_count + 1;

            if (test_select === 1'b1)
                expected_out = test_in_1;
            else
                expected_out = test_in_0;

            if (out === expected_out) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-20s sel=%b in_0=%08h in_1=%08h out=%08h",
                        test_name,
                        test_select,
                        test_in_0,
                        test_in_1,
                        out
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-20s test=%0d sel=%b",
                    test_name,
                    test_count,
                    test_select
                );

                $display(
                    "       in_0=%08h in_1=%08h expected=%08h actual=%08h",
                    test_in_0,
                    test_in_1,
                    expected_out,
                    out
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Explicit X/Z select check
    //------------------------------------------------------------
    task check_unknown_select;
        input [31:0] test_in_0;
        input [31:0] test_in_1;
        input        use_z;
        input [8*40-1:0] test_name;

        begin
            in_0 = test_in_0;
            in_1 = test_in_1;

            if (use_z)
                select_line = 1'bz;
            else
                select_line = 1'bx;

            #1;

            test_count  = test_count + 1;
            expected_out = test_in_0;

            /*
             * The current RTL case statement uses:
             * default: out = in_0;
             *
             * Therefore X or Z on select_line is expected
             * to select in_0.
             */
            if (out === expected_out) begin
                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-20s sel=%b expected=%08h actual=%08h",
                    test_name,
                    select_line,
                    expected_out,
                    out
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-20s sel=%b expected=%08h actual=%08h",
                    test_name,
                    select_line,
                    expected_out,
                    out
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        in_0          = 32'h00000000;
        in_1          = 32'h00000000;
        select_line   = 1'b0;

        pass_count    = 0;
        fail_count    = 0;
        test_count    = 0;

        random_count  = 10000;
        directed_count = 16;

        seed         = 1;
initial_seed = 1;

if ($value$plusargs("SEED=%d", initial_seed))
    $display("Using command-line seed: %0d", initial_seed);
else
    $display("Using default seed: %0d", initial_seed);

seed = initial_seed;

        $display("============================================================");
        $display(" RV32I 2-TO-1 MULTIPLEXER UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Selection tests
        //--------------------------------------------------------
        check_mux(
            32'h11111111,
            32'h22222222,
            1'b0,
            "SELECT_IN_0"
        );

        check_mux(
            32'h11111111,
            32'h22222222,
            1'b1,
            "SELECT_IN_1"
        );

        //--------------------------------------------------------
        // Zero and all-one values
        //--------------------------------------------------------
        check_mux(
            32'h00000000,
            32'hFFFFFFFF,
            1'b0,
            "ZERO_FROM_IN_0"
        );

        check_mux(
            32'h00000000,
            32'hFFFFFFFF,
            1'b1,
            "ONES_FROM_IN_1"
        );

        check_mux(
            32'hFFFFFFFF,
            32'h00000000,
            1'b0,
            "ONES_FROM_IN_0"
        );

        check_mux(
            32'hFFFFFFFF,
            32'h00000000,
            1'b1,
            "ZERO_FROM_IN_1"
        );

        //--------------------------------------------------------
        // Alternating values
        //--------------------------------------------------------
        check_mux(
            32'hAAAAAAAA,
            32'h55555555,
            1'b0,
            "ALT_A_FROM_IN_0"
        );

        check_mux(
            32'hAAAAAAAA,
            32'h55555555,
            1'b1,
            "ALT_5_FROM_IN_1"
        );

        //--------------------------------------------------------
        // Equal input values
        //--------------------------------------------------------
        check_mux(
            32'h12345678,
            32'h12345678,
            1'b0,
            "EQUAL_INPUT_SEL_0"
        );

        check_mux(
            32'h12345678,
            32'h12345678,
            1'b1,
            "EQUAL_INPUT_SEL_1"
        );

        //--------------------------------------------------------
        // Boundary and walking-bit patterns
        //--------------------------------------------------------
        check_mux(
            32'h00000001,
            32'h80000000,
            1'b0,
            "LSB_FROM_IN_0"
        );

        check_mux(
            32'h00000001,
            32'h80000000,
            1'b1,
            "MSB_FROM_IN_1"
        );

        check_mux(
            32'h7FFFFFFF,
            32'h80000000,
            1'b0,
            "MAX_POS_FROM_IN_0"
        );

        check_mux(
            32'h7FFFFFFF,
            32'h80000000,
            1'b1,
            "MIN_NEG_FROM_IN_1"
        );

        //--------------------------------------------------------
        // X and Z select behavior
        //--------------------------------------------------------
        check_unknown_select(
            32'hCAFE1234,
            32'hDEADBEEF,
            1'b0,
            "SELECT_X_DEFAULT"
        );

        check_unknown_select(
            32'h13579BDF,
            32'h2468ACE0,
            1'b1,
            "SELECT_Z_DEFAULT"
        );

        //--------------------------------------------------------
        // Random tests
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display("Starting %0d random mux_2x1 tests", random_count);
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin
            random_in_0   = $random(seed);
            random_in_1   = $random(seed);
            random_select = $random(seed);

            check_mux(
                random_in_0,
                random_in_1,
                random_select,
                "RANDOM"
            );
        end

                //--------------------------------------------------------
        // Summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" MUX_2X1 UNIT TEST SUMMARY");
        $display("============================================================");
        $display("Directed tests : %0d", directed_count);
        $display("Random tests   : %0d", random_count);
        $display("Total tests    : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);
        $display("Initial seed   : %0d", initial_seed);
        $display("============================================================");
        if ((fail_count == 0) &&
            (pass_count == test_count) &&
            (test_count == directed_count + random_count)) begin

            $display("[PASS] MUX_2X1 UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] MUX_2X1 UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
