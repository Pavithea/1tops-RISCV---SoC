`timescale 1ns/1fs

module controller_assertions (
    input logic [6:0]  opcode,
    input logic [2:0]  funct3,
    input logic [6:0]  funct7,
    input logic [11:0] funct12,
    input logic [4:0]  rs1,
    input logic [4:0]  rd,
    input logic        br_taken,

    input logic [3:0]  aluop,
    input logic        rf_en,
    input logic        sel_a,
    input logic        sel_b,
    input logic        rd_en,
    input logic        wr_en,
    input logic [1:0]  wb_sel,
    input logic [2:0]  mem_acc_mode,
    input logic [2:0]  br_type,
    input logic        br_take,
    input logic        csr_rd,
    input logic        csr_wr,
    input logic        is_mret,
    input logic        is_ecall,
    input logic        is_ebreak,
    input logic        illegal_inst
);

    logic input_known;

    always_comb begin
        input_known = !$isunknown({
            opcode,
            funct3,
            funct7,
            funct12,
            rs1,
            rd,
            br_taken
        });

        if (input_known) begin

            //----------------------------------------------------
            // General safety invariants
            //----------------------------------------------------
            a_no_simultaneous_load_store:
                assert #0 (!(rd_en && wr_en))
                else $error(
                    "[ASSERT][CONTROLLER] rd_en and wr_en both asserted"
                );

            a_single_system_event:
                assert #0 (
                    ({1'b0,is_mret} +
                     {1'b0,is_ecall} +
                     {1'b0,is_ebreak}) <= 2'd1
                )
                else $error(
                    "[ASSERT][CONTROLLER] Multiple SYSTEM events asserted"
                );

            a_illegal_has_no_side_effect:
                assert #0 (
                    !illegal_inst ||
                    (!rf_en &&
                     !rd_en &&
                     !wr_en &&
                     !br_take &&
                     !csr_rd &&
                     !csr_wr &&
                     !is_mret &&
                     !is_ecall &&
                     !is_ebreak)
                )
                else $error(
                    "[ASSERT][CONTROLLER] Illegal instruction has side effect"
                );

            //----------------------------------------------------
            // R-type instruction decoding
            //----------------------------------------------------
            if (opcode == 7'b0110011) begin
                a_rtype_common:
                    assert #0 (
                        sel_a       == 1'b1 &&
                        sel_b       == 1'b0 &&
                        rd_en       == 1'b0 &&
                        wr_en       == 1'b0 &&
                        wb_sel      == 2'b01 &&
                        br_take     == 1'b0 &&
                        mem_acc_mode== 3'b111
                    )
                    else $error(
                        "[ASSERT][CONTROLLER] R-type common controls incorrect"
                    );

                case (funct3)
                    3'b000: begin
                        if (funct7 == 7'b0000000)
                            assert #0 (rf_en && !illegal_inst &&
                                       aluop == 4'b0000)
                            else $error("[ASSERT][CONTROLLER] ADD decode");
                        else if (funct7 == 7'b0100000)
                            assert #0 (rf_en && !illegal_inst &&
                                       aluop == 4'b0001)
                            else $error("[ASSERT][CONTROLLER] SUB decode");
                        else
                            assert #0 (!rf_en && illegal_inst)
                            else $error("[ASSERT][CONTROLLER] Illegal ADD/SUB funct7");
                    end

                    3'b001:
                        assert #0 (
                            (funct7 == 7'b0000000) ?
                            (rf_en && !illegal_inst &&
                             aluop == 4'b0010) :
                            (!rf_en && illegal_inst)
                        )
                        else $error("[ASSERT][CONTROLLER] SLL decode");

                    3'b010:
                        assert #0 (
                            (funct7 == 7'b0000000) ?
                            (rf_en && !illegal_inst &&
                             aluop == 4'b0011) :
                            (!rf_en && illegal_inst)
                        )
                        else $error("[ASSERT][CONTROLLER] SLT decode");

                    3'b011:
                        assert #0 (
                            (funct7 == 7'b0000000) ?
                            (rf_en && !illegal_inst &&
                             aluop == 4'b0100) :
                            (!rf_en && illegal_inst)
                        )
                        else $error("[ASSERT][CONTROLLER] SLTU decode");

                    3'b100:
                        assert #0 (
                            (funct7 == 7'b0000000) ?
                            (rf_en && !illegal_inst &&
                             aluop == 4'b0101) :
                            (!rf_en && illegal_inst)
                        )
                        else $error("[ASSERT][CONTROLLER] XOR decode");

                    3'b101: begin
                        if (funct7 == 7'b0000000)
                            assert #0 (rf_en && !illegal_inst &&
                                       aluop == 4'b0110)
                            else $error("[ASSERT][CONTROLLER] SRL decode");
                        else if (funct7 == 7'b0100000)
                            assert #0 (rf_en && !illegal_inst &&
                                       aluop == 4'b0111)
                            else $error("[ASSERT][CONTROLLER] SRA decode");
                        else
                            assert #0 (!rf_en && illegal_inst)
                            else $error("[ASSERT][CONTROLLER] Illegal shift funct7");
                    end

                    3'b110:
                        assert #0 (
                            (funct7 == 7'b0000000) ?
                            (rf_en && !illegal_inst &&
                             aluop == 4'b1000) :
                            (!rf_en && illegal_inst)
                        )
                        else $error("[ASSERT][CONTROLLER] OR decode");

                    3'b111:
                        assert #0 (
                            (funct7 == 7'b0000000) ?
                            (rf_en && !illegal_inst &&
                             aluop == 4'b1001) :
                            (!rf_en && illegal_inst)
                        )
                        else $error("[ASSERT][CONTROLLER] AND decode");
                endcase
            end

            //----------------------------------------------------
            // I-type ALU decoding
            //----------------------------------------------------
            if (opcode == 7'b0010011) begin
                a_itype_common:
                    assert #0 (
                        sel_a  == 1'b1 &&
                        sel_b  == 1'b1 &&
                        rd_en  == 1'b0 &&
                        wr_en  == 1'b0 &&
                        wb_sel == 2'b01
                    )
                    else $error(
                        "[ASSERT][CONTROLLER] I-type common controls incorrect"
                    );

                case (funct3)
                    3'b000:
                        assert #0 (rf_en && !illegal_inst &&
                                   aluop == 4'b0000)
                        else $error("[ASSERT][CONTROLLER] ADDI decode");

                    3'b010:
                        assert #0 (rf_en && !illegal_inst &&
                                   aluop == 4'b0011)
                        else $error("[ASSERT][CONTROLLER] SLTI decode");

                    3'b011:
                        assert #0 (rf_en && !illegal_inst &&
                                   aluop == 4'b0100)
                        else $error("[ASSERT][CONTROLLER] SLTIU decode");

                    3'b100:
                        assert #0 (rf_en && !illegal_inst &&
                                   aluop == 4'b0101)
                        else $error("[ASSERT][CONTROLLER] XORI decode");

                    3'b110:
                        assert #0 (rf_en && !illegal_inst &&
                                   aluop == 4'b1000)
                        else $error("[ASSERT][CONTROLLER] ORI decode");

                    3'b111:
                        assert #0 (rf_en && !illegal_inst &&
                                   aluop == 4'b1001)
                        else $error("[ASSERT][CONTROLLER] ANDI decode");

                    3'b001:
                        assert #0 (
                            (funct7 == 7'b0000000) ?
                            (rf_en && !illegal_inst &&
                             aluop == 4'b0010) :
                            (!rf_en && illegal_inst)
                        )
                        else $error("[ASSERT][CONTROLLER] SLLI decode");

                    3'b101: begin
                        if (funct7 == 7'b0000000)
                            assert #0 (rf_en && !illegal_inst &&
                                       aluop == 4'b0110)
                            else $error("[ASSERT][CONTROLLER] SRLI decode");
                        else if (funct7 == 7'b0100000)
                            assert #0 (rf_en && !illegal_inst &&
                                       aluop == 4'b0111)
                            else $error("[ASSERT][CONTROLLER] SRAI decode");
                        else
                            assert #0 (!rf_en && illegal_inst)
                            else $error("[ASSERT][CONTROLLER] Illegal I-shift funct7");
                    end
                endcase
            end

            //----------------------------------------------------
            // LOAD
            //----------------------------------------------------
            if (opcode == 7'b0000011) begin
                a_load_common:
                    assert #0 (
                        sel_a  == 1'b1 &&
                        sel_b  == 1'b1 &&
                        wb_sel == 2'b10 &&
                        wr_en  == 1'b0 &&
                        aluop  == 4'b0000
                    )
                    else $error(
                        "[ASSERT][CONTROLLER] LOAD common controls incorrect"
                    );

                case (funct3)
                    3'b000: assert #0 (rf_en && rd_en &&
                                       !illegal_inst &&
                                       mem_acc_mode == 3'b000);
                    3'b001: assert #0 (rf_en && rd_en &&
                                       !illegal_inst &&
                                       mem_acc_mode == 3'b001);
                    3'b010: assert #0 (rf_en && rd_en &&
                                       !illegal_inst &&
                                       mem_acc_mode == 3'b010);
                    3'b100: assert #0 (rf_en && rd_en &&
                                       !illegal_inst &&
                                       mem_acc_mode == 3'b011);
                    3'b101: assert #0 (rf_en && rd_en &&
                                       !illegal_inst &&
                                       mem_acc_mode == 3'b100);
                    default:
                        assert #0 (!rf_en && !rd_en &&
                                   illegal_inst &&
                                   mem_acc_mode == 3'b111)
                        else $error("[ASSERT][CONTROLLER] Illegal LOAD decode");
                endcase
            end

            //----------------------------------------------------
            // STORE
            //----------------------------------------------------
            if (opcode == 7'b0100011) begin
                a_store_common:
                    assert #0 (
                        !rf_en &&
                        sel_a == 1'b1 &&
                        sel_b == 1'b1 &&
                        !rd_en &&
                        aluop == 4'b0000
                    )
                    else $error(
                        "[ASSERT][CONTROLLER] STORE common controls incorrect"
                    );

                case (funct3)
                    3'b000: assert #0 (wr_en && !illegal_inst &&
                                       mem_acc_mode == 3'b000);
                    3'b001: assert #0 (wr_en && !illegal_inst &&
                                       mem_acc_mode == 3'b001);
                    3'b010: assert #0 (wr_en && !illegal_inst &&
                                       mem_acc_mode == 3'b010);
                    default:
                        assert #0 (!wr_en && illegal_inst &&
                                   mem_acc_mode == 3'b111)
                        else $error("[ASSERT][CONTROLLER] Illegal STORE decode");
                endcase
            end

            //----------------------------------------------------
            // BRANCH
            //----------------------------------------------------
            if (opcode == 7'b1100011) begin
                a_branch_common:
                    assert #0 (
                        !rf_en &&
                        sel_a == 1'b0 &&
                        sel_b == 1'b1 &&
                        !rd_en &&
                        !wr_en &&
                        br_type == funct3
                    )
                    else $error(
                        "[ASSERT][CONTROLLER] BRANCH common controls incorrect"
                    );

                if ((funct3 == 3'b010) ||
                    (funct3 == 3'b011)) begin

                    assert #0 (illegal_inst && !br_take)
                    else $error(
                        "[ASSERT][CONTROLLER] Reserved branch accepted"
                    );
                end
                else begin
                    assert #0 (!illegal_inst &&
                               br_take == br_taken)
                    else $error(
                        "[ASSERT][CONTROLLER] Legal branch control mismatch"
                    );
                end
            end

            //----------------------------------------------------
            // Upper-immediate and jump instructions
            //----------------------------------------------------
            if (opcode == 7'b0110111)
                assert #0 (
                    rf_en && !illegal_inst &&
                    !sel_a && sel_b &&
                    aluop == 4'b1010 &&
                    wb_sel == 2'b01
                )
                else $error("[ASSERT][CONTROLLER] LUI decode");

            if (opcode == 7'b0010111)
                assert #0 (
                    rf_en && !illegal_inst &&
                    !sel_a && sel_b &&
                    aluop == 4'b0000 &&
                    wb_sel == 2'b01
                )
                else $error("[ASSERT][CONTROLLER] AUIPC decode");

            if (opcode == 7'b1101111)
                assert #0 (
                    rf_en && !illegal_inst &&
                    !sel_a && sel_b &&
                    wb_sel == 2'b00 &&
                    br_take
                )
                else $error("[ASSERT][CONTROLLER] JAL decode");

            if (opcode == 7'b1100111) begin
                if (funct3 == 3'b000)
                    assert #0 (
                        rf_en && !illegal_inst &&
                        sel_a && sel_b &&
                        wb_sel == 2'b00 &&
                        br_take
                    )
                    else $error("[ASSERT][CONTROLLER] JALR decode");
                else
                    assert #0 (
                        !rf_en && illegal_inst && !br_take
                    )
                    else $error("[ASSERT][CONTROLLER] Illegal JALR accepted");
            end

            //----------------------------------------------------
            // FENCE
            //----------------------------------------------------
            if (opcode == 7'b0001111) begin
                if (funct3 == 3'b000)
                    assert #0 (
                        !illegal_inst &&
                        !rf_en && !rd_en && !wr_en &&
                        !br_take && !csr_rd && !csr_wr
                    )
                    else $error("[ASSERT][CONTROLLER] FENCE decode");
                else
                    assert #0 (
                        illegal_inst &&
                        !rf_en && !rd_en && !wr_en &&
                        !br_take
                    )
                    else $error(
                        "[ASSERT][CONTROLLER] Unsupported FENCE encoding accepted"
                    );
            end

            //----------------------------------------------------
            // SYSTEM and CSR
            //----------------------------------------------------
            if (opcode == 7'b1110011) begin
                if (funct3 == 3'b000) begin
                    if ((rs1 != 5'd0) || (rd != 5'd0)) begin
                        assert #0 (
                            illegal_inst &&
                            !is_ecall &&
                            !is_ebreak &&
                            !is_mret
                        )
                        else $error(
                            "[ASSERT][CONTROLLER] Malformed SYSTEM accepted"
                        );
                    end
                    else begin
                        case (funct12)
                            12'h000:
                                assert #0 (
                                    is_ecall &&
                                    !is_ebreak &&
                                    !is_mret &&
                                    !illegal_inst
                                )
                                else $error("[ASSERT][CONTROLLER] ECALL decode");

                            12'h001:
                                assert #0 (
                                    !is_ecall &&
                                    is_ebreak &&
                                    !is_mret &&
                                    !illegal_inst
                                )
                                else $error("[ASSERT][CONTROLLER] EBREAK decode");

                            12'h105:
                                assert #0 (
                                    !is_ecall &&
                                    !is_ebreak &&
                                    !is_mret &&
                                    !illegal_inst
                                )
                                else $error("[ASSERT][CONTROLLER] WFI decode");

                            12'h302:
                                assert #0 (
                                    !is_ecall &&
                                    !is_ebreak &&
                                    is_mret &&
                                    !illegal_inst
                                )
                                else $error("[ASSERT][CONTROLLER] MRET decode");

                            default:
                                assert #0 (
                                    illegal_inst &&
                                    !is_ecall &&
                                    !is_ebreak &&
                                    !is_mret
                                )
                                else $error(
                                    "[ASSERT][CONTROLLER] Unknown SYSTEM accepted"
                                );
                        endcase
                    end
                end
                else if ((funct3 == 3'b001) ||
                         (funct3 == 3'b010) ||
                         (funct3 == 3'b011) ||
                         (funct3 == 3'b101) ||
                         (funct3 == 3'b110) ||
                         (funct3 == 3'b111)) begin

                    a_csr_common:
                        assert #0 (
                            rf_en &&
                            wb_sel == 2'b11 &&
                            csr_wr &&
                            !illegal_inst &&
                            !is_ecall &&
                            !is_ebreak &&
                            !is_mret
                        )
                        else $error(
                            "[ASSERT][CONTROLLER] CSR common controls incorrect"
                        );

                    if ((funct3 == 3'b001) ||
                        (funct3 == 3'b101)) begin
                        assert #0 (csr_rd == (rd != 5'd0))
                        else $error(
                            "[ASSERT][CONTROLLER] CSRRW/CSRRWI read control incorrect"
                        );
                    end
                    else begin
                        assert #0 (csr_rd)
                        else $error(
                            "[ASSERT][CONTROLLER] CSRRS/CSRRC read not enabled"
                        );
                    end
                end
                else begin
                    assert #0 (illegal_inst)
                    else $error(
                        "[ASSERT][CONTROLLER] Reserved SYSTEM funct3 accepted"
                    );
                end
            end

            //----------------------------------------------------
            // Unknown opcode
            //----------------------------------------------------
            if ((opcode != 7'b0110011) &&
                (opcode != 7'b0010011) &&
                (opcode != 7'b0000011) &&
                (opcode != 7'b0100011) &&
                (opcode != 7'b1100011) &&
                (opcode != 7'b0110111) &&
                (opcode != 7'b0010111) &&
                (opcode != 7'b1101111) &&
                (opcode != 7'b1100111) &&
                (opcode != 7'b0001111) &&
                (opcode != 7'b1110011)) begin

                assert #0 (
                    illegal_inst &&
                    !rf_en &&
                    !rd_en &&
                    !wr_en &&
                    !br_take &&
                    !csr_rd &&
                    !csr_wr
                )
                else $error(
                    "[ASSERT][CONTROLLER] Unknown opcode not safely rejected"
                );
            end
        end
    end

endmodule
