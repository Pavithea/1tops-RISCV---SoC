`timescale 1ns/1fs

module mux_2x1_assertions (
    input logic [31:0] in_0,
    input logic [31:0] in_1,
    input logic        select_line,
    input logic [31:0] out
);

    logic [31:0] expected_out;

    always_comb begin
        /*
         * Match the current RTL behavior:
         *   0       -> in_0
         *   1       -> in_1
         *   X or Z  -> default in_0
         */
        case (select_line)
            1'b1:    expected_out = in_1;
            default: expected_out = in_0;
        endcase

        /*
         * Data inputs must be known. select_line is deliberately
         * allowed to contain X/Z because the RTL defines a default.
         */
        if (!$isunknown({in_0, in_1})) begin

            //----------------------------------------------------
            // Complete functional relationship
            //----------------------------------------------------
            a_mux_output_correct:
                assert #0 (out === expected_out)
                else $error(
                    "[ASSERT][MUX_2X1] Output mismatch: sel=%b in_0=%08h in_1=%08h expected=%08h actual=%08h",
                    select_line,
                    in_0,
                    in_1,
                    expected_out,
                    out
                );

            //----------------------------------------------------
            // Select input 0
            //----------------------------------------------------
            if (select_line === 1'b0) begin
                a_select_in_0:
                    assert #0 (out === in_0)
                    else $error(
                        "[ASSERT][MUX_2X1] select=0 did not choose in_0"
                    );
            end

            //----------------------------------------------------
            // Select input 1
            //----------------------------------------------------
            if (select_line === 1'b1) begin
                a_select_in_1:
                    assert #0 (out === in_1)
                    else $error(
                        "[ASSERT][MUX_2X1] select=1 did not choose in_1"
                    );
            end

            //----------------------------------------------------
            // X select follows RTL default
            //----------------------------------------------------
            if (select_line === 1'bx) begin
                a_select_x_defaults_in_0:
                    assert #0 (out === in_0)
                    else $error(
                        "[ASSERT][MUX_2X1] select=X did not default to in_0"
                    );
            end

            //----------------------------------------------------
            // Z select follows RTL default
            //----------------------------------------------------
            if (select_line === 1'bz) begin
                a_select_z_defaults_in_0:
                    assert #0 (out === in_0)
                    else $error(
                        "[ASSERT][MUX_2X1] select=Z did not default to in_0"
                    );
            end

            //----------------------------------------------------
            // Equal inputs must always produce that same value
            //----------------------------------------------------
            if (in_0 === in_1) begin
                a_equal_inputs:
                    assert #0 (out === in_0)
                    else $error(
                        "[ASSERT][MUX_2X1] Equal-input behavior failed"
                    );
            end
        end
    end

endmodule
