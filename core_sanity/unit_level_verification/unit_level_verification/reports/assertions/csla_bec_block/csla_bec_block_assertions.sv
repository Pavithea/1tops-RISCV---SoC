`timescale 1ns/1fs

module csla_bec_block_assertions (
    input logic [3:0] a,
    input logic [3:0] b,
    input logic       cin,
    input logic [3:0] sum,
    input logic       cout
);

    logic [4:0] expected_full;
    logic       signals_known;

    always_comb begin
        expected_full = {1'b0, a} + {1'b0, b} + cin;

        signals_known = !$isunknown({
            a,
            b,
            cin,
            sum,
            cout
        });

        if (signals_known) begin

            //----------------------------------------------------
            // Complete 5-bit result
            //----------------------------------------------------
            a_full_result_correct:
                assert #0 ({cout, sum} == expected_full)
                else $error(
                    "[ASSERT][CSLA_BEC_BLOCK] Result mismatch: a=%h b=%h cin=%b expected=%02h actual=%02h",
                    a,
                    b,
                    cin,
                    expected_full,
                    {cout, sum}
                );

            //----------------------------------------------------
            // Sum nibble
            //----------------------------------------------------
            a_sum_correct:
                assert #0 (sum == expected_full[3:0])
                else $error(
                    "[ASSERT][CSLA_BEC_BLOCK] Sum mismatch: expected=%h actual=%h",
                    expected_full[3:0],
                    sum
                );

            //----------------------------------------------------
            // Carry output
            //----------------------------------------------------
            a_cout_correct:
                assert #0 (cout == expected_full[4])
                else $error(
                    "[ASSERT][CSLA_BEC_BLOCK] Carry mismatch: expected=%b actual=%b",
                    expected_full[4],
                    cout
                );

            //----------------------------------------------------
            // Input identities
            //----------------------------------------------------
            if ((b == 4'h0) && !cin) begin
                a_add_zero_identity:
                    assert #0 ({cout, sum} == {1'b0, a})
                    else $error(
                        "[ASSERT][CSLA_BEC_BLOCK] a + 0 identity failed"
                    );
            end

            if ((a == 4'h0) && !cin) begin
                a_zero_add_identity:
                    assert #0 ({cout, sum} == {1'b0, b})
                    else $error(
                        "[ASSERT][CSLA_BEC_BLOCK] 0 + b identity failed"
                    );
            end

            //----------------------------------------------------
            // Carry-in-only case
            //----------------------------------------------------
            if ((a == 4'h0) &&
                (b == 4'h0) &&
                cin) begin

                a_cin_only:
                    assert #0 ({cout, sum} == 5'h01)
                    else $error(
                        "[ASSERT][CSLA_BEC_BLOCK] Carry-in-only case failed"
                    );
            end

            //----------------------------------------------------
            // Maximum result boundary
            //----------------------------------------------------
            if ((a == 4'hF) &&
                (b == 4'hF) &&
                cin) begin

                a_maximum_result:
                    assert #0 ({cout, sum} == 5'h1F)
                    else $error(
                        "[ASSERT][CSLA_BEC_BLOCK] Maximum result failed"
                    );
            end
        end
    end

endmodule
