`timescale 1ns/1fs

module inst_dec_coverage (
    input logic [31:0] inst,
    input logic [4:0]  rs1,
    input logic [4:0]  rs2,
    input logic [4:0]  rd,
    input logic [6:0]  opcode,
    input logic [2:0]  funct3,
    input logic [6:0]  funct7
);

    covergroup cg_inst_dec with function sample();

        option.per_instance = 1;

        //--------------------------------------------------------
        // Exercise every possible decoded field value
        //--------------------------------------------------------
        cp_opcode: coverpoint opcode {
            bins each_opcode[] = {[7'd0:7'd127]};
        }

        cp_rd: coverpoint rd {
            bins each_rd[] = {[5'd0:5'd31]};
        }

        cp_rs1: coverpoint rs1 {
            bins each_rs1[] = {[5'd0:5'd31]};
        }

        cp_rs2: coverpoint rs2 {
            bins each_rs2[] = {[5'd0:5'd31]};
        }

        cp_funct3: coverpoint funct3 {
            bins each_funct3[] = {[3'd0:3'd7]};
        }

        cp_funct7: coverpoint funct7 {
            bins each_funct7[] = {[7'd0:7'd127]};
        }

        //--------------------------------------------------------
        // RV32I opcode classes used by the processor
        //--------------------------------------------------------
        cp_opcode_class: coverpoint opcode {
            bins load      = {7'b0000011};
            bins store     = {7'b0100011};
            bins branch    = {7'b1100011};
            bins jalr      = {7'b1100111};
            bins jal       = {7'b1101111};
            bins op_imm    = {7'b0010011};
            bins op        = {7'b0110011};
            bins lui       = {7'b0110111};
            bins auipc     = {7'b0010111};
            bins system    = {7'b1110011};
            bins other     = default;
        }

        //--------------------------------------------------------
        // Register-field relationships
        //
        // Encoding:
        // {rd_equals_rs1, rd_equals_rs2, rs1_equals_rs2}
        //--------------------------------------------------------
        cp_register_relation: coverpoint {
            (rd == rs1),
            (rd == rs2),
            (rs1 == rs2)
        } {
            bins all_different = {3'b000};
            bins rs1_rs2_same  = {3'b001};
            bins rd_rs2_same   = {3'b010};
            bins rd_rs1_same   = {3'b100};
            bins all_same      = {3'b111};

            illegal_bins impossible = {
                3'b011,
                3'b101,
                3'b110
            };
        }

        //--------------------------------------------------------
        // Directed edge-pattern instructions
        //--------------------------------------------------------
        cp_instruction_pattern: coverpoint inst {
            bins all_zero = {32'h00000000};
            bins all_one  = {32'hFFFFFFFF};
            bins alt_a    = {32'hAAAAAAAA};
            bins alt_5    = {32'h55555555};
            bins other    = default;
        }

    endgroup

    cg_inst_dec cg_inst_dec_i = new();

    /*
     * Allow continuous-assignment outputs to settle before sampling.
     */
    always @(inst) begin
        #1ps;
        cg_inst_dec_i.sample();
    end

endmodule
