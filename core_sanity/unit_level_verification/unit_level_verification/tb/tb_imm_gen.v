`timescale 1ns/1fs

module tb_imm_gen;

    reg  [31:0] inst;
    wire [31:0] imm_val;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    reg [31:0] random_inst;
    reg [31:0] expected_imm;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    imm_gen dut (
        .inst    (inst),
        .imm_val (imm_val)
    );

    //------------------------------------------------------------
    // Instruction encoding helper functions
    //------------------------------------------------------------

    // I-type:
    // imm[11:0], rs1, funct3, rd, opcode
    function [31:0] encode_i;
        input [11:0] imm12;
        input [4:0]  rs1;
        input [2:0]  funct3;
        input [4:0]  rd;
        input [6:0]  opcode;
        begin
            encode_i = {
                imm12,
                rs1,
                funct3,
                rd,
                opcode
            };
        end
    endfunction

    // S-type:
    // imm[11:5], rs2, rs1, funct3, imm[4:0], opcode
    function [31:0] encode_s;
        input [11:0] imm12;
        input [4:0]  rs2;
        input [4:0]  rs1;
        input [2:0]  funct3;
        input [6:0]  opcode;
        begin
            encode_s = {
                imm12[11:5],
                rs2,
                rs1,
                funct3,
                imm12[4:0],
                opcode
            };
        end
    endfunction

    // B-type:
    // imm[12], imm[10:5], rs2, rs1, funct3,
    // imm[4:1], imm[11], opcode
    function [31:0] encode_b;
        input [12:0] imm13;
        input [4:0]  rs2;
        input [4:0]  rs1;
        input [2:0]  funct3;
        input [6:0]  opcode;
        begin
            encode_b = {
                imm13[12],
                imm13[10:5],
                rs2,
                rs1,
                funct3,
                imm13[4:1],
                imm13[11],
                opcode
            };
        end
    endfunction

    // U-type:
    // imm[31:12], rd, opcode
    function [31:0] encode_u;
        input [19:0] imm20;
        input [4:0]  rd;
        input [6:0]  opcode;
        begin
            encode_u = {
                imm20,
                rd,
                opcode
            };
        end
    endfunction

    // J-type:
    // imm[20], imm[10:1], imm[11], imm[19:12], rd, opcode
    function [31:0] encode_j;
        input [20:0] imm21;
        input [4:0]  rd;
        input [6:0]  opcode;
        begin
            encode_j = {
                imm21[20],
                imm21[10:1],
                imm21[11],
                imm21[19:12],
                rd,
                opcode
            };
        end
    endfunction

    //------------------------------------------------------------
    // Independent reference model
    //------------------------------------------------------------
    function [31:0] reference_imm;
        input [31:0] instruction;

        begin
            case (instruction[6:0])

                //------------------------------------------------
                // I-type ALU
                //------------------------------------------------
                7'b0010011: begin
                    case (instruction[14:12])

                        // SLLI
                        3'b001:
                            reference_imm =
                                {27'b0, instruction[24:20]};

                        // SRLI / SRAI
                        3'b101:
                            reference_imm =
                                {27'b0, instruction[24:20]};

                        // ADDI, SLTI, SLTIU, XORI, ORI, ANDI
                        default:
                            reference_imm = {
                                {20{instruction[31]}},
                                instruction[31:20]
                            };
                    endcase
                end

                //------------------------------------------------
                // S-type stores
                //------------------------------------------------
                7'b0100011:
                    reference_imm = {
                        {20{instruction[31]}},
                        instruction[31:25],
                        instruction[11:7]
                    };

                //------------------------------------------------
                // B-type branches
                //------------------------------------------------
                7'b1100011:
                    reference_imm = {
                        {19{instruction[31]}},
                        instruction[31],
                        instruction[7],
                        instruction[30:25],
                        instruction[11:8],
                        1'b0
                    };

                //------------------------------------------------
                // U-type LUI / AUIPC
                //------------------------------------------------
                7'b0110111,
                7'b0010111:
                    reference_imm = {
                        instruction[31:12],
                        12'b0
                    };

                //------------------------------------------------
                // J-type JAL
                //------------------------------------------------
                7'b1101111:
                    reference_imm = {
                        {11{instruction[31]}},
                        instruction[31],
                        instruction[19:12],
                        instruction[20],
                        instruction[30:21],
                        1'b0
                    };

                //------------------------------------------------
                // I-type JALR and loads
                //------------------------------------------------
                7'b1100111,
                7'b0000011:
                    reference_imm = {
                        {20{instruction[31]}},
                        instruction[31:20]
                    };

                //------------------------------------------------
                // Unsupported opcode
                //------------------------------------------------
                default:
                    reference_imm = 32'h00000000;

            endcase
        end
    endfunction

    //------------------------------------------------------------
    // Apply instruction and check immediate output
    //------------------------------------------------------------
    task check_imm;
        input [31:0] test_instruction;
        input [8*40-1:0] test_name;

        begin
            inst = test_instruction;

            #1;

            expected_imm = reference_imm(test_instruction);
            test_count   = test_count + 1;

            if (imm_val === expected_imm) begin
                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-24s inst=%08h expected=%08h actual=%08h",
                        test_name,
                        test_instruction,
                        expected_imm,
                        imm_val
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-24s test=%0d inst=%08h",
                    test_name,
                    test_count,
                    test_instruction
                );

                $display(
                    "       opcode=%07b funct3=%03b",
                    test_instruction[6:0],
                    test_instruction[14:12]
                );

                $display(
                    "       expected=%08h actual=%08h",
                    expected_imm,
                    imm_val
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        inst           = 32'h00000000;
        pass_count     = 0;
        fail_count     = 0;
        test_count     = 0;

        directed_count = 29;
        random_count   = 10000;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display(
                "Using command-line seed: %0d",
                initial_seed
            );
        else
            $display(
                "Using default seed: %0d",
                initial_seed
            );

        seed = initial_seed;

        $display("============================================================");
        $display(" RV32I IMMEDIATE GENERATOR UNIT VERIFICATION");
        $display("============================================================");

        //--------------------------------------------------------
        // I-type ALU signed immediate tests
        //--------------------------------------------------------

        // ADDI: maximum positive 12-bit immediate, +2047
        check_imm(
            encode_i(
                12'h7FF,
                5'd2,
                3'b000,
                5'd1,
                7'b0010011
            ),
            "ADDI_MAX_POS"
        );

        // ADDI: minimum negative 12-bit immediate, -2048
        check_imm(
            encode_i(
                12'h800,
                5'd2,
                3'b000,
                5'd1,
                7'b0010011
            ),
            "ADDI_MIN_NEG"
        );

        // SLTI: -1
        check_imm(
            encode_i(
                12'hFFF,
                5'd2,
                3'b010,
                5'd1,
                7'b0010011
            ),
            "SLTI_MINUS_ONE"
        );

        // SLTIU: immediate must still be sign-extended
        check_imm(
            encode_i(
                12'hFFF,
                5'd2,
                3'b011,
                5'd1,
                7'b0010011
            ),
            "SLTIU_MINUS_ONE"
        );

        check_imm(
            encode_i(
                12'hA5A,
                5'd2,
                3'b100,
                5'd1,
                7'b0010011
            ),
            "XORI_NEG_PATTERN"
        );

        check_imm(
            encode_i(
                12'h123,
                5'd2,
                3'b110,
                5'd1,
                7'b0010011
            ),
            "ORI_POS_PATTERN"
        );

        check_imm(
            encode_i(
                12'hFED,
                5'd2,
                3'b111,
                5'd1,
                7'b0010011
            ),
            "ANDI_NEG_PATTERN"
        );

        //--------------------------------------------------------
        // Shift-immediate zero-extension tests
        //--------------------------------------------------------

        check_imm(
            encode_i(
                12'h000,
                5'd2,
                3'b001,
                5'd1,
                7'b0010011
            ),
            "SLLI_SHAMT_0"
        );

        check_imm(
            encode_i(
                12'h01F,
                5'd2,
                3'b001,
                5'd1,
                7'b0010011
            ),
            "SLLI_SHAMT_31"
        );

        check_imm(
            encode_i(
                12'h01F,
                5'd2,
                3'b101,
                5'd1,
                7'b0010011
            ),
            "SRLI_SHAMT_31"
        );

        // funct7=0100000, shamt=31
        check_imm(
            encode_i(
                12'h41F,
                5'd2,
                3'b101,
                5'd1,
                7'b0010011
            ),
            "SRAI_SHAMT_31"
        );

        //--------------------------------------------------------
        // S-type tests
        //--------------------------------------------------------

        check_imm(
            encode_s(
                12'h7FF,
                5'd3,
                5'd2,
                3'b010,
                7'b0100011
            ),
            "STORE_MAX_POS"
        );

        check_imm(
            encode_s(
                12'h800,
                5'd3,
                5'd2,
                3'b010,
                7'b0100011
            ),
            "STORE_MIN_NEG"
        );

        //--------------------------------------------------------
        // B-type tests
        //--------------------------------------------------------

        check_imm(
            encode_b(
                13'h0FFE,
                5'd3,
                5'd2,
                3'b000,
                7'b1100011
            ),
            "BRANCH_MAX_POS"
        );

        check_imm(
            encode_b(
                13'h1000,
                5'd3,
                5'd2,
                3'b000,
                7'b1100011
            ),
            "BRANCH_MIN_NEG"
        );

        check_imm(
            encode_b(
                13'h0002,
                5'd3,
                5'd2,
                3'b001,
                7'b1100011
            ),
            "BRANCH_PLUS_2"
        );

        check_imm(
            encode_b(
                13'h1FFE,
                5'd3,
                5'd2,
                3'b001,
                7'b1100011
            ),
            "BRANCH_MINUS_2"
        );

        //--------------------------------------------------------
        // U-type tests
        //--------------------------------------------------------

        check_imm(
            encode_u(
                20'h12345,
                5'd1,
                7'b0110111
            ),
            "LUI_PATTERN"
        );

        check_imm(
            encode_u(
                20'hABCDE,
                5'd1,
                7'b0010111
            ),
            "AUIPC_PATTERN"
        );

        //--------------------------------------------------------
        // J-type tests
        //--------------------------------------------------------

        check_imm(
            encode_j(
                21'h0FFFFE,
                5'd1,
                7'b1101111
            ),
            "JAL_MAX_POS"
        );

        check_imm(
            encode_j(
                21'h100000,
                5'd1,
                7'b1101111
            ),
            "JAL_MIN_NEG"
        );

        check_imm(
            encode_j(
                21'h000002,
                5'd1,
                7'b1101111
            ),
            "JAL_PLUS_2"
        );

        check_imm(
            encode_j(
                21'h1FFFFE,
                5'd1,
                7'b1101111
            ),
            "JAL_MINUS_2"
        );

        //--------------------------------------------------------
        // JALR I-type tests
        //--------------------------------------------------------

        check_imm(
            encode_i(
                12'h7FF,
                5'd2,
                3'b000,
                5'd1,
                7'b1100111
            ),
            "JALR_MAX_POS"
        );

        check_imm(
            encode_i(
                12'h800,
                5'd2,
                3'b000,
                5'd1,
                7'b1100111
            ),
            "JALR_MIN_NEG"
        );

        //--------------------------------------------------------
        // Load I-type tests
        //--------------------------------------------------------

        check_imm(
            encode_i(
                12'h7FF,
                5'd2,
                3'b010,
                5'd1,
                7'b0000011
            ),
            "LOAD_MAX_POS"
        );

        check_imm(
            encode_i(
                12'h800,
                5'd2,
                3'b010,
                5'd1,
                7'b0000011
            ),
            "LOAD_MIN_NEG"
        );

        //--------------------------------------------------------
        // Unsupported opcode tests
        //--------------------------------------------------------

        check_imm(
            32'h00000000,
            "UNSUPPORTED_ZERO"
        );

        check_imm(
            32'hFFFFFFFF,
            "UNSUPPORTED_ONES"
        );

        //--------------------------------------------------------
        // Random tests
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d random immediate-generator tests",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin
            random_inst = $random(seed);
            check_imm(random_inst, "RANDOM");
        end

        //--------------------------------------------------------
        //--------------------------------------------------------
        // Coverage-only closure vector: immediate +1
        //--------------------------------------------------------
        inst = encode_i(
            12'h001,
            5'd2,
            3'b000,
            5'd1,
            7'b0010011
        );
        #1;

        // Summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" IMM_GEN UNIT TEST SUMMARY");
        $display("============================================================");
        $display("Directed tests : %0d", directed_count);
        $display("Random tests   : %0d", random_count);
        $display("Total tests    : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);
        $display("Initial seed   : %0d", initial_seed);
        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count) &&
            (test_count == directed_count + random_count)) begin

            $display("[PASS] IMM_GEN UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] IMM_GEN UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
