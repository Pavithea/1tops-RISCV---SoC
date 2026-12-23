`timescale 1ns/1fs

module inst_dec_assertions (
    input logic [31:0] inst,
    input logic [4:0]  rs1,
    input logic [4:0]  rs2,
    input logic [4:0]  rd,
    input logic [6:0]  opcode,
    input logic [2:0]  funct3,
    input logic [6:0]  funct7
);

    always_comb begin
        /*
         * Allow checking only when the instruction and decoded
         * outputs contain known 0/1 values.
         */
        if (!$isunknown({
            inst,
            rs1,
            rs2,
            rd,
            opcode,
            funct3,
            funct7
        })) begin

            a_rs1_field:
                assert #0 (rs1 == inst[19:15])
                else $error(
                    "[ASSERT][INST_DEC] rs1 mismatch: inst=%08h expected=%02d actual=%02d",
                    inst,
                    inst[19:15],
                    rs1
                );

            a_rs2_field:
                assert #0 (rs2 == inst[24:20])
                else $error(
                    "[ASSERT][INST_DEC] rs2 mismatch: inst=%08h expected=%02d actual=%02d",
                    inst,
                    inst[24:20],
                    rs2
                );

            a_rd_field:
                assert #0 (rd == inst[11:7])
                else $error(
                    "[ASSERT][INST_DEC] rd mismatch: inst=%08h expected=%02d actual=%02d",
                    inst,
                    inst[11:7],
                    rd
                );

            a_opcode_field:
                assert #0 (opcode == inst[6:0])
                else $error(
                    "[ASSERT][INST_DEC] opcode mismatch: inst=%08h expected=%07b actual=%07b",
                    inst,
                    inst[6:0],
                    opcode
                );

            a_funct3_field:
                assert #0 (funct3 == inst[14:12])
                else $error(
                    "[ASSERT][INST_DEC] funct3 mismatch: inst=%08h expected=%03b actual=%03b",
                    inst,
                    inst[14:12],
                    funct3
                );

            a_funct7_field:
                assert #0 (funct7 == inst[31:25])
                else $error(
                    "[ASSERT][INST_DEC] funct7 mismatch: inst=%08h expected=%07b actual=%07b",
                    inst,
                    inst[31:25],
                    funct7
                );

            /*
             * Combined check ensures all extracted fields correspond
             * to the same instruction value.
             */
            a_all_fields:
                assert #0 ({
                    funct7,
                    rs2,
                    rs1,
                    funct3,
                    rd,
                    opcode
                } == {
                    inst[31:25],
                    inst[24:20],
                    inst[19:15],
                    inst[14:12],
                    inst[11:7],
                    inst[6:0]
                })
                else $error(
                    "[ASSERT][INST_DEC] Combined field extraction mismatch: inst=%08h",
                    inst
                );
        end
    end

endmodule
