`timescale 1ns/1fs

module tb_mux_4x1;

    reg  [31:0] in_0;
    reg  [31:0] in_1;
    reg  [31:0] in_2;
    reg  [31:0] in_3;
    reg  [ 1:0] select_line;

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
    reg [31:0] random_in_2;
    reg [31:0] random_in_3;
    reg [ 1:0] random_select;

    reg [31:0] expected_out;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    mux_4x1 dut (
        .in_0        (in_0),
        .in_1        (in_1),
        .in_2        (in_2),
        .in_3        (in_3),
        .select_line (select_line),
        .out         (out)
    );

    //------------------------------------------------------------
    // Apply valid select stimulus and check output
    //------------------------------------------------------------
    task check_mux;
        input [31:0] test_in_0;
        input [31:0] test_in_1;
        input [31:0] test_in_2;
        input [31:0] test_in_3;
        input [ 1:0] test_select;
        input [8*40-1:0] test_name;

        begin
            in_0        = test_in_0;
            in_1        = test_in_1;
            in_2        = test_in_2;
            in_3        = test_in_3;
            select_line = test_select;

            #1;

            test_count = test_count + 1;

            case (test_select)
                2'b00: expected_out = test_in_0;
                2'b01: expected_out = test_in_1;
                2'b10: expected_out = test_in_2;
                2'b11: expected_out = test_in_3;
                default: expected_out = test_in_0;
            endcase

            if (out === expected_out) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-22s sel=%b expected=%08h actual=%08h",
                        test_name,
                        test_select,
                        expected_out,
                        out
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-22s test=%0d sel=%b",
                    test_name,
                    test_count,
                    test_select
                );

                $display(
                    "       in0=%08h in1=%08h in2=%08h in3=%08h",
                    test_in_0,
                    test_in_1,
                    test_in_2,
                    test_in_3
                );

                $display(
                    "       expected=%08h actual=%08h",
                    expected_out,
                    out
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Check RTL default behavior for X/Z select values
    //------------------------------------------------------------
    task check_unknown_select;
        input [31:0] test_in_0;
        input [31:0] test_in_1;
        input [31:0] test_in_2;
        input [31:0] test_in_3;
        input [ 1:0] test_select;
        input [8*40-1:0] test_name;

        begin
            in_0        = test_in_0;
            in_1        = test_in_1;
            in_2        = test_in_2;
            in_3        = test_in_3;
            select_line = test_select;

            #1;

            test_count   = test_count + 1;
            expected_out = test_in_0;

            /*
             * Current RTL behavior:
             * default: out = in_0;
             *
             * Therefore any X/Z-containing select value
             * is expected to select in_0.
             */
            if (out === expected_out) begin
                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-22s sel=%b expected=%08h actual=%08h",
                    test_name,
                    select_line,
                    expected_out,
                    out
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-22s sel=%b expected=%08h actual=%08h",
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

        in_0        = 32'h00000000;
        in_1        = 32'h00000000;
        in_2        = 32'h00000000;
        in_3        = 32'h00000000;
        select_line = 2'b00;

        pass_count  = 0;
        fail_count  = 0;
        test_count  = 0;

        random_count   = 10000;
        directed_count = 28;

        seed         = 1;
        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display(" RV32I 4-TO-1 MULTIPLEXER UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // Basic selection tests
        //--------------------------------------------------------
        check_mux(
            32'h11111111,
            32'h22222222,
            32'h33333333,
            32'h44444444,
            2'b00,
            "SELECT_IN_0"
        );

        check_mux(
            32'h11111111,
            32'h22222222,
            32'h33333333,
            32'h44444444,
            2'b01,
            "SELECT_IN_1"
        );

        check_mux(
            32'h11111111,
            32'h22222222,
            32'h33333333,
            32'h44444444,
            2'b10,
            "SELECT_IN_2"
        );

        check_mux(
            32'h11111111,
            32'h22222222,
            32'h33333333,
            32'h44444444,
            2'b11,
            "SELECT_IN_3"
        );

        //--------------------------------------------------------
        // Zero and all-one tests
        //--------------------------------------------------------
        check_mux(
            32'h00000000,
            32'hFFFFFFFF,
            32'hAAAAAAAA,
            32'h55555555,
            2'b00,
            "ZERO_FROM_IN_0"
        );

        check_mux(
            32'h00000000,
            32'hFFFFFFFF,
            32'hAAAAAAAA,
            32'h55555555,
            2'b01,
            "ONES_FROM_IN_1"
        );

        check_mux(
            32'h00000000,
            32'hFFFFFFFF,
            32'hAAAAAAAA,
            32'h55555555,
            2'b10,
            "ALT_A_FROM_IN_2"
        );

        check_mux(
            32'h00000000,
            32'hFFFFFFFF,
            32'hAAAAAAAA,
            32'h55555555,
            2'b11,
            "ALT_5_FROM_IN_3"
        );

        //--------------------------------------------------------
        //--------------------------------------------------------
        // Functional cross-coverage completion tests
        //--------------------------------------------------------
        check_mux(
            32'hFFFFFFFF,
            32'h11111111,
            32'h22222222,
            32'h33333333,
            2'b00,
            "ONES_FROM_IN_0"
        );

        check_mux(
            32'h11111111,
            32'h00000000,
            32'h22222222,
            32'h33333333,
            2'b01,
            "ZERO_FROM_IN_1"
        );

        check_mux(
            32'h11111111,
            32'h22222222,
            32'h00000000,
            32'h33333333,
            2'b10,
            "ZERO_FROM_IN_2"
        );

        check_mux(
            32'h11111111,
            32'h22222222,
            32'h33333333,
            32'hFFFFFFFF,
            2'b11,
            "ONES_FROM_IN_3"
        );

        // Equal input tests
        //--------------------------------------------------------
        check_mux(
            32'h12345678,
            32'h12345678,
            32'h12345678,
            32'h12345678,
            2'b00,
            "EQUAL_INPUT_SEL_0"
        );

        check_mux(
            32'h12345678,
            32'h12345678,
            32'h12345678,
            32'h12345678,
            2'b01,
            "EQUAL_INPUT_SEL_1"
        );

        check_mux(
            32'h12345678,
            32'h12345678,
            32'h12345678,
            32'h12345678,
            2'b10,
            "EQUAL_INPUT_SEL_2"
        );

        check_mux(
            32'h12345678,
            32'h12345678,
            32'h12345678,
            32'h12345678,
            2'b11,
            "EQUAL_INPUT_SEL_3"
        );

        //--------------------------------------------------------
        // Boundary and walking-bit patterns
        //--------------------------------------------------------
        check_mux(
            32'h00000001,
            32'h00000002,
            32'h40000000,
            32'h80000000,
            2'b00,
            "LSB_FROM_IN_0"
        );

        check_mux(
            32'h00000001,
            32'h00000002,
            32'h40000000,
            32'h80000000,
            2'b01,
            "BIT1_FROM_IN_1"
        );

        check_mux(
            32'h00000001,
            32'h00000002,
            32'h40000000,
            32'h80000000,
            2'b10,
            "BIT30_FROM_IN_2"
        );

        check_mux(
            32'h00000001,
            32'h00000002,
            32'h40000000,
            32'h80000000,
            2'b11,
            "MSB_FROM_IN_3"
        );

        //--------------------------------------------------------
        // Signed boundary patterns
        //--------------------------------------------------------
        check_mux(
            32'h7FFFFFFF,
            32'h80000000,
            32'hFFFFFFFF,
            32'h00000000,
            2'b00,
            "MAX_POS_FROM_IN_0"
        );

        check_mux(
            32'h7FFFFFFF,
            32'h80000000,
            32'hFFFFFFFF,
            32'h00000000,
            2'b01,
            "MIN_NEG_FROM_IN_1"
        );

        check_mux(
            32'h7FFFFFFF,
            32'h80000000,
            32'hFFFFFFFF,
            32'h00000000,
            2'b10,
            "MINUS_ONE_FROM_IN_2"
        );

        check_mux(
            32'h7FFFFFFF,
            32'h80000000,
            32'hFFFFFFFF,
            32'h00000000,
            2'b11,
            "ZERO_FROM_IN_3"
        );

        //--------------------------------------------------------
        // X/Z select default behavior
        //--------------------------------------------------------
        check_unknown_select(
            32'hCAFE1234,
            32'h11111111,
            32'h22222222,
            32'h33333333,
            2'bx0,
            "SELECT_X0_DEFAULT"
        );

        check_unknown_select(
            32'hCAFE5678,
            32'h11111111,
            32'h22222222,
            32'h33333333,
            2'b0x,
            "SELECT_0X_DEFAULT"
        );

        check_unknown_select(
            32'hCAFE9ABC,
            32'h11111111,
            32'h22222222,
            32'h33333333,
            2'bzz,
            "SELECT_ZZ_DEFAULT"
        );

        check_unknown_select(
            32'hCAFEDEF0,
            32'h11111111,
            32'h22222222,
            32'h33333333,
            2'bxz,
            "SELECT_XZ_DEFAULT"
        );

        //--------------------------------------------------------
        // Random tests
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display("Starting %0d random mux_4x1 tests", random_count);
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin
            random_in_0   = $random(seed);
            random_in_1   = $random(seed);
            random_in_2   = $random(seed);
            random_in_3   = $random(seed);
            random_select = $random(seed);

            check_mux(
                random_in_0,
                random_in_1,
                random_in_2,
                random_in_3,
                random_select,
                "RANDOM"
            );
        end

        //--------------------------------------------------------
        // Summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" MUX_4X1 UNIT TEST SUMMARY");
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

            $display("[PASS] MUX_4X1 UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] MUX_4X1 UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
