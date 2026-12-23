`timescale 1ns/1fs

module imm_gen_assertions (
    input logic [31:0] inst,
    input logic [31:0] imm_val
);

    logic [6:0]  opcode;
    logic [2:0]  funct3;
    logic [31:0] expected_imm;
    logic        signals_known;

    always_comb begin
        opcode = inst[6:0];
        funct3 = inst[14:12];

        expected_imm = 32'h00000000;

        case (opcode)

            //----------------------------------------------------
            // OP-IMM
            //----------------------------------------------------
            7'b0010011: begin
                case (funct3)
                    // SLLI
                    3'b001:
                        expected_imm = {
                            27'b0,
                            inst[24:20]
                        };

                    // SRLI / SRAI
                    3'b101:
                        expected_imm = {
                            27'b0,
                            inst[24:20]
                        };

                    // ADDI, SLTI, SLTIU, XORI, ORI, ANDI
                    default:
                        expected_imm = {
                            {20{inst[31]}},
                            inst[31:20]
                        };
                endcase
            end

            //----------------------------------------------------
            // LOAD and JALR: I-type
            //----------------------------------------------------
            7'b0000011,
            7'b1100111:
                expected_imm = {
                    {20{inst[31]}},
                    inst[31:20]
                };

            //----------------------------------------------------
            // STORE: S-type
            //----------------------------------------------------
            7'b0100011:
                expected_imm = {
                    {20{inst[31]}},
                    inst[31:25],
                    inst[11:7]
                };

            //----------------------------------------------------
            // BRANCH: B-type
            //----------------------------------------------------
            7'b1100011:
                expected_imm = {
                    {19{inst[31]}},
                    inst[31],
                    inst[7],
                    inst[30:25],
                    inst[11:8],
                    1'b0
                };

            //----------------------------------------------------
            // LUI / AUIPC: U-type
            //----------------------------------------------------
            7'b0110111,
            7'b0010111:
                expected_imm = {
                    inst[31:12],
                    12'b0
                };

            //----------------------------------------------------
            // JAL: J-type
            //----------------------------------------------------
            7'b1101111:
                expected_imm = {
                    {11{inst[31]}},
                    inst[31],
                    inst[19:12],
                    inst[20],
                    inst[30:21],
                    1'b0
                };

            default:
                expected_imm = 32'h00000000;
        endcase

        signals_known = !$isunknown({
            inst,
            imm_val
        });

        if (signals_known) begin

            //----------------------------------------------------
            // Complete functional reference check
            //----------------------------------------------------
            a_immediate_correct:
                assert #0 (imm_val == expected_imm)
                else $error(
                    "[ASSERT][IMM_GEN] Immediate mismatch: inst=%08h opcode=%07b funct3=%03b expected=%08h actual=%08h",
                    inst,
                    opcode,
                    funct3,
                    expected_imm,
                    imm_val
                );

            //----------------------------------------------------
            // Shift-immediate operations use only shamt[4:0]
            //----------------------------------------------------
            if ((opcode == 7'b0010011) &&
                ((funct3 == 3'b001) ||
                 (funct3 == 3'b101))) begin

                a_shift_immediate:
                    assert #0 (
                        imm_val == {27'b0, inst[24:20]}
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] Shift immediate mismatch: shamt=%02h imm=%08h",
                        inst[24:20],
                        imm_val
                    );

                a_shift_upper_zero:
                    assert #0 (
                        imm_val[31:5] == 27'b0
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] Shift immediate upper bits are not zero"
                    );
            end

            //----------------------------------------------------
            // Normal I-type sign extension
            //----------------------------------------------------
            if (((opcode == 7'b0010011) &&
                 (funct3 != 3'b001) &&
                 (funct3 != 3'b101)) ||
                (opcode == 7'b0000011) ||
                (opcode == 7'b1100111)) begin

                a_itype_sign_extension:
                    assert #0 (
                        imm_val[31:12] == {20{inst[31]}}
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] I-type sign extension failed"
                    );
            end

            //----------------------------------------------------
            // S-type reconstruction
            //----------------------------------------------------
            if (opcode == 7'b0100011) begin
                a_stype_fields:
                    assert #0 (
                        (imm_val[31:12] == {20{inst[31]}}) &&
                        (imm_val[11:5]  == inst[31:25])   &&
                        (imm_val[4:0]   == inst[11:7])
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] S-type reconstruction failed"
                    );
            end

            //----------------------------------------------------
            // B-type reconstruction and alignment
            //----------------------------------------------------
            if (opcode == 7'b1100011) begin
                a_btype_alignment:
                    assert #0 (imm_val[0] == 1'b0)
                    else $error(
                        "[ASSERT][IMM_GEN] B-type bit 0 is not zero"
                    );

                a_btype_fields:
                    assert #0 (
                        (imm_val[12]   == inst[31])    &&
                        (imm_val[11]   == inst[7])     &&
                        (imm_val[10:5] == inst[30:25]) &&
                        (imm_val[4:1]  == inst[11:8])
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] B-type reconstruction failed"
                    );
            end

            //----------------------------------------------------
            // U-type reconstruction
            //----------------------------------------------------
            if ((opcode == 7'b0110111) ||
                (opcode == 7'b0010111)) begin

                a_utype_fields:
                    assert #0 (
                        (imm_val[31:12] == inst[31:12]) &&
                        (imm_val[11:0]  == 12'h000)
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] U-type reconstruction failed"
                    );
            end

            //----------------------------------------------------
            // J-type reconstruction and alignment
            //----------------------------------------------------
            if (opcode == 7'b1101111) begin
                a_jtype_alignment:
                    assert #0 (imm_val[0] == 1'b0)
                    else $error(
                        "[ASSERT][IMM_GEN] J-type bit 0 is not zero"
                    );

                a_jtype_fields:
                    assert #0 (
                        (imm_val[20]    == inst[31])    &&
                        (imm_val[19:12] == inst[19:12]) &&
                        (imm_val[11]    == inst[20])    &&
                        (imm_val[10:1]  == inst[30:21])
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] J-type reconstruction failed"
                    );
            end

            //----------------------------------------------------
            // Unsupported opcode returns zero
            //----------------------------------------------------
            if ((opcode != 7'b0010011) &&
                (opcode != 7'b0000011) &&
                (opcode != 7'b1100111) &&
                (opcode != 7'b0100011) &&
                (opcode != 7'b1100011) &&
                (opcode != 7'b0110111) &&
                (opcode != 7'b0010111) &&
                (opcode != 7'b1101111)) begin

                a_unsupported_zero:
                    assert #0 (
                        imm_val == 32'h00000000
                    )
                    else $error(
                        "[ASSERT][IMM_GEN] Unsupported opcode produced nonzero immediate"
                    );
            end
        end
    end

endmodule
