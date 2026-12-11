
`timescale 1ns/1fs
`include "mux_2x1.v"
module mux_2x1_tb;

    // ------------------------------------------------
    // 1. Testbench signals
    // ------------------------------------------------

    reg  [31:0] in_0;
    reg  [31:0] in_1;
    reg         select_line;

    wire [31:0] out;

    reg  [31:0] expected;

    integer test_count;
    integer pass_count;
    integer fail_count;
    integer i;

    // ------------------------------------------------
    // 2. DUT instantiation
    // ------------------------------------------------

    mux_2x1 dut (
        .in_0       (in_0),
        .in_1       (in_1),
        .select_line(select_line),
        .out        (out)
    );

    // ------------------------------------------------
    // 3. FSDB waveform generation
    // ------------------------------------------------

    initial begin
        $fsdbDumpfile("mux_2x1.fsdb");
        $fsdbDumpvars(0, mux_2x1_tb, "+all");
        //$fsdbDumpMDA();
    end

    // ------------------------------------------------
    // 4. Self-checking task
    // ------------------------------------------------

    task check_mux;
        input [31:0] test_in0;
        input [31:0] test_in1;
        input        test_select;
        input [31:0] exp_result;
        input [200*8:1] test_name;

        begin
            in_0       = test_in0;
            in_1       = test_in1;
            select_line = test_select;
            expected   = exp_result;

            // Allow combinational logic to settle
            #1;

            test_count = test_count + 1;

            if (out === expected) begin

                pass_count = pass_count + 1;

                $display(
                    "PASS: %0s | SEL=%b | IN0=%h | IN1=%h | EXPECTED=%h | ACTUAL=%h",
                    test_name, select_line, in_0, in_1, expected, out
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "FAIL: %0s | SEL=%b | IN0=%h | IN1=%h | EXPECTED=%h | ACTUAL=%h",
                    test_name, select_line, in_0, in_1, expected, out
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

        in_0        = 32'b0;
        in_1        = 32'b0;
        select_line = 1'b0;

        $display("--------------------------------------------");
        $display("       32-BIT 2:1 MUX VERIFICATION START");
        $display("--------------------------------------------");

        // ============================================
        // TEST 1: SELECT INPUT 0 (select_line = 0)
        // ============================================

        $display("\n--- SELECT INPUT 0 TESTS ---");

        check_mux(32'h00000000, 32'hFFFFFFFF, 1'b0,
                  32'h00000000, "Select input 0 - zero");

        check_mux(32'h12345678, 32'h87654321, 1'b0,
                  32'h12345678, "Select input 0 - normal");

        check_mux(32'hFFFFFFFF, 32'h00000000, 1'b0,
                  32'hFFFFFFFF, "Select input 0 - all ones");

        check_mux(32'hAAAAAAAA, 32'h55555555, 1'b0,
                  32'hAAAAAAAA, "Select input 0 - alternating bits");

        // ============================================
        // TEST 2: SELECT INPUT 1 (select_line = 1)
        // ============================================

        $display("\n--- SELECT INPUT 1 TESTS ---");

        check_mux(32'h00000000, 32'hFFFFFFFF, 1'b1,
                  32'hFFFFFFFF, "Select input 1 - all ones");

        check_mux(32'h12345678, 32'h87654321, 1'b1,
                  32'h87654321, "Select input 1 - normal");

        check_mux(32'hFFFFFFFF, 32'h00000000, 1'b1,
                  32'h00000000, "Select input 1 - zero");

        check_mux(32'hAAAAAAAA, 32'h55555555, 1'b1,
                  32'h55555555, "Select input 1 - alternating bits");

        // ============================================
        // TEST 3: SAME INPUT VALUES
        // ============================================

        $display("\n--- SAME INPUT TESTS ---");

        check_mux(32'h12345678, 32'h12345678, 1'b0,
                  32'h12345678, "Same inputs - select 0");

        check_mux(32'h12345678, 32'h12345678, 1'b1,
                  32'h12345678, "Same inputs - select 1");

        // ============================================
        // TEST 4: BOUNDARY PATTERNS
        // ============================================

        $display("\n--- BOUNDARY PATTERN TESTS ---");

        check_mux(32'h80000000, 32'h00000001, 1'b0,
                  32'h80000000, "MSB set - select 0");

        check_mux(32'h80000000, 32'h00000001, 1'b1,
                  32'h00000001, "LSB set - select 1");

        check_mux(32'h7FFFFFFF, 32'hFFFFFFFF, 1'b0,
                  32'h7FFFFFFF, "Boundary - select 0");

        check_mux(32'h7FFFFFFF, 32'hFFFFFFFF, 1'b1,
                  32'hFFFFFFFF, "Boundary - select 1");

        // ============================================
        // TEST 5: RANDOM TESTS
        // ============================================

        $display("\n--- RANDOM TESTS ---");

        for (i = 0; i < 1000; i = i + 1) begin

            if (i % 2 == 0)
                check_mux($urandom, $urandom, 1'b0,
                          in_0, "Random select input 0");
            else
                check_mux($urandom, $urandom, 1'b1,
                          in_1, "Random select input 1");

        end

        // ============================================
        // 6. FINAL VERIFICATION SUMMARY
        // ============================================

        $display("\n============================================");
        $display("          MUX UNIT TEST SUMMARY");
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

