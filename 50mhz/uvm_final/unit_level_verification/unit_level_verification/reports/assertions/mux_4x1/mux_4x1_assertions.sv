`timescale 1ns/1fs

module mux_4x1_assertions (
    input logic [31:0] in_0,
    input logic [31:0] in_1,
    input logic [31:0] in_2,
    input logic [31:0] in_3,
    input logic [1:0]  select_line,
    input logic [31:0] out
);

    logic [31:0] expected_out;

    always_comb begin
        /*
         * Match current RTL behavior:
         *   00      -> in_0
         *   01      -> in_1
         *   10      -> in_2
         *   11      -> in_3
         *   any X/Z -> default in_0
         */
        case (select_line)
            2'b00:   expected_out = in_0;
            2'b01:   expected_out = in_1;
            2'b10:   expected_out = in_2;
            2'b11:   expected_out = in_3;
            default: expected_out = in_0;
        endcase

        /*
         * Data inputs must be known. X/Z is deliberately permitted
         * on select_line because the RTL defines a default branch.
         */
        if (!$isunknown({in_0, in_1, in_2, in_3})) begin

            a_mux_output_correct:
                assert #0 (out === expected_out)
                else $error(
                    "[ASSERT][MUX_4X1] Output mismatch: sel=%b expected=%08h actual=%08h",
                    select_line,
                    expected_out,
                    out
                );

            if (select_line === 2'b00) begin
                a_select_in_0:
                    assert #0 (out === in_0)
                    else $error(
                        "[ASSERT][MUX_4X1] select=00 did not choose in_0"
                    );
            end

            if (select_line === 2'b01) begin
                a_select_in_1:
                    assert #0 (out === in_1)
                    else $error(
                        "[ASSERT][MUX_4X1] select=01 did not choose in_1"
                    );
            end

            if (select_line === 2'b10) begin
                a_select_in_2:
                    assert #0 (out === in_2)
                    else $error(
                        "[ASSERT][MUX_4X1] select=10 did not choose in_2"
                    );
            end

            if (select_line === 2'b11) begin
                a_select_in_3:
                    assert #0 (out === in_3)
                    else $error(
                        "[ASSERT][MUX_4X1] select=11 did not choose in_3"
                    );
            end

            /*
             * Any selector containing X or Z must take the RTL
             * default branch and select in_0.
             */
            if ($isunknown(select_line)) begin
                a_unknown_select_defaults_in_0:
                    assert #0 (out === in_0)
                    else $error(
                        "[ASSERT][MUX_4X1] X/Z selector did not default to in_0: sel=%b",
                        select_line
                    );
            end

            /*
             * When all four inputs are equal, the output must equal
             * that value regardless of the selector.
             */
            if ((in_0 === in_1) &&
                (in_0 === in_2) &&
                (in_0 === in_3)) begin

                a_all_inputs_equal:
                    assert #0 (out === in_0)
                    else $error(
                        "[ASSERT][MUX_4X1] Equal-input behavior failed"
                    );
            end
        end
    end

endmodule
