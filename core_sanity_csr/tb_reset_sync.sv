`timescale 1ns/1fs

// ============================================================================
// Testbench : tb_reset_sync
// DUT       : reset_sync
// Purpose   : Exercise asynchronous reset assertion and two-clock
//             synchronous reset deassertion for code coverage.
// Checks    :
//   1. arst_n low asserts srst asynchronously.
//   2. First rising clock after release advances sync_ff1; srst stays high.
//   3. Second rising clock after release clears srst.
//   4. A second asynchronous assertion works while clk is not toggling.
//   5. Both IF branches in reset_sync are exercised.
// ============================================================================

module tb_reset_sync;

    reg  clk;
    reg  arst_n;
    wire srst;

    integer errors;

    reset_sync dut (
        .clk   (clk),
        .arst_n(arst_n),
        .srst  (srst)
    );

    // 10 ns clock period
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task automatic check_srst;
        input expected;
        input [8*80-1:0] test_name;
        begin
            #1;
            if (srst !== expected) begin
                $display("[FAIL] %0s: expected srst=%b, observed srst=%b at %0t",
                         test_name, expected, srst, $time);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: srst=%b at %0t",
                         test_name, srst, $time);
            end
        end
    endtask

    initial begin
        errors = 0;
        arst_n = 1'b1;

        // ------------------------------------------------------------
        // Test 1: Asynchronous assertion (no clock edge required)
        // ------------------------------------------------------------
        #2;
        arst_n = 1'b0;
        check_srst(1'b1, "Async assertion: srst must assert immediately");

        // Keep reset asserted across clock edges.
        repeat (2) @(posedge clk);
        check_srst(1'b1, "Reset held active");

        // ------------------------------------------------------------
        // Test 2: Synchronous deassertion after reset release
        // ------------------------------------------------------------
        @(negedge clk);
        arst_n = 1'b1;

        // First active clock: sync_ff1 becomes 0, sync_ff2 captures
        // the previous sync_ff1=1, so srst must remain asserted.
        @(posedge clk);
        check_srst(1'b1, "First clock after release: reset remains asserted");

        // Second active clock: sync_ff2 captures sync_ff1=0.
        @(posedge clk);
        check_srst(1'b0, "Second clock after release: reset deasserts");

        // Allow another clock to verify stable inactive reset.
        @(posedge clk);
        check_srst(1'b0, "Reset remains deasserted");

        // ------------------------------------------------------------
        // Test 3: Re-assert asynchronously while clock is between edges
        // ------------------------------------------------------------
        @(negedge clk);
        #2;
        arst_n = 1'b0;
        check_srst(1'b1, "Second async assertion between clock edges");

        // ------------------------------------------------------------
        // Test 4: Release a second time and verify two-clock latency
        // ------------------------------------------------------------
        @(negedge clk);
        arst_n = 1'b1;

        @(posedge clk);
        check_srst(1'b1, "Second release: first clock");

        @(posedge clk);
        check_srst(1'b0, "Second release: second clock");

        // ------------------------------------------------------------
        // Final result
        // ------------------------------------------------------------
        if (errors == 0) begin
            $display("==================================================");
            $display("PASS: reset_sync directed test completed");
            $display("==================================================");
            $finish;
        end else begin
            $fatal(1, "FAIL: reset_sync test completed with %0d errors", errors);
        end
    end

    // Independent watchdog to prevent a hung simulation.
    initial begin
        #500;
        $fatal(1, "TIMEOUT: tb_reset_sync did not complete");
    end

endmodule
