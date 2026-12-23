module adder_unit_coverage (
    input [31:0] a,
    input [31:0] b,
    input        sub,
    input [31:0] result
);

    covergroup cg_adder_unit with function sample (
        input [31:0] sampled_a,
        input [31:0] sampled_b,
        input        sampled_sub,
        input [31:0] sampled_result
    );
        option.per_instance = 1;

        cp_operation: coverpoint sampled_sub {
            bins addition    = {1'b0};
            bins subtraction = {1'b1};
        }

        cp_a_class: coverpoint sampled_a {
            bins zero        = {32'h0000_0000};
            bins one         = {32'h0000_0001};
            bins all_ones    = {32'hffff_ffff};
            bins max_pos     = {32'h7fff_ffff};
            bins min_neg     = {32'h8000_0000};
            bins alternating = {32'haaaa_aaaa, 32'h5555_5555};
            bins other       = default;
        }

        cp_b_class: coverpoint sampled_b {
            bins zero        = {32'h0000_0000};
            bins one         = {32'h0000_0001};
            bins all_ones    = {32'hffff_ffff};
            bins max_pos     = {32'h7fff_ffff};
            bins min_neg     = {32'h8000_0000};
            bins alternating = {32'haaaa_aaaa, 32'h5555_5555};
            bins other       = default;
        }

        cp_result_class: coverpoint sampled_result {
            bins zero        = {32'h0000_0000};
            bins one         = {32'h0000_0001};
            bins all_ones    = {32'hffff_ffff};
            bins max_pos     = {32'h7fff_ffff};
            bins min_neg     = {32'h8000_0000};
            bins alternating = {32'haaaa_aaaa, 32'h5555_5555};
            bins other       = default;
        }

        cp_relation: coverpoint {
            sampled_a == sampled_b,
            sampled_a < sampled_b,
            sampled_a > sampled_b
        } {
            bins equal        = {3'b100};
            bins less_than    = {3'b010};
            bins greater_than = {3'b001};
        }

        cross_operation_relation:
            cross cp_operation, cp_relation;

        cross_operation_result:
            cross cp_operation, cp_result_class;

    endgroup

    cg_adder_unit cg_adder_unit_i = new();

    always @(a or b or sub or result) begin
        #0;
        cg_adder_unit_i.sample(a, b, sub, result);
    end

endmodule
