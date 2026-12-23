`timescale 1ns/1fs

module tb_inst_dec;

    reg  [31:0] inst;

    wire [4:0] rs1;
    wire [4:0] rs2;
    wire [4:0] rd;
    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;

    reg [31:0] random_inst;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    inst_dec dut (
        .inst   (inst),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .opcode (opcode),
        .funct3 (funct3),
        .funct7 (funct7)
    );

    //------------------------------------------------------------
    // Check decoder outputs
    //------------------------------------------------------------
    task check_decode;

        input [31:0] instruction;
        input [8*32-1:0] test_name;

        begin
            inst = instruction;
            #1;

            test_count = test_count + 1;

            /*
             * Case equality is used so that X or Z on any DUT
             * output is treated as a test failure.
             */
            if ((opcode === instruction[6:0])   &&
                (rd     === instruction[11:7])  &&
                (funct3 === instruction[14:12]) &&
                (rs1    === instruction[19:15]) &&
                (rs2    === instruction[24:20]) &&
                (funct7 === instruction[31:25])) begin

                pass_count = pass_count + 1;

                /*
                 * Print all directed tests, but avoid printing
                 * all 10,000 successful random tests.
                 */
                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-16s inst=%08h opcode=%02h rd=%0d funct3=%0d rs1=%0d rs2=%0d funct7=%02h",
                        test_name,
                        instruction,
                        opcode,
                        rd,
                        funct3,
                        rs1,
                        rs2,
                        funct7
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-16s Instruction=%08h Test=%0d",
                    test_name,
                    instruction,
                    test_count
                );

                $display(
                    "       Expected: opcode=%02h rd=%0d funct3=%0d rs1=%0d rs2=%0d funct7=%02h",
                    instruction[6:0],
                    instruction[11:7],
                    instruction[14:12],
                    instruction[19:15],
                    instruction[24:20],
                    instruction[31:25]
                );

                $display(
                    "       Received: opcode=%02h rd=%0d funct3=%0d rs1=%0d rs2=%0d funct7=%02h",
                    opcode,
                    rd,
                    funct3,
                    rs1,
                    rs2,
                    funct7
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
        random_count   = 10000;

        /*
         * There are 47 directed tests below.
         * This value is used only to control PASS printing.
         */
        directed_count = 47;

        seed = 1;

        if ($value$plusargs("SEED=%d", seed))
            $display("Using command-line random seed: %0d", seed);
        else
            $display("Using default random seed: %0d", seed);

        $display("============================================================");
        $display(" RV32I INSTRUCTION DECODER UNIT VERIFICATION");
        $display("============================================================");

        //========================================================
        // R-Type Instructions
        //========================================================
        check_decode(32'h003100B3, "ADD");
        check_decode(32'h403100B3, "SUB");
        check_decode(32'h003110B3, "SLL");
        check_decode(32'h003120B3, "SLT");
        check_decode(32'h003130B3, "SLTU");
        check_decode(32'h003140B3, "XOR");
        check_decode(32'h003150B3, "SRL");
        check_decode(32'h403150B3, "SRA");
        check_decode(32'h003160B3, "OR");
        check_decode(32'h003170B3, "AND");

        //========================================================
        // I-Type ALU Instructions
        //========================================================
        check_decode(32'h00110093, "ADDI");
        check_decode(32'h00111093, "SLLI");
        check_decode(32'h00112093, "SLTI");
        check_decode(32'h00113093, "SLTIU");
        check_decode(32'h00114093, "XORI");
        check_decode(32'h00115093, "SRLI");
        check_decode(32'h40115093, "SRAI");
        check_decode(32'h00116093, "ORI");
        check_decode(32'h00117093, "ANDI");

        //========================================================
        // Load Instructions
        //========================================================
        check_decode(32'h00110083, "LB");
        check_decode(32'h00111083, "LH");
        check_decode(32'h00112083, "LW");
        check_decode(32'h00114083, "LBU");
        check_decode(32'h00115083, "LHU");

        //========================================================
        // Store Instructions
        //========================================================
        check_decode(32'h001100A3, "SB");
        check_decode(32'h001110A3, "SH");
        check_decode(32'h001120A3, "SW");

        //========================================================
        // Branch Instructions
        //========================================================
        check_decode(32'h00208063, "BEQ");
        check_decode(32'h00209063, "BNE");
        check_decode(32'h0020C063, "BLT");
        check_decode(32'h0020D063, "BGE");
        check_decode(32'h0020E063, "BLTU");
        check_decode(32'h0020F063, "BGEU");

        //========================================================
        // U-Type Instructions
        //========================================================
        check_decode(32'h123450B7, "LUI");
        check_decode(32'h12345117, "AUIPC");

        //========================================================
        // Jump Instructions
        //========================================================
        check_decode(32'h008000EF, "JAL");
        check_decode(32'h004100E7, "JALR");

        //========================================================
        // CSR Instructions
        //========================================================
        check_decode(32'h300110F3, "CSRRW");
        check_decode(32'h305120F3, "CSRRS");
        check_decode(32'h341130F3, "CSRRC");

        //========================================================
        // SYSTEM Instructions
        //========================================================
        check_decode(32'h00000073, "ECALL");
        check_decode(32'h00100073, "EBREAK");
        check_decode(32'h30200073, "MRET");

        //========================================================
        // Edge-pattern tests
        //========================================================
        check_decode(32'h00000000, "ALL_ZERO");
        check_decode(32'hFFFFFFFF, "ALL_ONE");
        check_decode(32'hAAAAAAAA, "ALT_AAAA");
        check_decode(32'h55555555, "ALT_5555");

        //========================================================
        // Random extraction tests
        //========================================================
        $display("------------------------------------------------------------");
        $display("Starting %0d random decoder tests", random_count);
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin
            random_inst = $random(seed);
            check_decode(random_inst, "RANDOM");
        end

        //========================================================
        // Test summary
        //========================================================
        $display("============================================================");
        $display(" RV32I INSTRUCTION DECODER TEST SUMMARY");
        $display("============================================================");
        $display("Directed tests : %0d", directed_count);
        $display("Random tests   : %0d", random_count);
        $display("Total tests    : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);
        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count) &&
            (test_count == directed_count + random_count)) begin

            $display("[PASS] INST_DEC UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] INST_DEC UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
