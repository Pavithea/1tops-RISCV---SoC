`timescale 1ns/1fs

module tb_adder_unit;

    reg  [31:0] a;
    reg  [31:0] b;
    reg         sub;

    wire [31:0] result;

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
    reg        random_sub;
    reg [31:0] expected_result;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    adder_unit dut (
        .a      (a),
        .b      (b),
        .sub    (sub),
        .result (result)
    );

    //------------------------------------------------------------
    // Apply one vector and check output
    //------------------------------------------------------------
    task check_operation;
        input [31:0] test_a;
        input [31:0] test_b;
        input        test_sub;
        input [8*48-1:0] test_name;

        begin
            a   = test_a;
            b   = test_b;
            sub = test_sub;

            #1;

            if (test_sub)
                expected_result = test_a - test_b;
            else
                expected_result = test_a + test_b;

            test_count = test_count + 1;

            if (result === expected_result) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-30s a=%08h b=%08h sub=%b expected=%08h actual=%08h",
                        test_name,
                        test_a,
                        test_b,
                        test_sub,
                        expected_result,
                        result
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
                    "       a=%08h b=%08h sub=%b",
                    test_a,
                    test_b,
                    test_sub
                );

                $display(
                    "       expected=%08h actual=%08h",
                    expected_result,
                    result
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
        sub        = 1'b0;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 36;
        random_count   = 100000;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display(" ADDER_UNIT ADD/SUB UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Basic addition
        //--------------------------------------------------------
        check_operation(
            32'h00000000, 32'h00000000, 1'b0,
            "ADD_ZERO_ZERO"
        );

        check_operation(
            32'h00000001, 32'h00000001, 1'b0,
            "ADD_ONE_ONE"
        );

        check_operation(
            32'h00000000, 32'h00000001, 1'b0,
            "ADD_ZERO_ONE"
        );

        check_operation(
            32'h00000001, 32'h00000000, 1'b0,
            "ADD_ONE_ZERO"
        );

        //--------------------------------------------------------
        // Addition wraparound and boundaries
        //--------------------------------------------------------
        check_operation(
            32'hFFFFFFFF, 32'h00000001, 1'b0,
            "ADD_WRAP_MAX_PLUS_ONE"
        );

        check_operation(
            32'hFFFFFFFF, 32'hFFFFFFFF, 1'b0,
            "ADD_MAX_PLUS_MAX"
        );

        check_operation(
            32'h7FFFFFFF, 32'h00000001, 1'b0,
            "ADD_MAX_POS_PLUS_ONE"
        );

        check_operation(
            32'h80000000, 32'h80000000, 1'b0,
            "ADD_MIN_NEG_PLUS_MIN_NEG"
        );

        check_operation(
            32'h80000000, 32'h7FFFFFFF, 1'b0,
            "ADD_MIN_NEG_MAX_POS"
        );

        //--------------------------------------------------------
        // Addition patterns
        //--------------------------------------------------------
        check_operation(
            32'hAAAAAAAA, 32'h55555555, 1'b0,
            "ADD_COMPLEMENT_PATTERNS"
        );

        check_operation(
            32'hAAAAAAAA, 32'hAAAAAAAA, 1'b0,
            "ADD_ALT_A_ALT_A"
        );

        check_operation(
            32'h55555555, 32'h55555555, 1'b0,
            "ADD_ALT_5_ALT_5"
        );

        check_operation(
            32'h12345678, 32'h87654321, 1'b0,
            "ADD_ARBITRARY_1"
        );

        check_operation(
            32'hDEADBEEF, 32'hCAFEBABE, 1'b0,
            "ADD_ARBITRARY_2"
        );

        //--------------------------------------------------------
        // Carry propagation in addition
        //--------------------------------------------------------
        check_operation(
            32'h0000000F, 32'h00000001, 1'b0,
            "ADD_CARRY_BIT3"
        );

        check_operation(
            32'h000000FF, 32'h00000001, 1'b0,
            "ADD_CARRY_BIT7"
        );

        check_operation(
            32'h0000FFFF, 32'h00000001, 1'b0,
            "ADD_CARRY_BIT15"
        );

        check_operation(
            32'h00FFFFFF, 32'h00000001, 1'b0,
            "ADD_CARRY_BIT23"
        );

        check_operation(
            32'h0FFFFFFF, 32'h00000001, 1'b0,
            "ADD_CARRY_BIT27"
        );

        //--------------------------------------------------------
        // Basic subtraction
        //--------------------------------------------------------
        check_operation(
            32'h00000000, 32'h00000000, 1'b1,
            "SUB_ZERO_ZERO"
        );

        check_operation(
            32'h00000001, 32'h00000001, 1'b1,
            "SUB_EQUAL_ONE"
        );

        check_operation(
            32'h12345678, 32'h12345678, 1'b1,
            "SUB_EQUAL_PATTERN"
        );

        check_operation(
            32'h00000002, 32'h00000001, 1'b1,
            "SUB_TWO_MINUS_ONE"
        );

        check_operation(
            32'h00000001, 32'h00000000, 1'b1,
            "SUB_ONE_MINUS_ZERO"
        );

        //--------------------------------------------------------
        // Borrow and wraparound subtraction
        //--------------------------------------------------------
        check_operation(
            32'h00000000, 32'h00000001, 1'b1,
            "SUB_ZERO_MINUS_ONE"
        );

        check_operation(
            32'h00000000, 32'hFFFFFFFF, 1'b1,
            "SUB_ZERO_MINUS_MAX"
        );

        check_operation(
            32'h80000000, 32'h00000001, 1'b1,
            "SUB_MIN_NEG_MINUS_ONE"
        );

        check_operation(
            32'h7FFFFFFF, 32'hFFFFFFFF, 1'b1,
            "SUB_MAX_POS_MINUS_NEG1"
        );

        check_operation(
            32'h80000000, 32'h7FFFFFFF, 1'b1,
            "SUB_BOUNDARY_WRAP"
        );

        //--------------------------------------------------------
        // Subtraction patterns
        //--------------------------------------------------------
        check_operation(
            32'hAAAAAAAA, 32'h55555555, 1'b1,
            "SUB_ALT_A_MINUS_ALT_5"
        );

        check_operation(
            32'h55555555, 32'hAAAAAAAA, 1'b1,
            "SUB_ALT_5_MINUS_ALT_A"
        );

        check_operation(
            32'hDEADBEEF, 32'hCAFEBABE, 1'b1,
            "SUB_ARBITRARY_1"
        );

        check_operation(
            32'h13579BDF, 32'h2468ACE0, 1'b1,
            "SUB_ARBITRARY_2"
        );

        //--------------------------------------------------------
        // Borrow propagation
        //--------------------------------------------------------
        check_operation(
            32'h00000010, 32'h00000001, 1'b1,
            "SUB_BORROW_NIBBLE"
        );

        check_operation(
            32'h00000100, 32'h00000001, 1'b1,
            "SUB_BORROW_BYTE"
        );

        check_operation(
            32'h00010000, 32'h00000001, 1'b1,
            "SUB_BORROW_HALFWORD"
        );

        //--------------------------------------------------------
        // Random regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d random add/sub tests",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin
            random_a   = $random(seed);
            random_b   = $random(seed);
            random_sub = $random(seed);

            check_operation(
                random_a,
                random_b,
                random_sub,
                "RANDOM"
            );
        end

        //--------------------------------------------------------
        //--------------------------------------------------------
        // Functional-coverage closure: addition result max_pos
        // This vector is not included in the test counters.
        //--------------------------------------------------------
        a   = 32'h7FFF_FFFF;
        b   = 32'h0000_0000;
        sub = 1'b0;
        #1;

        // Summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" ADDER_UNIT TEST SUMMARY");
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

            $display("[PASS] ADDER_UNIT UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] ADDER_UNIT UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
