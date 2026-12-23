module alu_coverage (
    input [3:0]  aluop,
    input [31:0] opr_a,
    input [31:0] opr_b,
    input [31:0] opr_res
);

    covergroup cg_alu with function sample (
        input [3:0]  sampled_aluop,
        input [31:0] sampled_a,
        input [31:0] sampled_b,
        input [31:0] sampled_res
    );
        option.per_instance = 1;

        cp_aluop: coverpoint sampled_aluop {
            bins add      = {4'b0000};
            bins sub      = {4'b0001};
            bins sll      = {4'b0010};
            bins slt      = {4'b0011};
            bins sltu     = {4'b0100};
            bins xor_op   = {4'b0101};
            bins srl      = {4'b0110};
            bins sra      = {4'b0111};
            bins or_op    = {4'b1000};
            bins and_op   = {4'b1001};
            bins pass_b   = {4'b1010};
            bins invalid[] = {
                4'b1011, 4'b1100, 4'b1101, 4'b1110, 4'b1111
            };
        }

        cp_a_class: coverpoint sampled_a {
            bins zero     = {32'h0000_0000};
            bins one      = {32'h0000_0001};
            bins max_pos  = {32'h7fff_ffff};
            bins min_neg  = {32'h8000_0000};
            bins all_ones = {32'hffff_ffff};
            bins other    = default;
        }

        cp_b_class: coverpoint sampled_b {
            bins zero     = {32'h0000_0000};
            bins one      = {32'h0000_0001};
            bins shamt31  = {32'h0000_001f};
            bins shamt32  = {32'h0000_0020};
            bins all_ones = {32'hffff_ffff};
            bins other    = default;
        }

        cp_result_class: coverpoint sampled_res {
            bins zero     = {32'h0000_0000};
            bins one      = {32'h0000_0001};
            bins max_pos  = {32'h7fff_ffff};
            bins min_neg  = {32'h8000_0000};
            bins all_ones = {32'hffff_ffff};
            bins other    = default;
        }

        cp_compare_result: coverpoint sampled_res
            iff ((sampled_aluop == 4'b0011) ||
                 (sampled_aluop == 4'b0100)) {
            bins false_result = {32'd0};
            bins true_result  = {32'd1};
        }

        cp_shift_amount: coverpoint sampled_b[4:0]
            iff ((sampled_aluop == 4'b0010) ||
                 (sampled_aluop == 4'b0110) ||
                 (sampled_aluop == 4'b0111)) {
            bins shamt_0  = {5'd0};
            bins shamt_1  = {5'd1};
            bins shamt_31 = {5'd31};
            bins middle   = {[5'd2:5'd30]};
        }

        cross_op_result:
            cross cp_aluop, cp_result_class {
                // SLT and SLTU can produce only 0 or 1.
                ignore_bins compare_non_boolean =
                    binsof(cp_aluop) intersect {
                        4'b0011, 4'b0100
                    } &&
                    binsof(cp_result_class) intersect {
                        32'h7fff_ffff,
                        32'h8000_0000,
                        32'hffff_ffff
                    };

                // Unsupported ALU operations always return zero.
                ignore_bins invalid_nonzero =
                    binsof(cp_aluop) intersect {
                        4'b1011, 4'b1100, 4'b1101,
                        4'b1110, 4'b1111
                    } &&
                    binsof(cp_result_class) intersect {
                        32'h0000_0001,
                        32'h7fff_ffff,
                        32'h8000_0000,
                        32'hffff_ffff
                    };
            }

    endgroup

    cg_alu cg_alu_i = new();

    always @(aluop or opr_a or opr_b or opr_res) begin
        #0;
        cg_alu_i.sample(aluop, opr_a, opr_b, opr_res);
    end

endmodule
