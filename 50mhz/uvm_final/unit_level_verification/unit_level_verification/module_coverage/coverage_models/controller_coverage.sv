`timescale 1ns/1fs

module controller_coverage (
    input logic [6:0]  opcode,
    input logic [2:0]  funct3,
    input logic [6:0]  funct7,
    input logic [11:0] funct12,
    input logic [4:0]  rs1,
    input logic [4:0]  rd,
    input logic        br_taken,

    input logic [3:0]  aluop,
    input logic        rf_en,
    input logic        rd_en,
    input logic        wr_en,
    input logic        br_take,
    input logic        csr_rd,
    input logic        csr_wr,
    input logic        is_mret,
    input logic        is_ecall,
    input logic        is_ebreak,
    input logic        illegal_inst
);

    covergroup controller_cg;
        option.per_instance = 1;

        cp_opcode: coverpoint opcode {
            bins load      = {7'b0000011};
            bins store     = {7'b0100011};
            bins op_imm    = {7'b0010011};
            bins op        = {7'b0110011};
            bins lui       = {7'b0110111};
            bins auipc     = {7'b0010111};
            bins branch    = {7'b1100011};
            bins jalr      = {7'b1100111};
            bins jal       = {7'b1101111};
            bins fence     = {7'b0001111};
            bins system    = {7'b1110011};
            bins unknown   = default;
        }

        cp_aluop: coverpoint aluop {
            bins add    = {4'b0000};
            bins sub_op = {4'b0001};
            bins sll    = {4'b0010};
            bins slt    = {4'b0011};
            bins sltu   = {4'b0100};
            bins xor_op = {4'b0101};
            bins srl    = {4'b0110};
            bins sra    = {4'b0111};
            bins or_op  = {4'b1000};
            bins and_op = {4'b1001};
            bins pass_b = {4'b1010};
        }

        cp_branch_funct3: coverpoint funct3
            iff (opcode == 7'b1100011) {
            bins beq  = {3'b000};
            bins bne  = {3'b001};
            bins blt  = {3'b100};
            bins bge  = {3'b101};
            bins bltu = {3'b110};
            bins bgeu = {3'b111};
            bins reserved = {3'b010, 3'b011};
        }

        cp_branch_result: coverpoint br_taken
            iff (opcode == 7'b1100011);

        cp_illegal: coverpoint illegal_inst {
            bins legal   = {1'b0};
            bins illegal = {1'b1};
        }

        cp_branch_illegal: coverpoint illegal_inst
            iff (opcode == 7'b1100011) {
            bins legal   = {1'b0};
            bins illegal = {1'b1};
        }

        cp_branch_redirect: coverpoint br_take
            iff (opcode == 7'b1100011) {
            bins not_taken = {1'b0};
            bins taken     = {1'b1};
        }

        cp_system: coverpoint {
            is_ecall,
            is_ebreak,
            is_mret
        } iff (opcode == 7'b1110011) {
            bins none   = {3'b000};
            bins mret   = {3'b001};
            bins ebreak = {3'b010};
            bins ecall  = {3'b100};
        }

        cp_csr_read:  coverpoint csr_rd;
        cp_csr_write: coverpoint csr_wr;

        cross_branch_taken:
            cross cp_branch_funct3, cp_branch_result;

        cross_branch_decode:
            cross cp_branch_funct3,
                  cp_branch_result,
                  cp_branch_illegal {
                ignore_bins legal_reserved =
                    binsof(cp_branch_funct3.reserved) &&
                    binsof(cp_branch_illegal.legal);

                ignore_bins illegal_legal_branch =
                    !binsof(cp_branch_funct3.reserved) &&
                    binsof(cp_branch_illegal.illegal);
            }
    endgroup

    controller_cg cg;

    initial cg = new();

    always @(*) begin
        if (!$isunknown({
            opcode,
            funct3,
            funct7,
            funct12,
            rs1,
            rd,
            br_taken,
            aluop,
            illegal_inst
        })) begin
            #0 cg.sample();
        end
    end

endmodule
