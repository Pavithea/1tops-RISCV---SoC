
`timescale 1ns/1fs
`include "br_cond.v"
module br_cond_tb;

    reg  [31:0] rdata1;
    reg  [31:0] rdata2;
    reg  [2:0]  br_type;

    wire br_taken;

    reg expected;
    integer pass_count;
    integer fail_count;
    integer total_count;
    integer i;

    reg [31:0] rand_a;
    reg [31:0] rand_b;
    reg [2:0]  rand_type;

    // DUT instantiation: exact RTL port names
    br_cond dut (
        .rdata1  (rdata1),
        .rdata2  (rdata2),
        .br_type (br_type),
        .br_taken(br_taken)
    );

    // Reference model
    task calculate_expected;
        input [31:0] a;
        input [31:0] b;
        input [2:0]  branch_type;
        begin
            case (branch_type)
                3'b000: expected = (a == b); 
                3'b001: expected = (a != b);
                3'b100: expected = ($signed(a) < $signed(b));
                3'b101: expected = ($signed(a) >= $signed(b));
                3'b110: expected = ($unsigned(a) < $unsigned(b));
                3'b111: expected = ($unsigned(a) >= $unsigned(b));
                default: expected = 1'b0;
            endcase
        end
    endtask

    // Apply inputs and check DUT output
    task check_branch;
        input [31:0] a;
        input [31:0] b;
        input [2:0]  branch_type;

        begin
            rdata1  = a;
            rdata2  = b;
            br_type = branch_type;

            #5;

            calculate_expected(a, b, branch_type);

            total_count = total_count + 1;

            if (br_taken === expected) begin
                pass_count = pass_count + 1;
                $display("PASS | TYPE=%b A=%h B=%h EXPECTED=%b ACTUAL=%b",
                         branch_type, a, b, expected, br_taken);
            end
            else begin
                fail_count = fail_count + 1;
                $display("FAIL | TYPE=%b A=%h B=%h EXPECTED=%b ACTUAL=%b",
                         branch_type, a, b, expected, br_taken);
            end
        end
    endtask

    initial begin

        // Initialize
        rdata1     = 0;
        rdata2     = 0;
        br_type    = 0;

        pass_count = 0;
        fail_count = 0;
        total_count = 0;

        $dumpfile("br_cond.vcd");
        $dumpvars(0, br_cond_tb);

        $display("-------------------------------------------");
        $display("       BRANCH CONDITION UNIT TEST");
        $display("-------------------------------------------");

        // TEST 1: Equal operands
        $display("\nTEST 1: Equal operands");

        check_branch(32'd10, 32'd10, 3'b000); // BEQ
        check_branch(32'd10, 32'd10, 3'b001); // BNE
        check_branch(32'd10, 32'd10, 3'b100); // BLT
        check_branch(32'd10, 32'd10, 3'b101); // BGE
        check_branch(32'd10, 32'd10, 3'b110); // BLTU
        check_branch(32'd10, 32'd10, 3'b111); // BGEU

        // TEST 2: Positive operands
        $display("\nTEST 2: Positive operands");

        check_branch(32'd5, 32'd10, 3'b000);
        check_branch(32'd5, 32'd10, 3'b001);
        check_branch(32'd5, 32'd10, 3'b100);
        check_branch(32'd5, 32'd10, 3'b101);
        check_branch(32'd5, 32'd10, 3'b110);
        check_branch(32'd5, 32'd10, 3'b111);

        // TEST 3: Reverse operand order
        $display("\nTEST 3: Reverse operand order");

        check_branch(32'd20, 32'd10, 3'b000);
        check_branch(32'd20, 32'd10, 3'b001);
        check_branch(32'd20, 32'd10, 3'b100);
        check_branch(32'd20, 32'd10, 3'b101);
        check_branch(32'd20, 32'd10, 3'b110);
        check_branch(32'd20, 32'd10, 3'b111);

        // TEST 4: Signed comparison with negative numbers
        $display("\nTEST 4: Signed negative operands");

        check_branch(32'hFFFFFFFF, 32'd1, 3'b100);
        check_branch(32'hFFFFFFFF, 32'd1, 3'b101);
        check_branch(32'hFFFFFFFE, 32'hFFFFFFFF, 3'b100);
        check_branch(32'hFFFFFFFE, 32'hFFFFFFFF, 3'b101);

        // TEST 5: Signed versus unsigned comparison
        $display("\nTEST 5: Signed and unsigned comparison");

        check_branch(32'hFFFFFFFF, 32'd1, 3'b100);
        check_branch(32'hFFFFFFFF, 32'd1, 3'b110);
        check_branch(32'h80000000, 32'h7FFFFFFF, 3'b100);
        check_branch(32'h80000000, 32'h7FFFFFFF, 3'b110);

        // TEST 6: Boundary values
        $display("\nTEST 6: Boundary values");

        check_branch(32'h00000000, 32'h00000000, 3'b000);
        check_branch(32'h00000000, 32'hFFFFFFFF, 3'b110);
        check_branch(32'hFFFFFFFF, 32'h00000000, 3'b111);
        check_branch(32'h80000000, 32'h7FFFFFFF, 3'b101);
        check_branch(32'h7FFFFFFF, 32'h80000000, 3'b100);

        // TEST 7: Invalid branch types
        $display("\nTEST 7: Invalid branch types");

        check_branch(32'd10, 32'd10, 3'b010);
        check_branch(32'd10, 32'd20, 3'b010);
        check_branch(32'd10, 32'd10, 3'b011);
        check_branch(32'd10, 32'd20, 3'b011);

        // TEST 8: Random testing
        $display("\nTEST 8: Random testing");

        for (i = 0; i < 1000; i = i + 1) begin

            rand_a    = $urandom;
            rand_b    = $urandom;
            rand_type = $urandom_range(0,7);

            check_branch(rand_a, rand_b, rand_type);

        end

        // Final report
        $display("\n-------------------------------------------");
        $display("       BRANCH UNIT TEST SUMMARY");
        $display("-------------------------------------------");

        $display("TOTAL TESTS : %0d", total_count);
        $display("PASSED      : %0d", pass_count);
        $display("FAILED      : %0d", fail_count);

        if (fail_count == 0)
            $display("*** BRANCH UNIT TEST PASSED ***");
        else
            $display("*** BRANCH UNIT TEST FAILED ***");

        $display("-------------------------------------------");

        #10;
        $finish;

    end

endmodule

