`timescale 1ns/1fs

module hazard_unit_coverage (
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
    input logic        flush_DE,

    input logic        uses_rs1_IF,
    input logic        uses_rs2_IF
);

    logic [1:0] dependency_class;

    /*
     * Dependency classification:
     *   0 = instruction in DE is not a load
     *   1 = load destination is x0
     *   2 = valid load with no consumed-source dependency
     *   3 = valid load-use dependency
     */
    always_comb begin
        if (wb_sel_DE != 2'b10)
            dependency_class = 2'd0;
        else if (rd_DE == 5'd0)
            dependency_class = 2'd1;
        else if (stall_IF)
            dependency_class = 2'd3;
        else
            dependency_class = 2'd2;
    end

    covergroup cg_hazard_unit with function sample();

        option.per_instance = 1;

        //--------------------------------------------------------
        // Instruction classes decoded by the hazard unit
        //--------------------------------------------------------
        cp_opcode: coverpoint inst_IF[6:0] {
            bins op       = {7'b0110011};
            bins op_imm   = {7'b0010011};
            bins load     = {7'b0000011};
            bins store    = {7'b0100011};
            bins branch   = {7'b1100011};
            bins jalr     = {7'b1100111};
            bins system   = {7'b1110011};
            bins lui      = {7'b0110111};
            bins auipc    = {7'b0010111};
            bins jal      = {7'b1101111};
            bins fence    = {7'b0001111};
            bins other    = default;
        }

        //--------------------------------------------------------
        // All SYSTEM funct3 encodings
        //--------------------------------------------------------
        cp_system_funct3: coverpoint inst_IF[14:12]
            iff (inst_IF[6:0] == 7'b1110011) {
            bins each_funct3[] = {[3'd0:3'd7]};
        }

        //--------------------------------------------------------
        // Architecturally consumed source-register combinations
        //--------------------------------------------------------
        cp_source_usage: coverpoint {
            uses_rs1_IF,
            uses_rs2_IF
        } {
            bins no_sources = {2'b00};
            bins rs1_only   = {2'b10};
            bins rs1_rs2    = {2'b11};

            illegal_bins rs2_only = {2'b01};
        }

        //--------------------------------------------------------
        // MW-to-DE forwarding results
        //--------------------------------------------------------
        cp_forward_result: coverpoint {
            forward_a,
            forward_b
        } {
            bins no_forward = {2'b00};
            bins forward_b  = {2'b01};
            bins forward_a  = {2'b10};
            bins forward_ab = {2'b11};
        }

        //--------------------------------------------------------
        // Load-use dependency classification
        //--------------------------------------------------------
        cp_dependency: coverpoint dependency_class {
            bins nonload          = {2'd0};
            bins load_to_x0       = {2'd1};
            bins load_no_match    = {2'd2};
            bins load_dependency  = {2'd3};
        }

        //--------------------------------------------------------
        // Stall, branch and flush relationship
        // Encoding: {stall_IF, br_taken, flush_DE}
        //--------------------------------------------------------
        cp_flush_cause: coverpoint {
            stall_IF,
            br_taken,
            flush_DE
        } {
            bins no_flush          = {3'b000};
            bins branch_flush      = {3'b011};
            bins stall_flush       = {3'b101};
            bins stall_and_branch  = {3'b111};

            illegal_bins inconsistent = {
                3'b001,
                3'b010,
                3'b100,
                3'b110
            };
        }

        //--------------------------------------------------------
        // Writeback-selection values
        //--------------------------------------------------------
        cp_wb_sel: coverpoint wb_sel_DE {
            bins each_wb_sel[] = {[2'd0:2'd3]};
        }

        //--------------------------------------------------------
        // Exercise retained load-valid interface input
        //--------------------------------------------------------
        cp_load_valid: coverpoint load_valid_WB {
            bins invalid = {1'b0};
            bins valid   = {1'b1};
        }

        //--------------------------------------------------------
        // Exercise all forwarding and load destination addresses
        //--------------------------------------------------------
        cp_rs1_DE: coverpoint rs1_DE {
            bins each_rs1[] = {[5'd0:5'd31]};
        }

        cp_rs2_DE: coverpoint rs2_DE {
            bins each_rs2[] = {[5'd0:5'd31]};
        }

        cp_rd_MW: coverpoint rd_MW iff (rf_en_MW) {
            bins each_rd_mw[] = {[5'd0:5'd31]};
        }

        cp_rd_DE: coverpoint rd_DE
            iff (wb_sel_DE == 2'b10) {
            bins each_rd_de[] = {[5'd0:5'd31]};
        }

    endgroup

    cg_hazard_unit cg_hazard_unit_i = new();

    /*
     * Sample after combinational DUT outputs settle.
     */
    always @(rs1_DE or rs2_DE or rd_MW or rf_en_MW or
             load_valid_WB or inst_IF or rd_DE or
             wb_sel_DE or br_taken) begin
        #1ps;
        cg_hazard_unit_i.sample();
    end

endmodule
