`timescale 1ns/1fs

module tb_alu;

    reg  [3:0]  aluop;
    reg  [31:0] opr_a;
    reg  [31:0] opr_b;

    wire [31:0] opr_res;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    reg [3:0]  random_aluop;
    reg [31:0] random_a;
    reg [31:0] random_b;
    reg [31:0] expected_result;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    alu dut (
        .aluop   (aluop),
        .opr_a   (opr_a),
        .opr_b   (opr_b),
        .opr_res (opr_res)
    );

    //------------------------------------------------------------
    // Independent ALU reference model
    //------------------------------------------------------------
    function [31:0] reference_alu;
        input [3:0]  ref_aluop;
        input [31:0] ref_a;
        input [31:0] ref_b;

        begin
            case (ref_aluop)
                4'b0000: reference_alu = ref_a + ref_b;
                4'b0001: reference_alu = ref_a - ref_b;
                4'b0010: reference_alu = ref_a << ref_b[4:0];

                4'b0011:
                    reference_alu =
                        ($signed(ref_a) < $signed(ref_b))
                        ? 32'd1 : 32'd0;

                4'b0100:
                    reference_alu =
                        (ref_a < ref_b)
                        ? 32'd1 : 32'd0;

                4'b0101: reference_alu = ref_a ^ ref_b;
                4'b0110: reference_alu = ref_a >> ref_b[4:0];

                4'b0111:
                    reference_alu =
                        $signed(ref_a) >>> ref_b[4:0];

                4'b1000: reference_alu = ref_a | ref_b;
                4'b1001: reference_alu = ref_a & ref_b;
                4'b1010: reference_alu = ref_b;

                default:
                    reference_alu = 32'h00000000;
            endcase
        end
    endfunction

    //------------------------------------------------------------
    // Apply and check one ALU operation
    //------------------------------------------------------------
    task check_alu;
        input [3:0]  test_aluop;
        input [31:0] test_a;
        input [31:0] test_b;
        input [8*48-1:0] test_name;

        begin
            aluop = test_aluop;
            opr_a = test_a;
            opr_b = test_b;

            #1;

            expected_result =
                reference_alu(test_aluop, test_a, test_b);

            test_count = test_count + 1;

            if (opr_res === expected_result) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-28s op=%04b a=%08h b=%08h expected=%08h actual=%08h",
                        test_name,
                        test_aluop,
                        test_a,
                        test_b,
                        expected_result,
                        opr_res
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s test=%0d op=%04b",
                    test_name,
                    test_count,
                    test_aluop
                );

                $display(
                    "       a=%08h b=%08h expected=%08h actual=%08h",
                    test_a,
                    test_b,
                    expected_result,
                    opr_res
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        aluop      = 4'b0000;
        opr_a      = 32'h00000000;
        opr_b      = 32'h00000000;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 84;
        random_count   = 100000;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display(" RV32I ALU UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // ADD — 8 tests
        //--------------------------------------------------------
        check_alu(4'b0000, 32'h00000000, 32'h00000000,
                  "ADD_ZERO_ZERO");

        check_alu(4'b0000, 32'h00000001, 32'h00000001,
                  "ADD_ONE_ONE");

        check_alu(4'b0000, 32'hFFFFFFFF, 32'h00000001,
                  "ADD_WRAPAROUND");

        check_alu(4'b0000, 32'h7FFFFFFF, 32'h00000001,
                  "ADD_SIGNED_OVERFLOW");

        check_alu(4'b0000, 32'h80000000, 32'h80000000,
                  "ADD_MIN_NEG_MIN_NEG");

        check_alu(4'b0000, 32'hAAAAAAAA, 32'h55555555,
                  "ADD_COMPLEMENTS");

        check_alu(4'b0000, 32'h12345678, 32'h87654321,
                  "ADD_PATTERN");

        check_alu(4'b0000, 32'hFFFFFFFF, 32'hFFFFFFFF,
                  "ADD_MAX_MAX");

        //--------------------------------------------------------
        // SUB — 8 tests
        //--------------------------------------------------------
        check_alu(4'b0001, 32'h00000000, 32'h00000000,
                  "SUB_ZERO_ZERO");

        check_alu(4'b0001, 32'h00000001, 32'h00000001,
                  "SUB_EQUAL");

        check_alu(4'b0001, 32'h00000002, 32'h00000001,
                  "SUB_TWO_ONE");

        check_alu(4'b0001, 32'h00000000, 32'h00000001,
                  "SUB_WRAPAROUND");

        check_alu(4'b0001, 32'h80000000, 32'h00000001,
                  "SUB_MIN_NEG_ONE");

        check_alu(4'b0001, 32'h7FFFFFFF, 32'hFFFFFFFF,
                  "SUB_MAX_POS_NEG1");

        check_alu(4'b0001, 32'hAAAAAAAA, 32'h55555555,
                  "SUB_ALTERNATING");

        check_alu(4'b0001, 32'hDEADBEEF, 32'hCAFEBABE,
                  "SUB_PATTERN");

        //--------------------------------------------------------
        // SLL — 6 tests
        //--------------------------------------------------------
        check_alu(4'b0010, 32'h00000001, 32'd0,
                  "SLL_SHAMT_0");

        check_alu(4'b0010, 32'h00000001, 32'd1,
                  "SLL_SHAMT_1");

        check_alu(4'b0010, 32'h00000001, 32'd31,
                  "SLL_SHAMT_31");

        check_alu(4'b0010, 32'h00000001, 32'd32,
                  "SLL_SHAMT_32_MASKED");

        check_alu(4'b0010, 32'h00000001, 32'd33,
                  "SLL_SHAMT_33_MASKED");

        check_alu(4'b0010, 32'hFFFFFFFF, 32'd4,
                  "SLL_ONES_BY_4");

        //--------------------------------------------------------
        // SLT signed — 6 tests
        //--------------------------------------------------------
        check_alu(4'b0011, 32'h00000001, 32'h00000002,
                  "SLT_POS_LESS");

        check_alu(4'b0011, 32'h00000002, 32'h00000001,
                  "SLT_POS_GREATER");

        check_alu(4'b0011, 32'h00000001, 32'h00000001,
                  "SLT_EQUAL");

        check_alu(4'b0011, 32'hFFFFFFFF, 32'h00000001,
                  "SLT_NEG1_LESS_POS1");

        check_alu(4'b0011, 32'h80000000, 32'h7FFFFFFF,
                  "SLT_MIN_NEG_LESS_MAX_POS");

        check_alu(4'b0011, 32'h7FFFFFFF, 32'h80000000,
                  "SLT_MAX_POS_GREATER_MIN_NEG");

        //--------------------------------------------------------
        // SLTU unsigned — 6 tests
        //--------------------------------------------------------
        check_alu(4'b0100, 32'h00000001, 32'h00000002,
                  "SLTU_ONE_LESS_TWO");

        check_alu(4'b0100, 32'h00000002, 32'h00000001,
                  "SLTU_TWO_GREATER_ONE");

        check_alu(4'b0100, 32'h00000001, 32'h00000001,
                  "SLTU_EQUAL");

        check_alu(4'b0100, 32'hFFFFFFFF, 32'h00000001,
                  "SLTU_MAX_GREATER_ONE");

        check_alu(4'b0100, 32'h80000000, 32'h7FFFFFFF,
                  "SLTU_HIGH_BIT_GREATER");

        check_alu(4'b0100, 32'h00000000, 32'hFFFFFFFF,
                  "SLTU_ZERO_LESS_MAX");

        //--------------------------------------------------------
        // XOR — 3 tests
        //--------------------------------------------------------
        check_alu(4'b0101, 32'h00000000, 32'hFFFFFFFF,
                  "XOR_ZERO_ONES");

        check_alu(4'b0101, 32'hAAAAAAAA, 32'h55555555,
                  "XOR_COMPLEMENTS");

        check_alu(4'b0101, 32'h12345678, 32'h12345678,
                  "XOR_EQUAL");

        check_alu(4'b0101, 32'hFFFFFFFF, 32'h00000000,
                  "XOR_ONES_ZERO");

        check_alu(4'b0101, 32'h00000000, 32'h00000000,
                  "XOR_ZERO_ZERO");

        //--------------------------------------------------------
        // SRL — 5 tests
        //--------------------------------------------------------
        check_alu(4'b0110, 32'h80000000, 32'd0,
                  "SRL_SHAMT_0");

        check_alu(4'b0110, 32'h80000000, 32'd1,
                  "SRL_HIGH_BIT_BY_1");

        check_alu(4'b0110, 32'h80000000, 32'd31,
                  "SRL_HIGH_BIT_BY_31");

        check_alu(4'b0110, 32'h80000000, 32'd32,
                  "SRL_SHAMT_32_MASKED");

        check_alu(4'b0110, 32'hFFFFFFFF, 32'd4,
                  "SRL_ONES_BY_4");

        //--------------------------------------------------------
        // SRA — 6 tests
        //--------------------------------------------------------
        check_alu(4'b0111, 32'h80000000, 32'd0,
                  "SRA_SHAMT_0");

        check_alu(4'b0111, 32'h80000000, 32'd1,
                  "SRA_MIN_NEG_BY_1");

        check_alu(4'b0111, 32'h80000000, 32'd31,
                  "SRA_MIN_NEG_BY_31");

        check_alu(4'b0111, 32'h7FFFFFFF, 32'd1,
                  "SRA_MAX_POS_BY_1");

        check_alu(4'b0111, 32'hFFFFFFFF, 32'd4,
                  "SRA_NEG1_BY_4");

        check_alu(4'b0111, 32'h80000000, 32'd33,
                  "SRA_SHAMT_33_MASKED");

        //--------------------------------------------------------
        // OR — 3 tests
        //--------------------------------------------------------
        check_alu(4'b1000, 32'h00000000, 32'hFFFFFFFF,
                  "OR_ZERO_ONES");

        check_alu(4'b1000, 32'hAAAAAAAA, 32'h55555555,
                  "OR_COMPLEMENTS");

        check_alu(4'b1000, 32'h12340000, 32'h00005678,
                  "OR_PATTERN");

        check_alu(4'b1000, 32'h00000000, 32'h00000000,
                  "OR_ZERO_ZERO");

        //--------------------------------------------------------
        // AND — 3 tests
        //--------------------------------------------------------
        check_alu(4'b1001, 32'hFFFFFFFF, 32'h00000000,
                  "AND_ONES_ZERO");

        check_alu(4'b1001, 32'h00000000, 32'hFFFFFFFF,
                  "AND_ZERO_ONES");

        check_alu(4'b1001, 32'hAAAAAAAA, 32'h55555555,
                  "AND_COMPLEMENTS");

        check_alu(4'b1001, 32'hFFFF0000, 32'h12345678,
                  "AND_PATTERN");

        //--------------------------------------------------------
        // Pass operand B / LUI path — 3 tests
        //--------------------------------------------------------
        check_alu(4'b1010, 32'hFFFFFFFF, 32'h12345000,
                  "PASS_B_LUI_PATTERN");

        check_alu(4'b1010, 32'hAAAAAAAA, 32'h00000000,
                  "PASS_B_ZERO");

        check_alu(4'b1010, 32'h00000000, 32'hFFFFFFFF,
                  "PASS_B_ONES");

        //--------------------------------------------------------
        // Unsupported ALU operations — 5 tests
        //--------------------------------------------------------
        check_alu(4'b1011, 32'hFFFFFFFF, 32'hFFFFFFFF,
                  "INVALID_1011");

        check_alu(4'b1100, 32'h12345678, 32'h87654321,
                  "INVALID_1100");

        check_alu(4'b1101, 32'hAAAAAAAA, 32'h55555555,
                  "INVALID_1101");

        check_alu(4'b1110, 32'hDEADBEEF, 32'hCAFEBABE,
                  "INVALID_1110");

        check_alu(4'b1111, 32'hFFFFFFFF, 32'h00000001,
                  "INVALID_1111");

        //--------------------------------------------------------
        // Functional cross-coverage closure — 18 tests
        //--------------------------------------------------------
        check_alu(4'b0000, 32'h00000000, 32'h00000001,
                  "CROSS_ADD_ONE");

        check_alu(4'b0000, 32'h00000000, 32'h7FFFFFFF,
                  "CROSS_ADD_MAX_POS");

        check_alu(4'b0010, 32'h7FFFFFFF, 32'h00000000,
                  "CROSS_SLL_MAX_POS");

        check_alu(4'b0010, 32'hFFFFFFFF, 32'h00000000,
                  "CROSS_SLL_ALL_ONES");

        check_alu(4'b0101, 32'h00000000, 32'h00000001,
                  "CROSS_XOR_ONE");

        check_alu(4'b0101, 32'h00000000, 32'h7FFFFFFF,
                  "CROSS_XOR_MAX_POS");

        check_alu(4'b0101, 32'h00000000, 32'h80000000,
                  "CROSS_XOR_MIN_NEG");

        check_alu(4'b0110, 32'h7FFFFFFF, 32'h00000000,
                  "CROSS_SRL_MAX_POS");

        check_alu(4'b0110, 32'hFFFFFFFF, 32'h00000000,
                  "CROSS_SRL_ALL_ONES");

        check_alu(4'b0111, 32'h7FFFFFFF, 32'h00000000,
                  "CROSS_SRA_MAX_POS");

        check_alu(4'b1000, 32'h00000000, 32'h00000001,
                  "CROSS_OR_ONE");

        check_alu(4'b1000, 32'h00000000, 32'h80000000,
                  "CROSS_OR_MIN_NEG");

        check_alu(4'b1001, 32'h00000001, 32'h00000001,
                  "CROSS_AND_ONE");

        check_alu(4'b1001, 32'h7FFFFFFF, 32'hFFFFFFFF,
                  "CROSS_AND_MAX_POS");

        check_alu(4'b1001, 32'hFFFFFFFF, 32'hFFFFFFFF,
                  "CROSS_AND_ALL_ONES");

        check_alu(4'b1010, 32'h00000000, 32'h00000001,
                  "CROSS_PASS_B_ONE");

        check_alu(4'b1010, 32'h00000000, 32'h7FFFFFFF,
                  "CROSS_PASS_B_MAX_POS");

        check_alu(4'b1010, 32'h00000000, 32'h80000000,
                  "CROSS_PASS_B_MIN_NEG");

        //--------------------------------------------------------
        // Random regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display("Starting %0d random ALU tests", random_count);
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin
            random_aluop = $random(seed);
            random_a     = $random(seed);
            random_b     = $random(seed);

            check_alu(
                random_aluop,
                random_a,
                random_b,
                "RANDOM"
            );
        end

        //--------------------------------------------------------
        // Summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" RV32I ALU UNIT TEST SUMMARY");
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

            $display("[PASS] ALU UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] ALU UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
