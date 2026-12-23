module csla_bec_block_coverage (
    input [3:0] a,
    input [3:0] b,
    input       cin,
    input [3:0] sum,
    input       cout
);

    covergroup cg_csla_bec_block with function sample (
        input [3:0] sampled_a,
        input [3:0] sampled_b,
        input       sampled_cin,
        input [3:0] sampled_sum,
        input       sampled_cout
    );
        option.per_instance = 1;

        cp_a: coverpoint sampled_a {
            bins all_values[] = {[4'h0:4'hf]};
        }

        cp_b: coverpoint sampled_b {
            bins all_values[] = {[4'h0:4'hf]};
        }

        cp_cin: coverpoint sampled_cin {
            bins cin_0 = {1'b0};
            bins cin_1 = {1'b1};
        }

        cp_sum: coverpoint sampled_sum {
            bins all_values[] = {[4'h0:4'hf]};
        }

        cp_cout: coverpoint sampled_cout {
            bins no_carry = {1'b0};
            bins carry    = {1'b1};
        }

        cp_result_class: coverpoint {sampled_cout, sampled_sum} {
            bins zero_result    = {5'h00};
            bins low_results[]  = {[5'h01:5'h0f]};
            bins carry_results[] = {[5'h10:5'h1f]};
        }

        cross_inputs: cross cp_a, cp_b, cp_cin;

    endgroup

    cg_csla_bec_block cg_csla_bec_block_i = new();

    always @(a or b or cin or sum or cout) begin
        #0;
        cg_csla_bec_block_i.sample(a, b, cin, sum, cout);
    end

endmodule
