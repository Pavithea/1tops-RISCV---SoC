module mux_4x1_coverage (
    input [31:0] in_0,
    input [31:0] in_1,
    input [31:0] in_2,
    input [31:0] in_3,
    input [ 1:0] select_line,
    input [31:0] out
);

    covergroup cg_mux_4x1 with function sample (
        input [1:0] sampled_select,
        input [1:0] sampled_class,
        input       sampled_all_equal
    );
        option.per_instance = 1;

        cp_select: coverpoint sampled_select
            iff (!$isunknown(sampled_select)) {
            bins select_in_0 = {2'b00};
            bins select_in_1 = {2'b01};
            bins select_in_2 = {2'b10};
            bins select_in_3 = {2'b11};
        }

        cp_all_inputs_equal: coverpoint sampled_all_equal
            iff (!$isunknown(sampled_select)) {
            bins unequal = {1'b0};
            bins equal   = {1'b1};
        }

        cp_selected_class: coverpoint sampled_class
            iff (!$isunknown(sampled_select)) {
            bins selected_zero  = {2'b00};
            bins selected_ones  = {2'b01};
            bins selected_other = {2'b10};
        }

        cross_select_class: cross cp_select, cp_selected_class;

    endgroup

    cg_mux_4x1 cg_mux_4x1_i = new();

    always @(in_0 or in_1 or in_2 or in_3 or select_line or out) begin
        #0;
        cg_mux_4x1_i.sample(
            select_line,
            (out == 32'h0000_0000) ? 2'b00 :
            (out == 32'hffff_ffff) ? 2'b01 :
                                     2'b10,
            (in_0 == in_1) &&
            (in_1 == in_2) &&
            (in_2 == in_3)
        );
    end

endmodule
