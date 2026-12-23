module br_cond_coverage (
    input [31:0] rdata1,
    input [31:0] rdata2,
    input [2:0]  br_type,
    input        br_taken
);

    covergroup cg_br_cond with function sample (
        input [31:0] sampled_rdata1,
        input [31:0] sampled_rdata2,
        input [2:0]  sampled_br_type,
        input        sampled_br_taken
    );
        option.per_instance = 1;

        cp_branch_type: coverpoint sampled_br_type {
            bins beq      = {3'b000};
            bins bne      = {3'b001};
            bins reserved[] = {3'b010, 3'b011};
            bins blt      = {3'b100};
            bins bge      = {3'b101};
            bins bltu     = {3'b110};
            bins bgeu     = {3'b111};
        }

        cp_taken: coverpoint sampled_br_taken {
            bins not_taken = {1'b0};
            bins taken     = {1'b1};
        }

        cp_operand_relation_unsigned: coverpoint {
            sampled_rdata1 == sampled_rdata2,
            sampled_rdata1 < sampled_rdata2,
            sampled_rdata1 > sampled_rdata2
        } {
            bins equal        = {3'b100};
            bins less_than    = {3'b010};
            bins greater_than = {3'b001};
        }

        cp_operand_relation_signed: coverpoint {
            $signed(sampled_rdata1) == $signed(sampled_rdata2),
            $signed(sampled_rdata1) <  $signed(sampled_rdata2),
            $signed(sampled_rdata1) >  $signed(sampled_rdata2)
        } {
            bins equal        = {3'b100};
            bins less_than    = {3'b010};
            bins greater_than = {3'b001};
        }

        cp_sign_combination: coverpoint {
            sampled_rdata1[31],
            sampled_rdata2[31]
        } {
            bins pos_pos = {2'b00};
            bins pos_neg = {2'b01};
            bins neg_pos = {2'b10};
            bins neg_neg = {2'b11};
        }

        cross_type_taken: cross cp_branch_type, cp_taken {
            ignore_bins reserved_taken =
                binsof(cp_branch_type) intersect {3'b010, 3'b011} &&
                binsof(cp_taken) intersect {1'b1};
        }

        cross_type_signs:
            cross cp_branch_type, cp_sign_combination;

    endgroup

    cg_br_cond cg_br_cond_i = new();

    always @(rdata1 or rdata2 or br_type or br_taken) begin
        #0;
        cg_br_cond_i.sample(
            rdata1,
            rdata2,
            br_type,
            br_taken
        );
    end

endmodule
