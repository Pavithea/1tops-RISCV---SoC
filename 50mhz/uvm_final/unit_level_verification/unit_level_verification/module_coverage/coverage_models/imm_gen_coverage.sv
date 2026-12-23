module imm_gen_coverage (
    input [31:0] inst,
    input [31:0] imm_val
);

    covergroup cg_imm_gen with function sample (
        input [31:0] sampled_inst,
        input [31:0] sampled_imm
    );
        option.per_instance = 1;

        cp_opcode: coverpoint sampled_inst[6:0] {
            bins load        = {7'b0000011};
            bins op_imm      = {7'b0010011};
            bins auipc       = {7'b0010111};
            bins store       = {7'b0100011};
            bins lui         = {7'b0110111};
            bins branch      = {7'b1100011};
            bins jalr        = {7'b1100111};
            bins jal         = {7'b1101111};
            bins unsupported = default;
        }

        cp_op_imm_funct3: coverpoint sampled_inst[14:12]
            iff (sampled_inst[6:0] == 7'b0010011) {
            bins addi  = {3'b000};
            bins slli  = {3'b001};
            bins slti  = {3'b010};
            bins sltiu = {3'b011};
            bins xori  = {3'b100};
            bins srli_srai = {3'b101};
            bins ori   = {3'b110};
            bins andi  = {3'b111};
        }

        cp_immediate_sign: coverpoint sampled_imm[31] {
            bins positive = {1'b0};
            bins negative = {1'b1};
        }

        cp_immediate_class: coverpoint sampled_imm {
            bins zero          = {32'h0000_0000};
            bins plus_one      = {32'h0000_0001};
            bins minus_one     = {32'hffff_ffff};
            bins i_max_pos     = {32'h0000_07ff};
            bins i_min_neg     = {32'hffff_f800};
            bins b_max_pos     = {32'h0000_0ffe};
            bins b_min_neg     = {32'hffff_f000};
            bins j_max_pos     = {32'h000f_fffe};
            bins j_min_neg     = {32'hfff0_0000};
            bins utype_value   = default;
        }

        cp_alignment: coverpoint sampled_imm[1:0] {
            bins aligned_4 = {2'b00};
            bins aligned_2 = {2'b10};
            bins odd[]     = {2'b01, 2'b11};
        }

        cross_opcode_sign:
            cross cp_opcode, cp_immediate_sign;

    endgroup

    cg_imm_gen cg_imm_gen_i = new();

    always @(inst or imm_val) begin
        #0;
        cg_imm_gen_i.sample(inst, imm_val);
    end

endmodule
