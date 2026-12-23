module rv32i_csla_bec_32_coverage (
    input [31:0] a,
    input [31:0] b,
    input        cin,
    input [31:0] sum,
    input        cout
);

    covergroup cg_rv32i_csla_bec_32 with function sample (
        input [31:0] sampled_a,
        input [31:0] sampled_b,
        input        sampled_cin,
        input [31:0] sampled_sum,
        input        sampled_cout
    );
        option.per_instance = 1;

        cp_cin: coverpoint sampled_cin {
            bins cin_0 = {1'b0};
            bins cin_1 = {1'b1};
        }

        cp_cout: coverpoint sampled_cout {
            bins no_carry = {1'b0};
            bins carry    = {1'b1};
        }

        cp_a_class: coverpoint sampled_a {
            bins zero        = {32'h0000_0000};
            bins all_ones    = {32'hffff_ffff};
            bins max_pos     = {32'h7fff_ffff};
            bins min_neg     = {32'h8000_0000};
            bins alternating = {32'haaaa_aaaa, 32'h5555_5555};
            bins other       = default;
        }

        cp_b_class: coverpoint sampled_b {
            bins zero        = {32'h0000_0000};
            bins all_ones    = {32'hffff_ffff};
            bins one         = {32'h0000_0001};
            bins alternating = {32'haaaa_aaaa, 32'h5555_5555};
            bins other       = default;
        }

        cp_sum_class: coverpoint sampled_sum {
            bins zero        = {32'h0000_0000};
            bins all_ones    = {32'hffff_ffff};
            bins max_pos     = {32'h7fff_ffff};
            bins min_neg     = {32'h8000_0000};
            bins other       = default;
        }

        cp_carry_boundary: coverpoint {
            sampled_cout,
            sampled_sum[31],
            sampled_sum[28],
            sampled_sum[24],
            sampled_sum[20],
            sampled_sum[16],
            sampled_sum[12],
            sampled_sum[8],
            sampled_sum[4]
        };

        cross_cin_cout: cross cp_cin, cp_cout;

    endgroup

    cg_rv32i_csla_bec_32 cg_rv32i_csla_bec_32_i = new();

    always @(a or b or cin or sum or cout) begin
        #0;
        cg_rv32i_csla_bec_32_i.sample(a, b, cin, sum, cout);
    end

endmodule
