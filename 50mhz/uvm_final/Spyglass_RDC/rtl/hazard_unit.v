`timescale 1ns/1fs
module hazard_unit (
    input  [4:0]  rs1_DE,
    input  [4:0]  rs2_DE,
    input  [4:0]  rd_MW,
    input         rf_en_MW,
    output reg    forward_a,
    output reg    forward_b,

    input  [31:0] inst_IF,
    input  [4:0]  rd_DE,
    input  [1:0]  wb_sel_DE,
    input         br_taken,
    output reg    stall_IF,
    output reg    flush_DE
);

    reg stall_lw;
    reg uses_rs1_IF;
    reg uses_rs2_IF;

    wire [6:0] opcode_IF;
    wire [2:0] funct3_IF;

    assign opcode_IF = inst_IF[6:0];
    assign funct3_IF = inst_IF[14:12];

    /*
     * MW-to-DE forwarding.
     *
     * Register x0 must never create a forwarding dependency.
     */
    always @(*) begin
        forward_a =
            rf_en_MW &&
            (rs1_DE == rd_MW) &&
            (rs1_DE != 5'b0);

        forward_b =
            rf_en_MW &&
            (rs2_DE == rd_MW) &&
            (rs2_DE != 5'b0);
    end

    /*
     * Identify which source-register fields are architecturally used by
     * the instruction currently in IF.
     *
     * This prevents immediate bits, destination fields, or fixed SYSTEM
     * encoding fields from being interpreted as source registers.
     */
    always @(*) begin
        uses_rs1_IF = 1'b0;
        uses_rs2_IF = 1'b0;

        case (opcode_IF)

            7'b0110011: begin
                // OP: ADD, SUB, shifts, comparisons and logical operations.
                uses_rs1_IF = 1'b1;
                uses_rs2_IF = 1'b1;
            end

            7'b0010011: begin
                // OP-IMM.
                uses_rs1_IF = 1'b1;
            end

            7'b0000011: begin
                // LOAD address base.
                uses_rs1_IF = 1'b1;
            end

            7'b0100011: begin
                // STORE address base and store data.
                uses_rs1_IF = 1'b1;
                uses_rs2_IF = 1'b1;
            end

            7'b1100011: begin
                // Conditional branches.
                uses_rs1_IF = 1'b1;
                uses_rs2_IF = 1'b1;
            end

            7'b1100111: begin
                // JALR target base.
                uses_rs1_IF = 1'b1;
            end

            7'b1110011: begin
                /*
                 * Register-source CSR operations:
                 *   CSRRW, CSRRS and CSRRC.
                 *
                 * SYSTEM funct3=000 instructions and immediate CSR forms
                 * do not consume the encoded rs1 field as a register.
                 */
                case (funct3_IF)
                    3'b001,
                    3'b010,
                    3'b011: uses_rs1_IF = 1'b1;

                    default: uses_rs1_IF = 1'b0;
                endcase
            end

            default: begin
                // LUI, AUIPC, JAL, FENCE and unsupported encodings.
                uses_rs1_IF = 1'b0;
                uses_rs2_IF = 1'b0;
            end

        endcase
    end

    /*
     * Load-use hazard detection.
     *
     * wb_sel_DE=2'b10 identifies a load in DE. Stall only when the next
     * instruction genuinely consumes that load destination.
     */
    always @(*) begin
        stall_lw = 1'b0;

        if ((wb_sel_DE == 2'b10) && (rd_DE != 5'b0)) begin
            if ((uses_rs1_IF && (inst_IF[19:15] == rd_DE)) ||
                (uses_rs2_IF && (inst_IF[24:20] == rd_DE))) begin
                stall_lw = 1'b1;
            end
        end

        stall_IF = stall_lw;
        flush_DE = stall_lw | br_taken;
    end

    /*
     * load_valid_WB is intentionally not part of this module interface.
     * This hazard detector uses wb_sel_DE and the IF instruction source
     * fields for load-use detection; WB forwarding is qualified by rf_en_MW.
     */

endmodule
