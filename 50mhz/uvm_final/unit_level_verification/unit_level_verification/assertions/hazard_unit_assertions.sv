`timescale 1ns/1fs

module hazard_unit_assertions (
    input logic [4:0]  rs1_DE,
    input logic [4:0]  rs2_DE,
    input logic [4:0]  rd_MW,
    input logic        rf_en_MW,
    input logic        load_valid_WB,
    input logic        forward_a,
    input logic        forward_b,

    input logic [31:0] inst_IF,
    input logic [4:0]  rd_DE,
    input logic [1:0]  wb_sel_DE,
    input logic        br_taken,
    input logic        stall_IF,
    input logic        flush_DE
);

    logic expected_forward_a;
    logic expected_forward_b;

    logic expected_uses_rs1;
    logic expected_uses_rs2;

    logic expected_stall;
    logic expected_flush;

    logic [6:0] opcode_IF;
    logic [2:0] funct3_IF;

    always_comb begin
        opcode_IF = inst_IF[6:0];
        funct3_IF = inst_IF[14:12];

        //--------------------------------------------------------
        // Independent forwarding reference model
        //--------------------------------------------------------
        expected_forward_a =
            rf_en_MW &&
            (rs1_DE == rd_MW) &&
            (rs1_DE != 5'd0);

        expected_forward_b =
            rf_en_MW &&
            (rs2_DE == rd_MW) &&
            (rs2_DE != 5'd0);

        //--------------------------------------------------------
        // Independent source-use decoder
        //--------------------------------------------------------
        expected_uses_rs1 = 1'b0;
        expected_uses_rs2 = 1'b0;

        case (opcode_IF)

            7'b0110011: begin
                expected_uses_rs1 = 1'b1; // OP
                expected_uses_rs2 = 1'b1;
            end

            7'b0010011: begin
                expected_uses_rs1 = 1'b1; // OP-IMM
            end

            7'b0000011: begin
                expected_uses_rs1 = 1'b1; // LOAD
            end

            7'b0100011: begin
                expected_uses_rs1 = 1'b1; // STORE
                expected_uses_rs2 = 1'b1;
            end

            7'b1100011: begin
                expected_uses_rs1 = 1'b1; // BRANCH
                expected_uses_rs2 = 1'b1;
            end

            7'b1100111: begin
                expected_uses_rs1 = 1'b1; // JALR
            end

            7'b1110011: begin
                case (funct3_IF)
                    3'b001,
                    3'b010,
                    3'b011:
                        expected_uses_rs1 = 1'b1;

                    default:
                        expected_uses_rs1 = 1'b0;
                endcase
            end

            default: begin
                expected_uses_rs1 = 1'b0;
                expected_uses_rs2 = 1'b0;
            end
        endcase

        //--------------------------------------------------------
        // Independent load-use hazard reference
        //--------------------------------------------------------
        expected_stall = 1'b0;

        if ((wb_sel_DE == 2'b10) && (rd_DE != 5'd0)) begin
            if ((expected_uses_rs1 &&
                 (inst_IF[19:15] == rd_DE)) ||
                (expected_uses_rs2 &&
                 (inst_IF[24:20] == rd_DE))) begin

                expected_stall = 1'b1;
            end
        end

        expected_flush = expected_stall | br_taken;

        //--------------------------------------------------------
        // Ignore time-zero X/Z startup values
        //--------------------------------------------------------
        if (!$isunknown({
            rs1_DE,
            rs2_DE,
            rd_MW,
            rf_en_MW,
            load_valid_WB,
            inst_IF,
            rd_DE,
            wb_sel_DE,
            br_taken,
            forward_a,
            forward_b,
            stall_IF,
            flush_DE
        })) begin

            //----------------------------------------------------
            // Forwarding checks
            //----------------------------------------------------
            a_forward_a_correct:
                assert #0 (forward_a == expected_forward_a)
                else $error(
                    "[ASSERT][HAZARD] forward_a mismatch: expected=%b actual=%b rs1_DE=x%0d rd_MW=x%0d rf_en_MW=%b",
                    expected_forward_a,
                    forward_a,
                    rs1_DE,
                    rd_MW,
                    rf_en_MW
                );

            a_forward_b_correct:
                assert #0 (forward_b == expected_forward_b)
                else $error(
                    "[ASSERT][HAZARD] forward_b mismatch: expected=%b actual=%b rs2_DE=x%0d rd_MW=x%0d rf_en_MW=%b",
                    expected_forward_b,
                    forward_b,
                    rs2_DE,
                    rd_MW,
                    rf_en_MW
                );

            //----------------------------------------------------
            // x0 must never produce forwarding
            //----------------------------------------------------
            a_no_forward_a_x0:
                assert #0 ((rs1_DE != 5'd0) || !forward_a)
                else $error(
                    "[ASSERT][HAZARD] forward_a asserted for x0"
                );

            a_no_forward_b_x0:
                assert #0 ((rs2_DE != 5'd0) || !forward_b)
                else $error(
                    "[ASSERT][HAZARD] forward_b asserted for x0"
                );

            //----------------------------------------------------
            // Stall and flush checks
            //----------------------------------------------------
            a_stall_correct:
                assert #0 (stall_IF == expected_stall)
                else $error(
                    "[ASSERT][HAZARD] stall mismatch: expected=%b actual=%b inst=%08h rd_DE=x%0d wb_sel_DE=%b",
                    expected_stall,
                    stall_IF,
                    inst_IF,
                    rd_DE,
                    wb_sel_DE
                );

            a_flush_correct:
                assert #0 (flush_DE == expected_flush)
                else $error(
                    "[ASSERT][HAZARD] flush mismatch: expected=%b actual=%b stall=%b br_taken=%b",
                    expected_flush,
                    flush_DE,
                    stall_IF,
                    br_taken
                );

            //----------------------------------------------------
            // Direct architectural-control invariants
            //----------------------------------------------------
            a_branch_requires_flush:
                assert #0 (!br_taken || flush_DE)
                else $error(
                    "[ASSERT][HAZARD] Branch taken without DE flush"
                );

            a_stall_requires_flush:
                assert #0 (!stall_IF || flush_DE)
                else $error(
                    "[ASSERT][HAZARD] Stall asserted without DE flush"
                );

            a_nonload_never_stalls:
                assert #0 ((wb_sel_DE == 2'b10) || !stall_IF)
                else $error(
                    "[ASSERT][HAZARD] Non-load instruction caused stall"
                );

            a_load_rd_x0_never_stalls:
                assert #0 (!((wb_sel_DE == 2'b10) &&
                         (rd_DE == 5'd0)) ||
                       !stall_IF)
                else $error(
                    "[ASSERT][HAZARD] Load to x0 caused stall"
                );

            /*
             * load_valid_WB is intentionally not part of the current
             * forwarding or stall equations. Its value is still
             * exercised by the existing unit testbench.
             */
        end
    end

endmodule
