`timescale 1ns/1ps

module tb_alu;

    // Input signals
    reg [3:0]  aluop;
    reg [31:0] opr_a;
    reg [31:0] opr_b;

    // Output signal
    wire [31:0] opr_res;

    // Expected output
    reg [31:0] expected;

    // Verification counters
    integer total_count;
    integer pass_count;
    integer fail_count;

    integer op_count [0:15];
    integer op_fail  [0:15];

    integer i, j, k;
    integer fd;

    // Directed test input array
    reg [31:0] values [0:63];

    // DUT Instantiation
    alu dut (
        .aluop   (aluop),
        .opr_a   (opr_a),
        .opr_b   (opr_b),
        .opr_res (opr_res)
    );

    // Self-checking task
    task check_alu;

        input [3:0] op;
        input [31:0] a;
        input [31:0] b;

        begin

            aluop = op;
            opr_a = a;
            opr_b = b;

            #10;

            // Reference model
            case (op)

                // ADD
                4'b0000: expected = a + b;

                // SUB
                4'b0001: expected = a - b;

                // SLL
                4'b0010: expected = a << b[4:0];

                // SLT
                4'b0011: expected =
                         ($signed(a) < $signed(b))
                         ? 32'd1 : 32'd0;

                // SLTU
                4'b0100: expected =
                         (a < b) ? 32'd1 : 32'd0;

                // XOR
                4'b0101: expected = a ^ b;

                // SRL
                4'b0110: expected = a >> b[4:0];

                // SRA
                4'b0111: expected =
                         $signed(a) >>> b[4:0];

                // OR
                4'b1000: expected = a | b;

                // AND
                4'b1001: expected = a & b;

                // LUI
                4'b1010: expected = b;

                // Unsupported opcodes
                default: expected = 32'h00000000;

            endcase

            total_count = total_count + 1;
            op_count[op] = op_count[op] + 1;

            // Compare actual and expected outputs
            if (opr_res !== expected)
            begin

                fail_count = fail_count + 1;
                op_fail[op] = op_fail[op] + 1;

                $display(
                    "FAIL | OP=%b A=%h B=%h EXP=%h ACT=%h",
                    op, a, b, expected, opr_res
                );

                $fdisplay(fd,
                    "FAIL | OP=%b A=%h B=%h EXP=%h ACT=%h",
                    op, a, b, expected, opr_res
                );

            end

            else
            begin

                pass_count = pass_count + 1;

            end

        end

    endtask

    // Main verification sequence
    initial
    begin

        // Counter initialization
        total_count = 0;
        pass_count  = 0;
        fail_count  = 0;

        aluop = 4'b0000;
        opr_a = 32'b0;
        opr_b = 32'b0;

        // Result file generation
        fd = $fopen("alu_result.txt", "w");

        if (fd == 0)
        begin
            $display("ERROR: Unable to open result file");
            $finish;
        end

        // Initialize opcode counters
        for (i = 0; i < 16; i = i + 1)
        begin
            op_count[i] = 0;
            op_fail[i]  = 0;
        end

        $display("==========================================");
        $display("          ALU VERIFICATION STARTED        ");
        $display("==========================================");

        // Basic input values
        values[0]  = 32'h00000000;
        values[1]  = 32'h00000001;
        values[2]  = 32'h00000002;
        values[3]  = 32'h00000003;
        values[4]  = 32'h00000004;
        values[5]  = 32'h00000005;
        values[6]  = 32'h0000000A;
        values[7]  = 32'h0000000F;

        // Signed and unsigned boundary values
        values[8]  = 32'hFFFFFFFF;
        values[9]  = 32'hFFFFFFFE;
        values[10] = 32'hFFFFFFFD;
        values[11] = 32'h7FFFFFFF;
        values[12] = 32'h7FFFFFFE;
        values[13] = 32'h80000000;
        values[14] = 32'h80000001;
        values[15] = 32'h80000002;

        // Alternating bit patterns
        values[16] = 32'hAAAAAAAA;
        values[17] = 32'h55555555;
        values[18] = 32'hCCCCCCCC;
        values[19] = 32'h33333333;
        values[20] = 32'hF0F0F0F0;
        values[21] = 32'h0F0F0F0F;
        values[22] = 32'hFF00FF00;
        values[23] = 32'h00FF00FF;

        // Carry propagation and borrow testing
        values[24] = 32'h000000FF;
        values[25] = 32'h00000100;
        values[26] = 32'h00000FFF;
        values[27] = 32'h00001000;
        values[28] = 32'h0000FFFF;
        values[29] = 32'h00010000;
        values[30] = 32'h000FFFFF;
        values[31] = 32'h00100000;
        values[32] = 32'h00FFFFFF;
        values[33] = 32'h01000000;
        values[34] = 32'h0FFFFFFF;
        values[35] = 32'h10000000;

        // Shift operation boundary values
        values[36] = 32'h00000007;
        values[37] = 32'h00000008;
        values[38] = 32'h00000010;
        values[39] = 32'h0000001E;
        values[40] = 32'h0000001F;
        values[41] = 32'h00000020;
        values[42] = 32'h00000021;
        values[43] = 32'h0000003F;
        values[44] = 32'h00000040;
        values[45] = 32'h0000007F;

        // Single-bit patterns
        values[46] = 32'h00000080;
        values[47] = 32'h00000800;
        values[48] = 32'h00008000;
        values[49] = 32'h00080000;
        values[50] = 32'h00800000;
        values[51] = 32'h08000000;
        values[52] = 32'h20000000;
        values[53] = 32'h40000000;

        // Mixed bit patterns
        values[54] = 32'h12345678;
        values[55] = 32'h87654321;
        values[56] = 32'hABCDEF01;
        values[57] = 32'hFEDCBA98;
        values[58] = 32'hDEADBEEF;
        values[59] = 32'hCAFEBABE;
        values[60] = 32'hA5A5A5A5;
        values[61] = 32'h5A5A5A5A;
        values[62] = 32'hFFFF0000;
        values[63] = 32'hFFFF0001;

        // ==========================================
        // TEST 1: Directed and corner case testing
        // Total = 16 x 64 x 64 = 65536
        // ==========================================

        $display("Running directed and corner case tests...");

        for (i = 0; i < 16; i = i + 1)
        begin
            for (j = 0; j < 64; j = j + 1)
            begin
                for (k = 0; k < 64; k = k + 1)
                begin

                    check_alu(i[3:0], values[j], values[k]);

                end
            end
        end

        $display("Directed testing completed.");

        // ==========================================
        // TEST 2: All possible shift amounts
        // Total = 3 x 32 = 96
        // ==========================================

        $display("Running shift operation tests...");

        for (i = 0; i < 32; i = i + 1)
        begin

            // Logical left shift
            check_alu(4'b0010, 32'h80000001, i);

            // Logical right shift
            check_alu(4'b0110, 32'h80000001, i);

            // Arithmetic right shift
            check_alu(4'b0111, 32'h80000001, i);

        end

        $display("Shift testing completed.");

        // ==========================================
        // TEST 3: Randomized testing
        // Total = 16 x 10000 = 160000
        // ==========================================

        $display("Running randomized tests...");

        for (i = 0; i < 16; i = i + 1)
        begin

            repeat (10000)
            begin

                check_alu(i[3:0], $random, $random);

            end

        end

        $display("Randomized testing completed.");

        // ==========================================
        // Opcode-wise verification results
        // ==========================================

        $display("==========================================");
        $display("           OPCODE WISE RESULTS            ");
        $display("==========================================");

        $fdisplay(fd, "==========================================");
        $fdisplay(fd, "           OPCODE WISE RESULTS            ");
        $fdisplay(fd, "==========================================");

        for (i = 0; i < 16; i = i + 1)
        begin

            $display(
                "OP=%b | TOTAL=%0d | PASS=%0d | FAIL=%0d",
                i[3:0], op_count[i],
                op_count[i]-op_fail[i], op_fail[i]
            );

            $fdisplay(fd,
                "OP=%b | TOTAL=%0d | PASS=%0d | FAIL=%0d",
                i[3:0], op_count[i],
                op_count[i]-op_fail[i], op_fail[i]
            );

        end

        // ==========================================
        // Final verification summary
        // ==========================================

        $display("==========================================");
        $display("         ALU VERIFICATION SUMMARY         ");
        $display("==========================================");

        $display("DIRECTED TESTS   : 65536");
        $display("SHIFT TESTS      : 96");
        $display("RANDOM TESTS     : 160000");
        $display("TOTAL TEST CASES : %0d", total_count);
        $display("PASSED           : %0d", pass_count);
        $display("FAILED           : %0d", fail_count);

        $display("PASS PERCENTAGE  : %0.2f%%",
                 (pass_count * 100.0) / total_count);

        $fdisplay(fd, "==========================================");
        $fdisplay(fd, "         ALU VERIFICATION SUMMARY         ");
        $fdisplay(fd, "==========================================");

        $fdisplay(fd, "DIRECTED TESTS   : 65536");
        $fdisplay(fd, "SHIFT TESTS      : 96");
        $fdisplay(fd, "RANDOM TESTS     : 160000");
        $fdisplay(fd, "TOTAL TEST CASES : %0d", total_count);
        $fdisplay(fd, "PASSED           : %0d", pass_count);
        $fdisplay(fd, "FAILED           : %0d", fail_count);

        $fdisplay(fd, "PASS PERCENTAGE  : %0.2f%%",
                  (pass_count * 100.0) / total_count);

        if ((fail_count == 0) && (total_count == 225632))
        begin

            $display("FINAL RESULT     : PASS");
            $fdisplay(fd, "FINAL RESULT     : PASS");

        end

        else
        begin

            $display("FINAL RESULT     : FAIL");
            $fdisplay(fd, "FINAL RESULT     : FAIL");

        end

        $display("==========================================");
        $fdisplay(fd, "==========================================");

        $fclose(fd);

        $finish;

    end

endmodule
