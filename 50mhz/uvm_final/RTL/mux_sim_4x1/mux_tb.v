
`timescale 1ns/1fs
`include "mux_4x1.v"
module mux_4x1_tb;

    // ------------------------------------------------
    // 1. Testbench signals
    // ------------------------------------------------

    reg  [31:0] in_0;
    reg  [31:0] in_1;
    reg  [31:0] in_2;
    reg  [31:0] in_3;

    reg  [1:0] select_line;

    wire [31:0] out;

    reg  [31:0] expected;

    integer test_count;
    integer pass_count;
    integer fail_count;
    integer i;

    reg [31:0] random_in0;
    reg [31:0] random_in1;
    reg [31:0] random_in2;
    reg [31:0] random_in3;

    // ------------------------------------------------
    // 2. DUT instantiation
    // ------------------------------------------------

    mux_4x1 dut (
        .in_0       (in_0),
        .in_1       (in_1),
        .in_2       (in_2),
        .in_3       (in_3),
        .select_line(select_line),
        .out        (out)
    );

    // ------------------------------------------------
    // 3. FSDB waveform generation
    // ------------------------------------------------

    initial begin
        $fsdbDumpfile("mux_4x1.fsdb");
        $fsdbDumpvars(0, mux_4x1_tb, "+all");
        //$fsdbDumpMDA();
    end

    // ------------------------------------------------
    // 4. Self-checking task
    // ------------------------------------------------

    task check_mux;
        input [31:0] test_in0;
        input [31:0] test_in1;
        input [31:0] test_in2;
        input [31:0] test_in3;
        input [1:0]  test_select;
        input [31:0] exp_result;
        input [200*8:1] test_name;

        begin
            in_0        = test_in0;
            in_1        = test_in1;
            in_2        = test_in2;
            in_3        = test_in3;
            select_line = test_select;
            expected    = exp_result;

            // Allow combinational logic to settle
            #1;

            test_count = test_count + 1;

            if (out === expected) begin

                pass_count = pass_count + 1;

                $display(
                    "PASS: %0s | SEL=%b | OUT=%h | EXPECTED=%h",
                    test_name, select_line, out, expected
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "FAIL: %0s | SEL=%b | OUT=%h | EXPECTED=%h",
                    test_name, select_line, out, expected
                );

            end
        end
    endtask

    // ------------------------------------------------
    // 5. Main test sequence
    // ------------------------------------------------

    initial begin

        test_count = 0;
        pass_count = 0;
        fail_count = 0;

        in_0 = 32'b0;
        in_1 = 32'b0;
        in_2 = 32'b0;
        in_3 = 32'b0;
        select_line = 2'b00;

        $display("--------------------------------------------");
        $display("       32-BIT 4:1 MUX VERIFICATION START");
        $display("--------------------------------------------");

        // ============================================
        // TEST 1: SELECT INPUT 0 (00)
        // ============================================

        $display("\n--- SELECT INPUT 0 TESTS ---");

        check_mux(32'h12345678, 32'h87654321,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b00, 32'h12345678, "Select input 0");

        check_mux(32'hFFFFFFFF, 32'h00000000,
                  32'h11111111, 32'h22222222,
                  2'b00, 32'hFFFFFFFF, "Select input 0 all ones");

        // ============================================
        // TEST 2: SELECT INPUT 1 (01)
        // ============================================

        $display("\n--- SELECT INPUT 1 TESTS ---");

        check_mux(32'h12345678, 32'h87654321,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b01, 32'h87654321, "Select input 1");

        check_mux(32'h00000000, 32'hFFFFFFFF,
                  32'h11111111, 32'h22222222,
                  2'b01, 32'hFFFFFFFF, "Select input 1 all ones");

        // ============================================
        // TEST 3: SELECT INPUT 2 (10)
        // ============================================

        $display("\n--- SELECT INPUT 2 TESTS ---");

        check_mux(32'h12345678, 32'h87654321,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b10, 32'hAAAAAAAA, "Select input 2");

        check_mux(32'h00000000, 32'h11111111,
                  32'hFFFFFFFF, 32'h22222222,
                  2'b10, 32'hFFFFFFFF, "Select input 2 all ones");

        // ============================================
        // TEST 4: SELECT INPUT 3 (11)
        // ============================================

        $display("\n--- SELECT INPUT 3 TESTS ---");

        check_mux(32'h12345678, 32'h87654321,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b11, 32'h55555555, "Select input 3");

        check_mux(32'h00000000, 32'h11111111,
                  32'h22222222, 32'hFFFFFFFF,
                  2'b11, 32'hFFFFFFFF, "Select input 3 all ones");

        // ============================================
        // TEST 5: ZERO INPUTS
        // ============================================

        $display("\n--- ZERO INPUT TESTS ---");

        check_mux(32'h00000000, 32'h00000000,
                  32'h00000000, 32'h00000000,
                  2'b00, 32'h00000000, "All zero - select 0");

        check_mux(32'h00000000, 32'h00000000,
                  32'h00000000, 32'h00000000,
                  2'b01, 32'h00000000, "All zero - select 1");

        check_mux(32'h00000000, 32'h00000000,
                  32'h00000000, 32'h00000000,
                  2'b10, 32'h00000000, "All zero - select 2");

        check_mux(32'h00000000, 32'h00000000,
                  32'h00000000, 32'h00000000,
                  2'b11, 32'h00000000, "All zero - select 3");

        // ============================================
        // TEST 6: ALTERNATING BIT PATTERNS
        // ============================================

        $display("\n--- ALTERNATING PATTERN TESTS ---");

        check_mux(32'hAAAAAAAA, 32'h55555555,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b00, 32'hAAAAAAAA, "Pattern select 0");

        check_mux(32'hAAAAAAAA, 32'h55555555,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b01, 32'h55555555, "Pattern select 1");

        check_mux(32'hAAAAAAAA, 32'h55555555,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b10, 32'hAAAAAAAA, "Pattern select 2");

        check_mux(32'hAAAAAAAA, 32'h55555555,
                  32'hAAAAAAAA, 32'h55555555,
                  2'b11, 32'h55555555, "Pattern select 3");

        // ============================================
        // TEST 7: RANDOM TESTS
        // ============================================

        $display("\n--- RANDOM TESTS ---");

        for (i = 0; i < 1000; i = i + 1) begin

            random_in0 = $urandom;
            random_in1 = $urandom;
            random_in2 = $urandom;
            random_in3 = $urandom;

            case (i % 4)

                0: check_mux(random_in0, random_in1,
                             random_in2, random_in3,
                             2'b00, random_in0, "Random select 0");

                1: check_mux(random_in0, random_in1,
                             random_in2, random_in3,
                             2'b01, random_in1, "Random select 1");

                2: check_mux(random_in0, random_in1,
                             random_in2, random_in3,
                             2'b10, random_in2, "Random select 2");

                3: check_mux(random_in0, random_in1,
                             random_in2, random_in3,
                             2'b11, random_in3, "Random select 3");

            endcase

        end

        // ============================================
        // 6. FINAL VERIFICATION SUMMARY
        // ============================================

        $display("\n============================================");
        $display("           4:1 MUX TEST SUMMARY");
        $display("============================================");

        $display("Total Tests : %0d", test_count);
        $display("Passed      : %0d", pass_count);
        $display("Failed      : %0d", fail_count);

        if (fail_count == 0)
            $display("RESULT: ALL MUX TESTS PASSED");
        else
            $display("RESULT: MUX VERIFICATION FAILED");

        $display("============================================");

        $finish;

    end

endmodule

