
`timescale 1ns/1fs
`include "inst_dec.v"
module inst_dec_tb;

    // ------------------------------------------------
    // 1. Testbench signals
    // ------------------------------------------------

    reg  [31:0] inst;

    wire [4:0] rs1;
    wire [4:0] rs2;
    wire [4:0] rd;

    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;

    reg [4:0] expected_rs1;
    reg [4:0] expected_rs2;
    reg [4:0] expected_rd;

    reg [6:0] expected_opcode;
    reg [2:0] expected_funct3;
    reg [6:0] expected_funct7;

    integer test_count;
    integer pass_count;
    integer fail_count;
    integer i;

    reg [31:0] random_inst;

    // ------------------------------------------------
    // 2. DUT instantiation
    // ------------------------------------------------

    inst_dec dut (
        .inst   (inst),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .opcode (opcode),
        .funct3 (funct3),
        .funct7 (funct7)
    );

    // ------------------------------------------------
    // 3. FSDB waveform generation
    // ------------------------------------------------

    initial begin
        $fsdbDumpfile("inst_dec.fsdb");
        $fsdbDumpvars(0, inst_dec_tb, "+all");
        //$fsdbDumpMDA();
    end

    // ------------------------------------------------
    // 4. Self-checking task
    // ------------------------------------------------

    task check_decoder;
        input [31:0] test_inst;

        input [200*8:1] test_name;

        begin

            inst = test_inst;

            // Calculate expected field values
            expected_rs1    = test_inst[19:15];
            expected_rs2    = test_inst[24:20];
            expected_rd     = test_inst[11:7];
            expected_opcode = test_inst[6:0];
            expected_funct3 = test_inst[14:12];
            expected_funct7 = test_inst[31:25];

            // Allow combinational logic to settle
            #1;

            test_count = test_count + 1;

            if ((rs1    === expected_rs1)    &&
                (rs2    === expected_rs2)    &&
                (rd     === expected_rd)     &&
                (opcode === expected_opcode) &&
                (funct3 === expected_funct3) &&
                (funct7 === expected_funct7)) begin

                pass_count = pass_count + 1;

                $display(
                    "PASS: %0s | INST=%h | RS1=%h | RS2=%h | RD=%h | OPCODE=%h | FUNCT3=%h | FUNCT7=%h",
                    test_name, inst, rs1, rs2, rd,
                    opcode, funct3, funct7
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "FAIL: %0s | INST=%h",
                    test_name, inst
                );

                $display(
                    "EXPECTED: RS1=%h RS2=%h RD=%h OPCODE=%h FUNCT3=%h FUNCT7=%h",
                    expected_rs1, expected_rs2, expected_rd,
                    expected_opcode, expected_funct3, expected_funct7
                );

                $display(
                    "ACTUAL:   RS1=%h RS2=%h RD=%h OPCODE=%h FUNCT3=%h FUNCT7=%h",
                    rs1, rs2, rd, opcode, funct3, funct7
                );

            end

        end
    endtask

    // ------------------------------------------------
    // 5. Main test sequence
    // ------------------------------------------------

    initial begin

        test_count = 0;
        pass_count = 0;
        fail_count = 0;

        inst = 32'b0;

        $display("--------------------------------------------");
        $display("     RISC-V INSTRUCTION DECODER VERIFICATION");
        $display("--------------------------------------------");

        // ============================================
        // TEST 1: ALL ZERO INSTRUCTION
        // ============================================

        $display("\n--- ZERO INSTRUCTION TEST ---");

        check_decoder(32'h00000000, "All zero instruction");

        // ============================================
        // TEST 2: ALL ONE INSTRUCTION
        // ============================================

        $display("\n--- ALL ONE TEST ---");

        check_decoder(32'hFFFFFFFF, "All one instruction");

        // ============================================
        // TEST 3: FIELD BOUNDARY TESTS
        // ============================================

        $display("\n--- FIELD BOUNDARY TESTS ---");

        check_decoder(32'h00000080, "RD field test");

        check_decoder(32'h00001000, "FUNCT3 field test");

        check_decoder(32'h00008000, "RS1 field test");

        check_decoder(32'h00100000, "RS2 field test");

        check_decoder(32'h02000000, "FUNCT7 field test");

        check_decoder(32'h0000007F, "OPCODE field test");

        // ============================================
        // TEST 4: DISTINCT FIELD PATTERNS
        // ============================================

        $display("\n--- DISTINCT FIELD PATTERN TESTS ---");

        check_decoder(32'hFFFFFFFF, "All fields maximum");

        check_decoder(32'h00000000, "All fields minimum");

        check_decoder(32'hA5A5A5A5, "Alternating pattern A");

        check_decoder(32'h5A5A5A5A, "Alternating pattern B");

        // ============================================
        // TEST 5: RANDOM INSTRUCTION TESTS
        // ============================================

        $display("\n--- RANDOM INSTRUCTION TESTS ---");

        for (i = 0; i < 1000; i = i + 1) begin

            random_inst = $urandom;

            check_decoder(random_inst, "Random instruction");

        end

        // ============================================
        // 6. FINAL VERIFICATION SUMMARY
        // ============================================

        $display("\n============================================");
        $display("       INSTRUCTION DECODER TEST SUMMARY");
        $display("============================================");

        $display("Total Tests : %0d", test_count);
        $display("Passed      : %0d", pass_count);
        $display("Failed      : %0d", fail_count);

        if (fail_count == 0)
            $display("RESULT: ALL DECODER TESTS PASSED");
        else
            $display("RESULT: DECODER VERIFICATION FAILED");

        $display("============================================");

        $finish;

    end

endmodule

