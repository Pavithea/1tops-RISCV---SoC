`timescale 1ns/1fs

module rv32i_csla_bec_32_assertions (
    input logic [31:0] a,
    input logic [31:0] b,
    input logic        cin,
    input logic [31:0] sum,
    input logic        cout
);

    logic [32:0] expected_full;
    logic        inputs_known;

    always_comb begin
        expected_full = {1'b0, a} + {1'b0, b} + cin;

        inputs_known = !$isunknown({
            a,
            b,
            cin,
            sum,
            cout
        });

        if (inputs_known) begin

            //----------------------------------------------------
            // Complete 33-bit adder correctness
            //----------------------------------------------------
            a_full_add_correct:
                assert #0 ({cout, sum} == expected_full)
                else $error(
                    "[ASSERT][CSLA32] Add mismatch: a=%08h b=%08h cin=%b expected=%09h actual=%09h",
                    a,
                    b,
                    cin,
                    expected_full,
                    {cout, sum}
                );

            //----------------------------------------------------
            // Low 32-bit result
            //----------------------------------------------------
            a_sum_correct:
                assert #0 (sum == expected_full[31:0])
                else $error(
                    "[ASSERT][CSLA32] Sum mismatch: expected=%08h actual=%08h",
                    expected_full[31:0],
                    sum
                );

            //----------------------------------------------------
            // Carry-out correctness
            //----------------------------------------------------
            a_cout_correct:
                assert #0 (cout == expected_full[32])
                else $error(
                    "[ASSERT][CSLA32] Carry mismatch: expected=%b actual=%b",
                    expected_full[32],
                    cout
                );

            //----------------------------------------------------
            // Addition identities
            //----------------------------------------------------
            if ((b == 32'h00000000) && !cin) begin
                a_add_zero_identity:
                    assert #0 ({cout, sum} == {1'b0, a})
                    else $error(
                        "[ASSERT][CSLA32] a + 0 identity failed"
                    );
            end

            if ((a == 32'h00000000) && !cin) begin
                a_zero_add_identity:
                    assert #0 ({cout, sum} == {1'b0, b})
                    else $error(
                        "[ASSERT][CSLA32] 0 + b identity failed"
                    );
            end

            //----------------------------------------------------
            // Carry-in behavior
            //----------------------------------------------------
            if ((a == 32'h00000000) &&
                (b == 32'h00000000) &&
                cin) begin

                a_cin_only:
                    assert #0 ({cout, sum} == 33'h000000001)
                    else $error(
                        "[ASSERT][CSLA32] Carry-in-only case failed"
                    );
            end

            //----------------------------------------------------
            // Maximum carry boundary
            //----------------------------------------------------
            if ((a == 32'hFFFFFFFF) &&
                (b == 32'h00000000) &&
                cin) begin

                a_full_width_carry:
                    assert #0 ({cout, sum} == 33'h100000000)
                    else $error(
                        "[ASSERT][CSLA32] Full-width carry failed"
                    );
            end
        end
    end

endmodule
