
`timescale 1ns/1fs
`include "adder_unit.v"
module tb_adder_unit;

    // Inputs to DUT
    reg  [31:0] a;
    reg  [31:0] b;
    reg         sub;

    // Output from DUT
    wire [31:0] result;

    // Expected output
    reg [31:0] expected;

    integer test_count;
    integer pass_count;
    integer fail_count;
    integer i;

    // DUT instantiation
    adder_unit dut (
        .a      (a),
        .b      (b),
        .sub    (sub),
        .result (result)
    );
    initial begin
    $fsdbDumpfile("adder.fsdb");
    $fsdbDumpvars(0 , tb_adder_unit, "+all");
    //$fsdbDumpMDA();
    end
    // Self-checking task
    task apply_test;
        input [31:0] operand_a;
        input [31:0] operand_b;
        input        operation;

        begin
            a   = operand_a;
            b   = operand_b;
            sub = operation;

            // Calculate expected result
            if (operation == 1'b0)
                expected = operand_a + operand_b;
            else
                expected = operand_a - operand_b;

            // Allow combinational logic to settle
            #1;

            test_count = test_count + 1;

            if (result === expected) begin
                pass_count = pass_count + 1;
                $display("PASS | Test=%0d | A=%h | B=%h | SUB=%b | RESULT=%h",
                         test_count, a, b, sub, result);
            end
            else begin
                fail_count = fail_count + 1;
                $display("FAIL | Test=%0d | A=%h | B=%h | SUB=%b | EXPECTED=%h | ACTUAL=%h",
                         test_count, a, b, sub, expected, result);
            end
        end
    endtask

    // Main test sequence
    initial begin

        test_count = 0;
        pass_count = 0;
        fail_count = 0;

        a   = 32'b0;
        b   = 32'b0;
        sub = 1'b0;

        $display("--------------------------------------------");
        $display("      32-BIT ADDER UNIT VERIFICATION");
        $display("--------------------------------------------");

        // ---------------------------------------
        // ADDITION TEST CASES (sub = 0)
        // ---------------------------------------

        $display("\n--- ADDITION TESTS ---");

        apply_test(32'h00000000, 32'h00000000, 1'b0);
        apply_test(32'h00000001, 32'h00000001, 1'b0);
        apply_test(32'h00000005, 32'h00000003, 1'b0);
        apply_test(32'h0000000F, 32'h00000001, 1'b0);
        apply_test(32'h000000FF, 32'h00000001, 1'b0);
        apply_test(32'h0000FFFF, 32'h00000001, 1'b0);
        apply_test(32'h7FFFFFFF, 32'h00000001, 1'b0);
        apply_test(32'hFFFFFFFF, 32'h00000001, 1'b0);
        apply_test(32'hFFFFFFFF, 32'hFFFFFFFF, 1'b0);
        apply_test(32'h80000000, 32'h80000000, 1'b0);

        // ---------------------------------------
        // SUBTRACTION TEST CASES (sub = 1)
        // ---------------------------------------

        $display("\n--- SUBTRACTION TESTS ---");

        apply_test(32'h00000000, 32'h00000000, 1'b1);
        apply_test(32'h00000005, 32'h00000003, 1'b1);
        apply_test(32'h00000003, 32'h00000005, 1'b1);
        apply_test(32'h00000010, 32'h00000001, 1'b1);
        apply_test(32'h00000100, 32'h00000001, 1'b1);
        apply_test(32'h00000000, 32'h00000001, 1'b1);
        apply_test(32'hFFFFFFFF, 32'h00000001, 1'b1);
        apply_test(32'h80000000, 32'h00000001, 1'b1);
        apply_test(32'h7FFFFFFF, 32'hFFFFFFFF, 1'b1);
        apply_test(32'hFFFFFFFF, 32'hFFFFFFFF, 1'b1);

        // ---------------------------------------
        // RANDOM TEST CASES
        // ---------------------------------------

        $display("\n--- RANDOM TESTS ---");

        for (i = 0; i < 1000; i = i + 1) begin
            apply_test($urandom, $urandom, i % 2);
        end

        // ---------------------------------------
        // FINAL SUMMARY
        // ---------------------------------------

        $display("\n============================================");
        $display("           VERIFICATION SUMMARY");
        $display("============================================");
        $display("Total Tests : %0d", test_count);
        $display("Passed      : %0d", pass_count);
        $display("Failed      : %0d", fail_count);
        $display("============================================");

        if (fail_count == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: VERIFICATION FAILED");

        $finish;
    end

endmodule

