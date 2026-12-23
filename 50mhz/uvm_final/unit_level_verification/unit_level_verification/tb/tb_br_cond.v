`timescale 1ns/1fs

module tb_br_cond;

    reg  [31:0] rdata1;
    reg  [31:0] rdata2;
    reg  [ 2:0] br_type;

    wire        br_taken;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    reg [31:0] random_rdata1;
    reg [31:0] random_rdata2;
    reg [ 2:0] random_br_type;

    reg expected_taken;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    br_cond dut (
        .rdata1  (rdata1),
        .rdata2  (rdata2),
        .br_type (br_type),
        .br_taken(br_taken)
    );

    //------------------------------------------------------------
    // Independent reference model
    //------------------------------------------------------------
    function reference_branch;
        input [31:0] ref_rdata1;
        input [31:0] ref_rdata2;
        input [ 2:0] ref_br_type;

        begin
            case (ref_br_type)

                // BEQ
                3'b000:
                    reference_branch =
                        (ref_rdata1 == ref_rdata2);

                // BNE
                3'b001:
                    reference_branch =
                        (ref_rdata1 != ref_rdata2);

                // BLT signed
                3'b100:
                    reference_branch =
                        ($signed(ref_rdata1) <
                         $signed(ref_rdata2));

                // BGE signed
                3'b101:
                    reference_branch =
                        ($signed(ref_rdata1) >=
                         $signed(ref_rdata2));

                // BLTU unsigned
                3'b110:
                    reference_branch =
                        (ref_rdata1 < ref_rdata2);

                // BGEU unsigned
                3'b111:
                    reference_branch =
                        (ref_rdata1 >= ref_rdata2);

                default:
                    reference_branch = 1'b0;

            endcase
        end
    endfunction

    //------------------------------------------------------------
    // Apply and check one branch comparison
    //------------------------------------------------------------
    task check_branch;
        input [31:0] test_rdata1;
        input [31:0] test_rdata2;
        input [ 2:0] test_br_type;
        input [8*48-1:0] test_name;

        begin
            rdata1  = test_rdata1;
            rdata2  = test_rdata2;
            br_type = test_br_type;

            #1;

            expected_taken = reference_branch(
                test_rdata1,
                test_rdata2,
                test_br_type
            );

            test_count = test_count + 1;

            if (br_taken === expected_taken) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-30s type=%03b rs1=%08h rs2=%08h expected=%b actual=%b",
                        test_name,
                        test_br_type,
                        test_rdata1,
                        test_rdata2,
                        expected_taken,
                        br_taken
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-30s test=%0d type=%03b",
                    test_name,
                    test_count,
                    test_br_type
                );

                $display(
                    "       rs1=%08h rs2=%08h expected=%b actual=%b",
                    test_rdata1,
                    test_rdata2,
                    expected_taken,
                    br_taken
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main verification sequence
    //------------------------------------------------------------
    initial begin

        rdata1     = 32'h00000000;
        rdata2     = 32'h00000000;
        br_type    = 3'b000;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 38;
        random_count   = 100000;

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
        $display(" RV32I BRANCH CONDITION UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // BEQ — 5 tests
        //--------------------------------------------------------
        check_branch(
            32'h00000000, 32'h00000000, 3'b000,
            "BEQ_ZERO_EQUAL"
        );

        check_branch(
            32'h12345678, 32'h12345678, 3'b000,
            "BEQ_PATTERN_EQUAL"
        );

        check_branch(
            32'h00000001, 32'h00000002, 3'b000,
            "BEQ_POS_NOT_EQUAL"
        );

        check_branch(
            32'hFFFFFFFF, 32'hFFFFFFFF, 3'b000,
            "BEQ_NEG1_EQUAL"
        );

        check_branch(
            32'h80000000, 32'h7FFFFFFF, 3'b000,
            "BEQ_BOUNDARY_NOT_EQUAL"
        );

        //--------------------------------------------------------
        // BNE — 5 tests
        //--------------------------------------------------------
        check_branch(
            32'h00000000, 32'h00000000, 3'b001,
            "BNE_ZERO_EQUAL"
        );

        check_branch(
            32'h00000001, 32'h00000002, 3'b001,
            "BNE_POS_NOT_EQUAL"
        );

        check_branch(
            32'hFFFFFFFF, 32'h00000001, 3'b001,
            "BNE_NEG_POS"
        );

        check_branch(
            32'hAAAAAAAA, 32'h55555555, 3'b001,
            "BNE_ALTERNATING"
        );

        check_branch(
            32'h80000000, 32'h80000000, 3'b001,
            "BNE_MIN_NEG_EQUAL"
        );

        //--------------------------------------------------------
        // BLT signed — 7 tests
        //--------------------------------------------------------
        check_branch(
            32'h00000001, 32'h00000002, 3'b100,
            "BLT_POS_LESS"
        );

        check_branch(
            32'h00000002, 32'h00000001, 3'b100,
            "BLT_POS_GREATER"
        );

        check_branch(
            32'h00000001, 32'h00000001, 3'b100,
            "BLT_EQUAL"
        );

        check_branch(
            32'hFFFFFFFF, 32'h00000001, 3'b100,
            "BLT_NEG1_LESS_POS1"
        );

        check_branch(
            32'h00000001, 32'hFFFFFFFF, 3'b100,
            "BLT_POS1_GREATER_NEG1"
        );

        check_branch(
            32'h80000000, 32'h7FFFFFFF, 3'b100,
            "BLT_MIN_NEG_LESS_MAX_POS"
        );

        check_branch(
            32'h7FFFFFFF, 32'h80000000, 3'b100,
            "BLT_MAX_POS_GREATER_MIN_NEG"
        );

        //--------------------------------------------------------
        // BGE signed — 7 tests
        //--------------------------------------------------------
        check_branch(
            32'h00000002, 32'h00000001, 3'b101,
            "BGE_POS_GREATER"
        );

        check_branch(
            32'h00000001, 32'h00000002, 3'b101,
            "BGE_POS_LESS"
        );

        check_branch(
            32'h00000001, 32'h00000001, 3'b101,
            "BGE_EQUAL"
        );

        check_branch(
            32'hFFFFFFFF, 32'h00000001, 3'b101,
            "BGE_NEG1_LESS_POS1"
        );

        check_branch(
            32'h00000001, 32'hFFFFFFFF, 3'b101,
            "BGE_POS1_GREATER_NEG1"
        );

        check_branch(
            32'h80000000, 32'h7FFFFFFF, 3'b101,
            "BGE_MIN_NEG_LESS_MAX_POS"
        );

        check_branch(
            32'h7FFFFFFF, 32'h80000000, 3'b101,
            "BGE_MAX_POS_GREATER_MIN_NEG"
        );

        //--------------------------------------------------------
        // BLTU unsigned — 6 tests
        //--------------------------------------------------------
        check_branch(
            32'h00000001, 32'h00000002, 3'b110,
            "BLTU_ONE_LESS_TWO"
        );

        check_branch(
            32'h00000002, 32'h00000001, 3'b110,
            "BLTU_TWO_GREATER_ONE"
        );

        check_branch(
            32'h00000001, 32'h00000001, 3'b110,
            "BLTU_EQUAL"
        );

        check_branch(
            32'h00000000, 32'hFFFFFFFF, 3'b110,
            "BLTU_ZERO_LESS_MAX"
        );

        check_branch(
            32'hFFFFFFFF, 32'h00000000, 3'b110,
            "BLTU_MAX_GREATER_ZERO"
        );

        check_branch(
            32'h80000000, 32'h7FFFFFFF, 3'b110,
            "BLTU_HIGH_BIT_GREATER"
        );

        //--------------------------------------------------------
        // BGEU unsigned — 6 tests
        //--------------------------------------------------------
        check_branch(
            32'h00000002, 32'h00000001, 3'b111,
            "BGEU_TWO_GREATER_ONE"
        );

        check_branch(
            32'h00000001, 32'h00000002, 3'b111,
            "BGEU_ONE_LESS_TWO"
        );

        check_branch(
            32'h00000001, 32'h00000001, 3'b111,
            "BGEU_EQUAL"
        );

        check_branch(
            32'hFFFFFFFF, 32'h00000000, 3'b111,
            "BGEU_MAX_GREATER_ZERO"
        );

        check_branch(
            32'h00000000, 32'hFFFFFFFF, 3'b111,
            "BGEU_ZERO_LESS_MAX"
        );

        check_branch(
            32'h80000000, 32'h7FFFFFFF, 3'b111,
            "BGEU_HIGH_BIT_GREATER"
        );

        //--------------------------------------------------------
        // Unsupported branch types — 2 tests
        //--------------------------------------------------------
        check_branch(
            32'h00000000, 32'h00000000, 3'b010,
            "INVALID_BRANCH_010"
        );

        check_branch(
            32'hFFFFFFFF, 32'h00000000, 3'b011,
            "INVALID_BRANCH_011"
        );

        //--------------------------------------------------------
        // Random regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d random branch-condition tests",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            random_rdata1  = $random(seed);
            random_rdata2  = $random(seed);
            random_br_type = $random(seed);

            check_branch(
                random_rdata1,
                random_rdata2,
                random_br_type,
                "RANDOM"
            );
        end

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" BR_COND UNIT TEST SUMMARY");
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
            (test_count ==
             directed_count + random_count)) begin

            $display("[PASS] BR_COND UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] BR_COND UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
