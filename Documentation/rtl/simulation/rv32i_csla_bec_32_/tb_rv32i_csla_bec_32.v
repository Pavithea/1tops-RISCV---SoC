`timescale 1ns/1fs

module tb_rv32i_csla_bec_32;

    reg  [31:0] a;
    reg  [31:0] b;
    reg         cin;

    wire [31:0] sum;
    wire        cout;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    reg [31:0] random_a;
    reg [31:0] random_b;
    reg        random_cin;

    reg [32:0] expected_result;
    reg [32:0] actual_result;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    rv32i_csla_bec_32_ dut (
        .a    (a),
        .b    (b),
        .cin  (cin),
        .sum  (sum),
        .cout (cout)
    );

    //------------------------------------------------------------
    // Apply one vector and compare with mathematical model
    //------------------------------------------------------------
    task check_addition;
        input [31:0] test_a;
        input [31:0] test_b;
        input        test_cin;
        input [8*48-1:0] test_name;

        begin
            a   = test_a;
            b   = test_b;
            cin = test_cin;

            #1;

            expected_result =
                {1'b0, test_a} +
                {1'b0, test_b} +
                test_cin;

            actual_result = {cout, sum};

            test_count = test_count + 1;

            if (actual_result === expected_result) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-28s a=%08h b=%08h cin=%b expected=%09h actual=%09h",
                        test_name,
                        test_a,
                        test_b,
                        test_cin,
                        expected_result,
                        actual_result
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s test=%0d",
                    test_name,
                    test_count
                );

                $display(
                    "       a=%08h b=%08h cin=%b",
                    test_a,
                    test_b,
                    test_cin
                );

                $display(
                    "       expected cout=%b sum=%08h combined=%09h",
                    expected_result[32],
                    expected_result[31:0],
                    expected_result
                );

                $display(
                    "       actual   cout=%b sum=%08h combined=%09h",
                    cout,
                    sum,
                    actual_result
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        a          = 32'h00000000;
        b          = 32'h00000000;
        cin        = 1'b0;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 32;
        random_count   = 100000;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display(" RV32I 32-BIT CSLA-BEC ADDER UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Zero and basic addition
        //--------------------------------------------------------
        check_addition(
            32'h00000000, 32'h00000000, 1'b0,
            "ZERO_PLUS_ZERO_CIN0"
        );

        check_addition(
            32'h00000000, 32'h00000000, 1'b1,
            "ZERO_PLUS_ZERO_CIN1"
        );

        check_addition(
            32'h00000001, 32'h00000001, 1'b0,
            "ONE_PLUS_ONE"
        );

        check_addition(
            32'h00000001, 32'h00000001, 1'b1,
            "ONE_PLUS_ONE_CIN1"
        );

        //--------------------------------------------------------
        // Full-width carry and overflow-wrap cases
        //--------------------------------------------------------
        check_addition(
            32'hFFFFFFFF, 32'h00000000, 1'b0,
            "MAX_PLUS_ZERO"
        );

        check_addition(
            32'hFFFFFFFF, 32'h00000000, 1'b1,
            "MAX_PLUS_CIN"
        );

        check_addition(
            32'hFFFFFFFF, 32'h00000001, 1'b0,
            "MAX_PLUS_ONE"
        );

        check_addition(
            32'hFFFFFFFF, 32'hFFFFFFFF, 1'b0,
            "MAX_PLUS_MAX"
        );

        check_addition(
            32'hFFFFFFFF, 32'hFFFFFFFF, 1'b1,
            "MAX_PLUS_MAX_CIN1"
        );

        //--------------------------------------------------------
        // Signed-boundary bit patterns
        //--------------------------------------------------------
        check_addition(
            32'h7FFFFFFF, 32'h00000001, 1'b0,
            "MAX_POS_PLUS_ONE"
        );

        check_addition(
            32'h80000000, 32'h80000000, 1'b0,
            "MIN_NEG_PLUS_MIN_NEG"
        );

        check_addition(
            32'h80000000, 32'h7FFFFFFF, 1'b0,
            "MIN_NEG_PLUS_MAX_POS"
        );

        check_addition(
            32'h80000000, 32'h7FFFFFFF, 1'b1,
            "BOUNDARIES_WITH_CIN"
        );

        //--------------------------------------------------------
        // Alternating patterns
        //--------------------------------------------------------
        check_addition(
            32'hAAAAAAAA, 32'h55555555, 1'b0,
            "ALTERNATING_COMPLEMENTS"
        );

        check_addition(
            32'hAAAAAAAA, 32'h55555555, 1'b1,
            "ALTERNATING_WITH_CIN"
        );

        check_addition(
            32'hAAAAAAAA, 32'hAAAAAAAA, 1'b0,
            "ALT_A_PLUS_ALT_A"
        );

        check_addition(
            32'h55555555, 32'h55555555, 1'b0,
            "ALT_5_PLUS_ALT_5"
        );

        //--------------------------------------------------------
        // Carry crossing each 4-bit block boundary
        //--------------------------------------------------------
        check_addition(
            32'h0000000F, 32'h00000001, 1'b0,
            "CARRY_BIT3_TO_BIT4"
        );

        check_addition(
            32'h000000FF, 32'h00000001, 1'b0,
            "CARRY_BIT7_TO_BIT8"
        );

        check_addition(
            32'h00000FFF, 32'h00000001, 1'b0,
            "CARRY_BIT11_TO_BIT12"
        );

        check_addition(
            32'h0000FFFF, 32'h00000001, 1'b0,
            "CARRY_BIT15_TO_BIT16"
        );

        check_addition(
            32'h000FFFFF, 32'h00000001, 1'b0,
            "CARRY_BIT19_TO_BIT20"
        );

        check_addition(
            32'h00FFFFFF, 32'h00000001, 1'b0,
            "CARRY_BIT23_TO_BIT24"
        );

        check_addition(
            32'h0FFFFFFF, 32'h00000001, 1'b0,
            "CARRY_BIT27_TO_BIT28"
        );

        check_addition(
            32'hFFFFFFFF, 32'h00000001, 1'b0,
            "CARRY_BIT31_TO_COUT"
        );

        //--------------------------------------------------------
        // Long carry-propagation chains
        //--------------------------------------------------------
        check_addition(
            32'h0000FFFF, 32'hFFFF0001, 1'b0,
            "LONG_CARRY_CHAIN_16"
        );

        check_addition(
            32'h00FFFFFF, 32'hFF000001, 1'b0,
            "LONG_CARRY_CHAIN_24"
        );

        check_addition(
            32'h7FFFFFFF, 32'h00000000, 1'b1,
            "CIN_PROPAGATES_31_BITS"
        );

        check_addition(
            32'hFFFFFFF0, 32'h0000000F, 1'b1,
            "CIN_FULL_WIDTH_CARRY"
        );

        //--------------------------------------------------------
        // Representative arbitrary values
        //--------------------------------------------------------
        check_addition(
            32'h12345678, 32'h87654321, 1'b0,
            "ARBITRARY_PATTERN_1"
        );

        check_addition(
            32'hDEADBEEF, 32'hCAFEBABE, 1'b0,
            "ARBITRARY_PATTERN_2"
        );

        check_addition(
            32'h13579BDF, 32'h2468ACE0, 1'b1,
            "ARBITRARY_PATTERN_3"
        );

        //--------------------------------------------------------
        // Random regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d random 32-bit adder tests",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin
            random_a   = $random(seed);
            random_b   = $random(seed);
            random_cin = $random(seed);

            check_addition(
                random_a,
                random_b,
                random_cin,
                "RANDOM"
            );
        end

        //--------------------------------------------------------
        //--------------------------------------------------------
        // Functional-coverage closure: exact maximum-positive sum
        // This vector is not included in the test counters.
        //--------------------------------------------------------
        a   = 32'h7FFF_FFFF;
        b   = 32'h0000_0000;
        cin = 1'b0;
        #1;

        // Summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" RV32I_CSLA_BEC_32 UNIT TEST SUMMARY");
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

            $display("[PASS] RV32I_CSLA_BEC_32 UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] RV32I_CSLA_BEC_32 UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
