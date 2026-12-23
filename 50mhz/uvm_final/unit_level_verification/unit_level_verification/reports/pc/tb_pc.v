`timescale 1ns/1fs

module tb_pc;

    reg         clk;
    reg         rst;
    reg         en;
    reg  [31:0] pc_in;

    wire [31:0] pc_out;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    reg         random_rst;
    reg         random_en;
    reg  [31:0] random_pc_in;

    reg  [31:0] expected_pc;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    pc dut (
        .clk    (clk),
        .rst    (rst),
        .en     (en),
        .pc_in  (pc_in),
        .pc_out (pc_out)
    );

    //------------------------------------------------------------
    // Clock: 10 ns period
    //------------------------------------------------------------
    initial begin
        clk = 1'b0;

        forever #5 clk = ~clk;
    end

    //------------------------------------------------------------
    // Apply one complete clock-cycle stimulus and check
    //------------------------------------------------------------
    task check_pc_cycle;
        input        test_rst;
        input        test_en;
        input [31:0] test_pc_in;
        input [8*48-1:0] test_name;

        begin
            /*
             * Apply inputs on falling edge so they are stable
             * before the next rising edge.
             */
            @(negedge clk);

            rst   = test_rst;
            en    = test_en;
            pc_in = test_pc_in;

            /*
             * DUT updates pc_out on this rising edge.
             */
            @(posedge clk);

            /*
             * Wait for nonblocking assignment update.
             */
            #1;

            if (test_rst)
                expected_pc = 32'h00000000;
            else if (test_en)
                expected_pc = test_pc_in;

            /*
             * If rst=0 and en=0, expected_pc is deliberately
             * unchanged, modeling the PC hold behavior.
             */

            test_count = test_count + 1;

            if (pc_out === expected_pc) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-28s rst=%b en=%b pc_in=%08h expected=%08h actual=%08h",
                        test_name,
                        test_rst,
                        test_en,
                        test_pc_in,
                        expected_pc,
                        pc_out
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
                    "       rst=%b en=%b pc_in=%08h",
                    test_rst,
                    test_en,
                    test_pc_in
                );

                $display(
                    "       expected=%08h actual=%08h",
                    expected_pc,
                    pc_out
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main verification sequence
    //------------------------------------------------------------
    initial begin

        rst         = 1'b0;
        en          = 1'b0;
        pc_in       = 32'h00000000;
        expected_pc = 32'h00000000;

        pass_count  = 0;
        fail_count  = 0;
        test_count  = 0;

        directed_count = 14;
        random_count   = 10000;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display(
                "Using command-line seed: %0d",
                initial_seed
            );
        else
            $display(
                "Using default seed: %0d",
                initial_seed
            );

        seed = initial_seed;

        $display("============================================================");
        $display(" RV32I PROGRAM COUNTER UNIT VERIFICATION");
        $display("============================================================");
        $display("Reset type : synchronous active-high");
        $display("Clock      : 10 ns period");
        $display("============================================================");

        //--------------------------------------------------------
        // Directed tests
        //--------------------------------------------------------

        // 1. Reset while enable is low
        check_pc_cycle(
            1'b1,
            1'b0,
            32'h12345678,
            "RESET_EN_LOW"
        );

        // 2. Reset must override enable
        check_pc_cycle(
            1'b1,
            1'b1,
            32'hDEADBEEF,
            "RESET_PRIORITY_OVER_ENABLE"
        );

        // 3. Load first sequential PC
        check_pc_cycle(
            1'b0,
            1'b1,
            32'h00000004,
            "LOAD_PC_00000004"
        );

        // 4. Hold PC when enable is low
        check_pc_cycle(
            1'b0,
            1'b0,
            32'hAAAAAAAA,
            "HOLD_PC_AT_00000004"
        );

        // 5. Load an arbitrary address
        check_pc_cycle(
            1'b0,
            1'b1,
            32'h12345678,
            "LOAD_ARBITRARY_PC"
        );

        // 6. Change pc_in while disabled; output must hold
        check_pc_cycle(
            1'b0,
            1'b0,
            32'h87654321,
            "HOLD_WITH_CHANGING_INPUT"
        );

        // 7. First back-to-back enabled update
        check_pc_cycle(
            1'b0,
            1'b1,
            32'h00000008,
            "BACK_TO_BACK_LOAD_1"
        );

        // 8. Second back-to-back enabled update
        check_pc_cycle(
            1'b0,
            1'b1,
            32'h0000000C,
            "BACK_TO_BACK_LOAD_2"
        );

        // 9. Reset during normal operation
        check_pc_cycle(
            1'b1,
            1'b1,
            32'hFFFFFFFF,
            "RESET_DURING_OPERATION"
        );

        // 10. Hold zero after reset
        check_pc_cycle(
            1'b0,
            1'b0,
            32'h11111111,
            "HOLD_AFTER_RESET"
        );

        // 11. Load maximum address value
        check_pc_cycle(
            1'b0,
            1'b1,
            32'hFFFFFFFF,
            "LOAD_ALL_ONES"
        );

        // 12. Load zero through enable, not reset
        check_pc_cycle(
            1'b0,
            1'b1,
            32'h00000000,
            "LOAD_ZERO_USING_ENABLE"
        );

        // 13. Consecutive reset test
        check_pc_cycle(
            1'b1,
            1'b0,
            32'hCAFEBABE,
            "SECOND_RESET"
        );

        // 14. Load program-memory base pattern
        check_pc_cycle(
            1'b0,
            1'b1,
            32'h00010000,
            "LOAD_PROGRAM_BASE"
        );

        //--------------------------------------------------------
        // Random clock-cycle testing
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d random PC cycles",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            random_pc_in = $random(seed);
            random_en    = $random(seed);

            /*
             * Assert reset approximately once every 32 cycles.
             */
            random_rst =
                (($random(seed) & 32'h0000001F) == 0);

            check_pc_cycle(
                random_rst,
                random_en,
                random_pc_in,
                "RANDOM"
            );
        end

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" PC UNIT TEST SUMMARY");
        $display("============================================================");
        $display("Directed tests : %0d", directed_count);
        $display("Random cycles  : %0d", random_count);
        $display("Total tests    : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);
        $display("Initial seed   : %0d", initial_seed);
        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count) &&
            (test_count ==
             directed_count + random_count)) begin

            $display("[PASS] PC UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] PC UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
