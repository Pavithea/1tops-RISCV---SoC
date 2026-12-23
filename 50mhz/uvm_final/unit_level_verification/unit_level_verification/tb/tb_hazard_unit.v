`timescale 1ns/1fs

module tb_hazard_unit;

    reg  [4:0]  rs1_DE;
    reg  [4:0]  rs2_DE;
    reg  [4:0]  rd_MW;
    reg         rf_en_MW;
    reg         load_valid_WB;
    wire        forward_a;
    wire        forward_b;

    reg  [31:0] inst_IF;
    reg  [4:0]  rd_DE;
    reg  [1:0]  wb_sel_DE;
    reg         br_taken;
    wire        stall_IF;
    wire        flush_DE;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;
    integer i;
    integer seed;
    integer initial_seed;

    reg [3:0] actual_vec;
    reg [3:0] expected_vec;

    hazard_unit dut (
        .rs1_DE(rs1_DE),
        .rs2_DE(rs2_DE),
        .rd_MW(rd_MW),
        .rf_en_MW(rf_en_MW),
        .load_valid_WB(load_valid_WB),
        .forward_a(forward_a),
        .forward_b(forward_b),
        .inst_IF(inst_IF),
        .rd_DE(rd_DE),
        .wb_sel_DE(wb_sel_DE),
        .br_taken(br_taken),
        .stall_IF(stall_IF),
        .flush_DE(flush_DE)
    );

    function [31:0] make_inst;
        input [6:0] opcode;
        input [2:0] funct3;
        input [4:0] rs1;
        input [4:0] rs2;
        begin
            make_inst = 32'h00000013;
            make_inst[6:0]   = opcode;
            make_inst[14:12] = funct3;
            make_inst[19:15] = rs1;
            make_inst[24:20] = rs2;
        end
    endfunction

    function ref_uses_rs1;
        input [31:0] insn;
        begin
            case (insn[6:0])
                7'b0110011,
                7'b0010011,
                7'b0000011,
                7'b0100011,
                7'b1100011,
                7'b1100111: ref_uses_rs1 = 1'b1;

                7'b1110011:
                    ref_uses_rs1 =
                        (insn[14:12] == 3'b001) ||
                        (insn[14:12] == 3'b010) ||
                        (insn[14:12] == 3'b011);

                default: ref_uses_rs1 = 1'b0;
            endcase
        end
    endfunction

    function ref_uses_rs2;
        input [31:0] insn;
        begin
            case (insn[6:0])
                7'b0110011,
                7'b0100011,
                7'b1100011: ref_uses_rs2 = 1'b1;
                default:    ref_uses_rs2 = 1'b0;
            endcase
        end
    endfunction

    function [3:0] reference_hazard;
        input [4:0]  f_rs1_DE;
        input [4:0]  f_rs2_DE;
        input [4:0]  f_rd_MW;
        input        f_rf_en_MW;
        input [31:0] f_inst_IF;
        input [4:0]  f_rd_DE;
        input [1:0]  f_wb_sel_DE;
        input        f_br_taken;

        reg f_forward_a;
        reg f_forward_b;
        reg f_stall;
        reg f_flush;
        begin
            f_forward_a =
                f_rf_en_MW &&
                (f_rs1_DE == f_rd_MW) &&
                (f_rs1_DE != 5'd0);

            f_forward_b =
                f_rf_en_MW &&
                (f_rs2_DE == f_rd_MW) &&
                (f_rs2_DE != 5'd0);

            f_stall = 1'b0;
            if ((f_wb_sel_DE == 2'b10) && (f_rd_DE != 5'd0)) begin
                if ((ref_uses_rs1(f_inst_IF) &&
                     (f_inst_IF[19:15] == f_rd_DE)) ||
                    (ref_uses_rs2(f_inst_IF) &&
                     (f_inst_IF[24:20] == f_rd_DE)))
                    f_stall = 1'b1;
            end

            f_flush = f_stall | f_br_taken;
            reference_hazard = {
                f_forward_a,
                f_forward_b,
                f_stall,
                f_flush
            };
        end
    endfunction

    task check_hazard;
        input [4:0]  t_rs1_DE;
        input [4:0]  t_rs2_DE;
        input [4:0]  t_rd_MW;
        input        t_rf_en_MW;
        input        t_load_valid_WB;
        input [31:0] t_inst_IF;
        input [4:0]  t_rd_DE;
        input [1:0]  t_wb_sel_DE;
        input        t_br_taken;
        input [8*40-1:0] test_name;
        begin
            rs1_DE        = t_rs1_DE;
            rs2_DE        = t_rs2_DE;
            rd_MW         = t_rd_MW;
            rf_en_MW      = t_rf_en_MW;
            load_valid_WB = t_load_valid_WB;
            inst_IF       = t_inst_IF;
            rd_DE         = t_rd_DE;
            wb_sel_DE     = t_wb_sel_DE;
            br_taken      = t_br_taken;
            #1;

            expected_vec = reference_hazard(
                t_rs1_DE, t_rs2_DE, t_rd_MW, t_rf_en_MW,
                t_inst_IF, t_rd_DE, t_wb_sel_DE, t_br_taken
            );

            actual_vec = {forward_a, forward_b, stall_IF, flush_DE};
            test_count = test_count + 1;

            if (actual_vec === expected_vec) begin
                pass_count = pass_count + 1;
                if (test_count <= directed_count)
                    $display("[PASS] %-28s expected=%b actual=%b",
                             test_name, expected_vec, actual_vec);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %-28s test=%0d", test_name, test_count);
                $display("       expected={fa,fb,stall,flush}=%b actual=%b",
                         expected_vec, actual_vec);
                $display("       rs1_DE=%0d rs2_DE=%0d rd_MW=%0d rf_en_MW=%b",
                         t_rs1_DE, t_rs2_DE, t_rd_MW, t_rf_en_MW);
                $display("       inst=%08h rd_DE=%0d wb_sel_DE=%b br_taken=%b load_valid_WB=%b",
                         t_inst_IF, t_rd_DE, t_wb_sel_DE,
                         t_br_taken, t_load_valid_WB);
            end
        end
    endtask

    initial begin
        rs1_DE=0; rs2_DE=0; rd_MW=0; rf_en_MW=0;
        load_valid_WB=0; inst_IF=32'h00000013;
        rd_DE=0; wb_sel_DE=0; br_taken=0;

        pass_count=0;
        fail_count=0;
        test_count=0;
        directed_count=36;
        random_count=100000;

        initial_seed=1;
        if ($value$plusargs("SEED=%d", initial_seed));
        seed=initial_seed;

        $display("============================================================");
        $display(" RV32I HAZARD UNIT VERIFICATION");
        $display("============================================================");

        // Forwarding: 8 directed cases
        check_hazard(1,2,3,0,0,32'h13,0,0,0,"FWD_NONE_RF_DISABLED");
        check_hazard(5,2,5,1,0,32'h13,0,0,0,"FWD_A_MATCH");
        check_hazard(1,6,6,1,0,32'h13,0,0,0,"FWD_B_MATCH");
        check_hazard(7,7,7,1,0,32'h13,0,0,0,"FWD_A_B_MATCH");
        check_hazard(5,5,5,0,0,32'h13,0,0,0,"FWD_MATCH_RF_DISABLED");
        check_hazard(0,0,0,1,0,32'h13,0,0,0,"FWD_X0_BLOCKED");
        check_hazard(0,8,0,1,0,32'h13,0,0,0,"FWD_RS1_X0_BLOCKED");
        check_hazard(9,10,9,1,1,32'h13,0,0,0,"LOAD_VALID_NO_EFFECT");

        // OP uses rs1 and rs2
        check_hazard(0,0,0,0,0,make_inst(7'b0110011,0,5,6),5,2'b10,0,"OP_LOAD_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b0110011,0,5,6),6,2'b10,0,"OP_LOAD_RS2_HAZARD");

        // OP-IMM uses rs1 only
        check_hazard(0,0,0,0,0,make_inst(7'b0010011,0,7,8),7,2'b10,0,"OPIMM_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b0010011,0,7,8),8,2'b10,0,"OPIMM_FAKE_RS2_NO_STALL");

        // LOAD uses rs1 only
        check_hazard(0,0,0,0,0,make_inst(7'b0000011,2,9,10),9,2'b10,0,"LOAD_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b0000011,2,9,10),10,2'b10,0,"LOAD_FAKE_RS2_NO_STALL");

        // STORE uses rs1 and rs2
        check_hazard(0,0,0,0,0,make_inst(7'b0100011,2,11,12),11,2'b10,0,"STORE_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b0100011,2,11,12),12,2'b10,0,"STORE_RS2_HAZARD");

        // BRANCH uses rs1 and rs2
        check_hazard(0,0,0,0,0,make_inst(7'b1100011,0,13,14),13,2'b10,0,"BRANCH_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b1100011,0,13,14),14,2'b10,0,"BRANCH_RS2_HAZARD");

        // JALR uses rs1 only
        check_hazard(0,0,0,0,0,make_inst(7'b1100111,0,15,16),15,2'b10,0,"JALR_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b1100111,0,15,16),16,2'b10,0,"JALR_FAKE_RS2_NO_STALL");

        // Register CSR forms use rs1
        check_hazard(0,0,0,0,0,make_inst(7'b1110011,3'b001,17,0),17,2'b10,0,"CSRRW_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b1110011,3'b010,18,0),18,2'b10,0,"CSRRS_RS1_HAZARD");
        check_hazard(0,0,0,0,0,make_inst(7'b1110011,3'b011,19,0),19,2'b10,0,"CSRRC_RS1_HAZARD");

        // Immediate CSR forms do not use rs1 as a register
        check_hazard(0,0,0,0,0,make_inst(7'b1110011,3'b101,20,0),20,2'b10,0,"CSRRWI_NO_STALL");
        check_hazard(0,0,0,0,0,make_inst(7'b1110011,3'b110,21,0),21,2'b10,0,"CSRRSI_NO_STALL");
        check_hazard(0,0,0,0,0,make_inst(7'b1110011,3'b111,22,0),22,2'b10,0,"CSRRCI_NO_STALL");

        // SYSTEM and source-free instruction classes
        check_hazard(0,0,0,0,0,make_inst(7'b1110011,3'b000,23,24),23,2'b10,0,"SYSTEM_NO_STALL");
        check_hazard(0,0,0,0,0,make_inst(7'b0110111,0,24,24),24,2'b10,0,"LUI_NO_STALL");
        check_hazard(0,0,0,0,0,make_inst(7'b0010111,0,25,25),25,2'b10,0,"AUIPC_NO_STALL");
        check_hazard(0,0,0,0,0,make_inst(7'b1101111,0,26,26),26,2'b10,0,"JAL_NO_STALL");
        check_hazard(0,0,0,0,0,make_inst(7'b0001111,0,27,27),27,2'b10,0,"FENCE_NO_STALL");

        // Control and priority corners
        check_hazard(0,0,0,0,0,make_inst(7'b0110011,0,0,0),0,2'b10,0,"LOAD_RD_X0_NO_STALL");
        check_hazard(0,0,0,0,0,make_inst(7'b0110011,0,28,29),28,2'b01,0,"NONLOAD_NO_STALL");
        check_hazard(0,0,0,0,0,32'h00000013,0,2'b00,1,"BRANCH_FLUSH_ONLY");
        check_hazard(0,0,0,0,0,make_inst(7'b0110011,0,30,31),30,2'b10,1,"LOAD_HAZARD_AND_BRANCH");
        check_hazard(0,0,0,0,0,32'h00000013,0,2'b00,0,"NO_HAZARD_NO_FLUSH");

        $display("------------------------------------------------------------");
        $display("Starting %0d random hazard vectors", random_count);
        $display("------------------------------------------------------------");

        for (i=0; i<random_count; i=i+1) begin
            check_hazard(
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                $random(seed),
                "RANDOM"
            );
        end

        $display("============================================================");
        $display(" HAZARD UNIT TEST SUMMARY");
        $display("============================================================");
        $display("Directed tests : %0d", directed_count);
        $display("Random tests   : %0d", random_count);
        $display("Total tests    : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);
        $display("Initial seed   : %0d", initial_seed);
        $display("============================================================");

        if ((fail_count==0) &&
            (pass_count==test_count) &&
            (test_count==directed_count+random_count)) begin
            $display("[PASS] HAZARD UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end else begin
            $display("[FAIL] HAZARD UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
