`timescale 1ns/1fs

module mux_2x1_coverage (
    input logic [31:0] in_0,
    input logic [31:0] in_1,
    input logic        select_line,
    input logic [31:0] out
);

    logic inputs_equal;
    logic selected_zero;
    logic selected_ones;
    logic selected_other;

    always_comb begin
        inputs_equal = (in_0 === in_1);

        selected_zero =
            ((select_line === 1'b0) && (in_0 === 32'h00000000)) ||
            ((select_line === 1'b1) && (in_1 === 32'h00000000));

        selected_ones =
            ((select_line === 1'b0) && (in_0 === 32'hFFFFFFFF)) ||
            ((select_line === 1'b1) && (in_1 === 32'hFFFFFFFF));

        selected_other =
            ((select_line === 1'b0) &&
             (in_0 !== 32'h00000000) &&
             (in_0 !== 32'hFFFFFFFF)) ||
            ((select_line === 1'b1) &&
             (in_1 !== 32'h00000000) &&
             (in_1 !== 32'hFFFFFFFF));
    end

    covergroup cg_mux_2x1;
        option.per_instance = 1;
        option.name = "cg_mux_2x1";

        cp_select: coverpoint select_line {
            bins select_in_0 = {1'b0};
            bins select_in_1 = {1'b1};
        }

        cp_equal_inputs: coverpoint inputs_equal {
            bins unequal = {1'b0};
            bins equal   = {1'b1};
        }

        cp_selected_class: coverpoint {
            selected_other,
            selected_ones,
            selected_zero
        } {
            bins selected_zero  = {3'b001};
            bins selected_ones  = {3'b010};
            bins selected_other = {3'b100};
        }

        cp_output_class: coverpoint out {
            bins zero  = {32'h00000000};
            bins ones  = {32'hFFFFFFFF};
            bins other = default;
        }

        cross_select_class:
            cross cp_select, cp_selected_class;
    endgroup

    cg_mux_2x1 cov = new();

    always @(in_0 or in_1 or select_line or out) begin
        #0;
        if ((select_line === 1'b0) || (select_line === 1'b1))
            cov.sample();
    end

endmodule
