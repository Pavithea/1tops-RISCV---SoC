`timescale 1ns/1fs

module tb_csla_bec_block;

    reg  [3:0] a;
    reg  [3:0] b;
    reg        cin;

    wire [3:0] sum;
    wire       cout;

    integer pass_count;
    integer fail_count;
    integer test_count;

    integer a_index;
    integer b_index;
    integer cin_index;

    reg [4:0] expected_result;
    reg [4:0] actual_result;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    csla_bec_block dut (
        .a    (a),
        .b    (b),
        .cin  (cin),
        .sum  (sum),
        .cout (cout)
    );

    //------------------------------------------------------------
    // Apply one combination and check the result
    //------------------------------------------------------------
    task check_addition;
        input [3:0] test_a;
        input [3:0] test_b;
        input       test_cin;

        begin
            a   = test_a;
            b   = test_b;
            cin = test_cin;

            #1;

            expected_result = {1'b0, test_a}
                            + {1'b0, test_b}
                            + test_cin;

            actual_result = {cout, sum};

            test_count = test_count + 1;

            if (actual_result === expected_result) begin
                pass_count = pass_count + 1;

                /*
                 * Print selected important cases only.
                 * All 512 cases are still checked.
                 */
                if (
                    ((test_a == 4'h0) &&
                     (test_b == 4'h0)) ||

                    ((test_a == 4'hF) &&
                     (test_b == 4'hF)) ||

                    ((test_a == 4'h7) &&
                     (test_b == 4'h8)) ||

                    ((test_a == 4'hA) &&
                     (test_b == 4'h5))
                ) begin
                    $display(
                        "[PASS] a=%h b=%h cin=%b expected=%02h actual=%02h",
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
                    "[FAIL] test=%0d a=%h b=%h cin=%b",
                    test_count,
                    test_a,
                    test_b,
                    test_cin
                );

                $display(
                    "       expected: cout=%b sum=%h combined=%02h",
                    expected_result[4],
                    expected_result[3:0],
                    expected_result
                );

                $display(
                    "       actual  : cout=%b sum=%h combined=%02h",
                    cout,
                    sum,
                    actual_result
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main exhaustive test
    //------------------------------------------------------------
    initial begin

        a          = 4'h0;
        b          = 4'h0;
        cin        = 1'b0;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        $display("============================================================");
        $display(" CSLA_BEC_BLOCK EXHAUSTIVE UNIT VERIFICATION");
        $display("============================================================");
        $display("Testing every possible a, b and cin combination");
        $display("Expected combinations: 16 x 16 x 2 = 512");
        $display("============================================================");

        //--------------------------------------------------------
        // Exhaust all possible input combinations
        //--------------------------------------------------------
        for (a_index = 0; a_index < 16; a_index = a_index + 1) begin
            for (b_index = 0; b_index < 16; b_index = b_index + 1) begin
                for (
                    cin_index = 0;
                    cin_index < 2;
                    cin_index = cin_index + 1
                ) begin
                    check_addition(
                        a_index[3:0],
                        b_index[3:0],
                        cin_index[0]
                    );
                end
            end
        end

        //--------------------------------------------------------
        // Toggle-coverage closure: force final a[3] 1->0 transition
        //--------------------------------------------------------
        a   = 4'h0;
        b   = 4'h0;
        cin = 1'b0;
        #1;


        //--------------------------------------------------------
        // Summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" CSLA_BEC_BLOCK UNIT TEST SUMMARY");
        $display("============================================================");
        $display("Verification type : EXHAUSTIVE");
        $display("Expected tests    : 512");
        $display("Total tests       : %0d", test_count);
        $display("Pass count        : %0d", pass_count);
        $display("Fail count        : %0d", fail_count);
        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count) &&
            (test_count == 512)) begin

            $display("[PASS] CSLA_BEC_BLOCK UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] CSLA_BEC_BLOCK UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
