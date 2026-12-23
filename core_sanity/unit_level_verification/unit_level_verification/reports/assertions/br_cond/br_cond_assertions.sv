`timescale 1ns/1fs

module br_cond_assertions (
    input logic [31:0] rdata1,
    input logic [31:0] rdata2,
    input logic [2:0]  br_type,
    input logic        br_taken
);

    logic expected_taken;
    logic signals_known;

    always_comb begin
        case (br_type)
            3'b000:
                expected_taken = (rdata1 == rdata2); // BEQ

            3'b001:
                expected_taken = (rdata1 != rdata2); // BNE

            3'b100:
                expected_taken =
                    ($signed(rdata1) < $signed(rdata2)); // BLT

            3'b101:
                expected_taken =
                    ($signed(rdata1) >= $signed(rdata2)); // BGE

            3'b110:
                expected_taken = (rdata1 < rdata2); // BLTU

            3'b111:
                expected_taken = (rdata1 >= rdata2); // BGEU

            default:
                expected_taken = 1'b0;
        endcase

        signals_known = !$isunknown({
            rdata1,
            rdata2,
            br_type,
            br_taken
        });

        if (signals_known) begin

            //----------------------------------------------------
            // Complete reference-model comparison
            //----------------------------------------------------
            a_branch_result_correct:
                assert #0 (br_taken == expected_taken)
                else $error(
                    "[ASSERT][BR_COND] Branch mismatch: type=%b rs1=%08h rs2=%08h expected=%b actual=%b",
                    br_type,
                    rdata1,
                    rdata2,
                    expected_taken,
                    br_taken
                );

            //----------------------------------------------------
            // Equality relationships
            //----------------------------------------------------
            if (br_type == 3'b000) begin
                a_beq_correct:
                    assert #0 (
                        br_taken == (rdata1 == rdata2)
                    )
                    else $error(
                        "[ASSERT][BR_COND] BEQ comparison failed"
                    );
            end

            if (br_type == 3'b001) begin
                a_bne_correct:
                    assert #0 (
                        br_taken == (rdata1 != rdata2)
                    )
                    else $error(
                        "[ASSERT][BR_COND] BNE comparison failed"
                    );
            end

            //----------------------------------------------------
            // Signed comparisons
            //----------------------------------------------------
            if (br_type == 3'b100) begin
                a_blt_signed:
                    assert #0 (
                        br_taken ==
                        ($signed(rdata1) < $signed(rdata2))
                    )
                    else $error(
                        "[ASSERT][BR_COND] BLT signed comparison failed"
                    );
            end

            if (br_type == 3'b101) begin
                a_bge_signed:
                    assert #0 (
                        br_taken ==
                        ($signed(rdata1) >= $signed(rdata2))
                    )
                    else $error(
                        "[ASSERT][BR_COND] BGE signed comparison failed"
                    );
            end

            //----------------------------------------------------
            // Unsigned comparisons
            //----------------------------------------------------
            if (br_type == 3'b110) begin
                a_bltu_unsigned:
                    assert #0 (
                        br_taken == (rdata1 < rdata2)
                    )
                    else $error(
                        "[ASSERT][BR_COND] BLTU unsigned comparison failed"
                    );
            end

            if (br_type == 3'b111) begin
                a_bgeu_unsigned:
                    assert #0 (
                        br_taken == (rdata1 >= rdata2)
                    )
                    else $error(
                        "[ASSERT][BR_COND] BGEU unsigned comparison failed"
                    );
            end

            //----------------------------------------------------
            // Reserved branch types
            //----------------------------------------------------
            if ((br_type == 3'b010) ||
                (br_type == 3'b011)) begin

                a_reserved_branch_not_taken:
                    assert #0 (!br_taken)
                    else $error(
                        "[ASSERT][BR_COND] Reserved branch type taken: type=%b",
                        br_type
                    );
            end

            //----------------------------------------------------
            // Useful complementary relations
            //----------------------------------------------------
            if (rdata1 == rdata2) begin
                if (br_type == 3'b000)
                    assert #0 (br_taken)
                    else $error(
                        "[ASSERT][BR_COND] Equal operands did not satisfy BEQ"
                    );

                if (br_type == 3'b001)
                    assert #0 (!br_taken)
                    else $error(
                        "[ASSERT][BR_COND] Equal operands incorrectly satisfied BNE"
                    );

                if ((br_type == 3'b101) ||
                    (br_type == 3'b111))
                    assert #0 (br_taken)
                    else $error(
                        "[ASSERT][BR_COND] Equal operands did not satisfy GE branch"
                    );
            end
        end
    end

endmodule
