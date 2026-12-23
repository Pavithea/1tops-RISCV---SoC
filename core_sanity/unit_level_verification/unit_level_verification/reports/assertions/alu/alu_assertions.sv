`timescale 1ns/1fs

module alu_assertions (
    input logic [3:0]  aluop,
    input logic [31:0] opr_a,
    input logic [31:0] opr_b,
    input logic [31:0] opr_res
);

    logic [31:0]        expected_result;
    logic signed [31:0] signed_opr_a;
    logic [31:0]        expected_sra;
    logic               inputs_known;

    always_comb begin
        signed_opr_a = $signed(opr_a);
        expected_sra = signed_opr_a >>> opr_b[4:0];

        inputs_known = !$isunknown({
            aluop,
            opr_a,
            opr_b,
            opr_res
        });

        case (aluop)
            4'b0000: expected_result = opr_a + opr_b;
            4'b0001: expected_result = opr_a - opr_b;
            4'b0010: expected_result = opr_a << opr_b[4:0];

            4'b0011:
                expected_result =
                    ($signed(opr_a) < $signed(opr_b))
                    ? 32'd1 : 32'd0;

            4'b0100:
                expected_result =
                    ($unsigned(opr_a) < $unsigned(opr_b))
                    ? 32'd1 : 32'd0;

            4'b0101: expected_result = opr_a ^ opr_b;
            4'b0110: expected_result = opr_a >> opr_b[4:0];

            4'b0111:
                expected_result = expected_sra;

            4'b1000: expected_result = opr_a | opr_b;
            4'b1001: expected_result = opr_a & opr_b;
            4'b1010: expected_result = opr_b;

            default: expected_result = 32'h00000000;
        endcase

        if (inputs_known) begin

            //----------------------------------------------------
            // Complete independent ALU reference check
            //----------------------------------------------------
            a_alu_result_correct:
                assert #0 (opr_res == expected_result)
                else $error(
                    "[ASSERT][ALU] Result mismatch: op=%b a=%08h b=%08h expected=%08h actual=%08h",
                    aluop,
                    opr_a,
                    opr_b,
                    expected_result,
                    opr_res
                );

            //----------------------------------------------------
            // Invalid ALU controls must produce safe zero
            //----------------------------------------------------
            if ((aluop >= 4'b1011) &&
                (aluop <= 4'b1111)) begin

                a_invalid_op_zero:
                    assert #0 (opr_res == 32'h00000000)
                    else $error(
                        "[ASSERT][ALU] Invalid operation produced nonzero result: op=%b result=%08h",
                        aluop,
                        opr_res
                    );
            end

            //----------------------------------------------------
            // Comparison results must be canonical 0 or 1
            //----------------------------------------------------
            if ((aluop == 4'b0011) ||
                (aluop == 4'b0100)) begin

                a_compare_boolean_result:
                    assert #0 (
                        (opr_res == 32'd0) ||
                        (opr_res == 32'd1)
                    )
                    else $error(
                        "[ASSERT][ALU] Comparison result is not 0/1: op=%b result=%08h",
                        aluop,
                        opr_res
                    );
            end

            //----------------------------------------------------
            // Pass-B operation must ignore opr_a
            //----------------------------------------------------
            if (aluop == 4'b1010) begin
                a_pass_b:
                    assert #0 (opr_res == opr_b)
                    else $error(
                        "[ASSERT][ALU] PASS-B mismatch: b=%08h result=%08h",
                        opr_b,
                        opr_res
                    );
            end

            //----------------------------------------------------
            // Shift amount must use only bits [4:0]
            //----------------------------------------------------
            if (aluop == 4'b0010) begin
                a_sll_shamt_mask:
                    assert #0 (
                        opr_res == (opr_a << opr_b[4:0])
                    )
                    else $error(
                        "[ASSERT][ALU] SLL shift-mask mismatch"
                    );
            end

            if (aluop == 4'b0110) begin
                a_srl_shamt_mask:
                    assert #0 (
                        opr_res == (opr_a >> opr_b[4:0])
                    )
                    else $error(
                        "[ASSERT][ALU] SRL shift-mask mismatch"
                    );
            end

            if (aluop == 4'b0111) begin
                a_sra_shamt_mask:
                    assert #0 (
                        opr_res == expected_sra
                    )
                    else $error(
                        "[ASSERT][ALU] SRA shift-mask mismatch"
                    );
            end

            //----------------------------------------------------
            // Useful arithmetic identities
            //----------------------------------------------------
            if ((aluop == 4'b0000) &&
                (opr_b == 32'h00000000)) begin

                a_add_zero_identity:
                    assert #0 (opr_res == opr_a)
                    else $error(
                        "[ASSERT][ALU] ADD-zero identity failed"
                    );
            end

            if ((aluop == 4'b0001) &&
                (opr_a == opr_b)) begin

                a_sub_self_zero:
                    assert #0 (opr_res == 32'h00000000)
                    else $error(
                        "[ASSERT][ALU] SUB-self did not produce zero"
                    );
            end
        end
    end

endmodule
