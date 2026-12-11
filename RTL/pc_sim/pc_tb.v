
`timescale 1ns/1ps
`include "pc.v"
module pc_tb;

    // ------------------------------------------------
    // 1. Testbench signals
    // ------------------------------------------------

    reg         clk;
    reg         rst;
    reg         en;
    reg  [31:0] pc_in;

    wire [31:0] pc_out;

    integer test_count;
    integer pass_count;
    integer fail_count;

    // ------------------------------------------------
    // 2. DUT instantiation
    // DUT = Design Under Test
    // ------------------------------------------------

    pc dut (
        .clk    (clk),
        .rst    (rst),
        .en     (en),
        .pc_in  (pc_in),
        .pc_out (pc_out)
    );

    // ------------------------------------------------
    // 3. Clock generation
    // Clock period = 10 ns
    // ------------------------------------------------
    initial begin
    $fsdbDumpfile("pc.fsdb");
    $fsdbDumpvars(0 , pc_tb, "+all");
    //$fsdbDumpMDA();
    end
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ------------------------------------------------
    // 4. Self-checking task
    // ------------------------------------------------

    task check_pc;
        input [31:0] expected;
        input [200*8:1] test_name;

        begin
            test_count = test_count + 1;

            if (pc_out === expected) begin
                pass_count = pass_count + 1;

                $display(
                    "PASS: %0s | Expected = %h | Actual = %h",
                    test_name, expected, pc_out
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "FAIL: %0s | Expected = %h | Actual = %h",
                    test_name, expected, pc_out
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

        rst   = 1'b0;
        en    = 1'b0;
        pc_in = 32'h00000000;

        $display("------------------------------------");
        $display("     PC UNIT VERIFICATION START");
        $display("------------------------------------");

        // TEST 1: Synchronous reset
        @(negedge clk);
        rst   = 1'b1;
        en    = 1'b0;
        pc_in = 32'h12345678;

        @(posedge clk);
        #1;
        check_pc(32'h00000000, "Synchronous reset");

        // TEST 2: Reset priority over enable
        @(negedge clk);
        rst   = 1'b1;
        en    = 1'b1;
        pc_in = 32'hABCDEF12;

        @(posedge clk);
        #1;
        check_pc(32'h00000000, "Reset priority over enable");

        // TEST 3: Load PC address
        @(negedge clk);
        rst   = 1'b0;
        en    = 1'b1;
        pc_in = 32'h00000100;

        @(posedge clk);
        #1;
        check_pc(32'h00000100, "Load PC address");

        // TEST 4: Hold PC when enable is low
        @(negedge clk);
        en    = 1'b0;
        pc_in = 32'h00000200;

        @(posedge clk);
        #1;
        check_pc(32'h00000100, "Hold previous PC");

        // TEST 5: Load a new PC address
        @(negedge clk);
        en    = 1'b1;
        pc_in = 32'h00000200;

        @(posedge clk);
        #1;
        check_pc(32'h00000200, "Load next PC address");

        // TEST 6: Consecutive PC updates
        @(negedge clk);
        pc_in = 32'h00000300;

        @(posedge clk);
        #1;
        check_pc(32'h00000300, "Consecutive update 1");

        @(negedge clk);
        pc_in = 32'h00000400;

        @(posedge clk);
        #1;
        check_pc(32'h00000400, "Consecutive update 2");

        // TEST 7: Load zero address
        @(negedge clk);
        pc_in = 32'h00000000;

        @(posedge clk);
        #1;
        check_pc(32'h00000000, "Load zero address");

        // TEST 8: Maximum 32-bit address
        @(negedge clk);
        pc_in = 32'hFFFFFFFF;

        @(posedge clk);
        #1;
        check_pc(32'hFFFFFFFF, "Maximum address");

        // TEST 9: MSB boundary
        @(negedge clk);
        pc_in = 32'h80000000;

        @(posedge clk);
        #1;
        check_pc(32'h80000000, "MSB boundary address");

        // TEST 10: Hold maximum boundary value
        @(negedge clk);
        en    = 1'b0;
        pc_in = 32'h00000010;

        @(posedge clk);
        #1;
        check_pc(32'h80000000, "Hold boundary address");

        // ------------------------------------------------
        // 6. Final verification summary
        // ------------------------------------------------

        $display("------------------------------------");
        $display("       PC UNIT TEST SUMMARY");
        $display("------------------------------------");

        $display("Total Tests : %0d", test_count);
        $display("Passed      : %0d", pass_count);
        $display("Failed      : %0d", fail_count);

        if (fail_count == 0) begin
            $display("RESULT: ALL PC TESTS PASSED");
        end
        else begin
            $display("RESULT: PC VERIFICATION FAILED");
        end

        $display("------------------------------------");

        $finish;
    end

endmodule

