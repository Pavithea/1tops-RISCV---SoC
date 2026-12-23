`timescale 1ns/1fs

module adder_unit_assertions (
    input logic [31:0] a,
    input logic [31:0] b,
    input logic        sub,
    input logic [31:0] result
);

    logic [31:0] expected_result;
    logic        inputs_known;

    always_comb begin
        expected_result = sub ? (a - b) : (a + b);

        inputs_known = !$isunknown({
            a,
            b,
            sub,
            result
        });

        if (inputs_known) begin

            //----------------------------------------------------
            // Complete functional check
            //----------------------------------------------------
            a_add_sub_result:
                assert #0 (result == expected_result)
                else $error(
                    "[ASSERT][ADDER_UNIT] Result mismatch: sub=%b a=%08h b=%08h expected=%08h actual=%08h",
                    sub,
                    a,
                    b,
                    expected_result,
                    result
                );

            //----------------------------------------------------
            // Addition-specific identities
            //----------------------------------------------------
            if (!sub && (b == 32'h00000000)) begin
                a_add_zero_identity:
                    assert #0 (result == a)
                    else $error(
                        "[ASSERT][ADDER_UNIT] a + 0 identity failed"
                    );
            end

            if (!sub && (a == 32'h00000000)) begin
                a_zero_add_identity:
                    assert #0 (result == b)
                    else $error(
                        "[ASSERT][ADDER_UNIT] 0 + b identity failed"
                    );
            end

            //----------------------------------------------------
            // Subtraction-specific identities
            //----------------------------------------------------
            if (sub && (b == 32'h00000000)) begin
                a_sub_zero_identity:
                    assert #0 (result == a)
                    else $error(
                        "[ASSERT][ADDER_UNIT] a - 0 identity failed"
                    );
            end

            if (sub && (a == b)) begin
                a_sub_self_zero:
                    assert #0 (result == 32'h00000000)
                    else $error(
                        "[ASSERT][ADDER_UNIT] a - a did not produce zero"
                    );
            end

            //----------------------------------------------------
            // Two's-complement consistency
            //----------------------------------------------------
            if (sub) begin
                a_sub_twos_complement:
                    assert #0 (
                        result == (a + (~b) + 32'd1)
                    )
                    else $error(
                        "[ASSERT][ADDER_UNIT] Two's-complement subtraction mismatch"
                    );
            end

        end
    end

endmodule
