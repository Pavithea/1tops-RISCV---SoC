`timescale 1ns/1fs
`include "alu.v"
module alu_tb;

// ------------------------------------------------
// 1. Testbench signals
// ------------------------------------------------

reg  [3:0]  aluop;
reg  [31:0] opr_a;
reg  [31:0] opr_b;

wire [31:0] opr_res;

reg  [31:0] expected;

integer test_count;
integer pass_count;
integer fail_count;

// ------------------------------------------------
// 2. DUT instantiation
// ------------------------------------------------

alu dut (
.aluop   (aluop),
.opr_a   (opr_a),
.opr_b   (opr_b),
.opr_res (opr_res)
);

// ------------------------------------------------
// 3. FSDB waveform generation
// ------------------------------------------------

initial begin
$fsdbDumpfile("alu.fsdb");
$fsdbDumpvars(0, alu_tb, "+all");
end

// ------------------------------------------------
// 4. Self-checking task
// ------------------------------------------------

task check_alu;
input [3:0]     test_op;
input [31:0]    test_a;
input [31:0]    test_b;
input [31:0]    exp_result;
input [200*8:1] test_name;

begin
aluop = test_op;
opr_a = test_a;
opr_b = test_b;
expected = exp_result;

// Allow combinational logic to settle
#1;

test_count = test_count + 1;

if (opr_res === expected) begin

pass_count = pass_count + 1;

$display(
"PASS: %0s | OP=%b | A=%h | B=%h | EXPECTED=%h | ACTUAL=%h",
test_name, aluop, opr_a, opr_b, expected, opr_res
);

end
else begin

fail_count = fail_count + 1;

$display(
"FAIL: %0s | OP=%b | A=%h | B=%h | EXPECTED=%h | ACTUAL=%h",
test_name, aluop, opr_a, opr_b, expected, opr_res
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

aluop = 4'b0000;
opr_a = 32'b0;
opr_b = 32'b0;

$display("--------------------------------------------");
$display("          ALU UNIT VERIFICATION START");
$display("--------------------------------------------");

// ============================================
// ADDITION (0000)
// ============================================

$display("\n--- ADDITION TESTS ---");

check_alu(4'b0000, 32'h00000000, 32'h00000000,
32'h00000000, "ADD zero values");

check_alu(4'b0000, 32'h00000005, 32'h00000003,
32'h00000008, "ADD normal values");

check_alu(4'b0000, 32'hFFFFFFFF, 32'h00000001,
32'h00000000, "ADD overflow wraparound");

check_alu(4'b0000, 32'h7FFFFFFF, 32'h00000001,
32'h80000000, "ADD signed boundary");

// ============================================
// SUBTRACTION (0001)
// ============================================

$display("\n--- SUBTRACTION TESTS ---");

check_alu(4'b0001, 32'h00000005, 32'h00000003,
32'h00000002, "SUB normal values");

check_alu(4'b0001, 32'h00000003, 32'h00000005,
32'hFFFFFFFE, "SUB negative result");

check_alu(4'b0001, 32'h00000000, 32'h00000001,
32'hFFFFFFFF, "SUB underflow");

check_alu(4'b0001, 32'h80000000, 32'h00000001,
32'h7FFFFFFF, "SUB signed boundary");

// ============================================
// SHIFT LEFT LOGICAL (0010)
// ============================================

$display("\n--- SLL TESTS ---");

check_alu(4'b0010, 32'h00000001, 32'h00000000,
32'h00000001, "SLL shift by zero");

check_alu(4'b0010, 32'h00000001, 32'h00000001,
32'h00000002, "SLL shift by one");

check_alu(4'b0010, 32'h00000001, 32'h0000001F,
32'h80000000, "SLL shift by 31");

check_alu(4'b0010, 32'h00000001, 32'h00000021,
32'h00000002, "SLL lower five bits");

// ============================================
// SET LESS THAN SIGNED (0011)
// ============================================

$display("\n--- SLT TESTS ---");

check_alu(4'b0011, 32'hFFFFFFFF, 32'h00000001,
32'h00000001, "SLT negative less than positive");

check_alu(4'b0011, 32'h00000001, 32'hFFFFFFFF,
32'h00000000, "SLT positive greater than negative");

check_alu(4'b0011, 32'h80000000, 32'h00000000,
32'h00000001, "SLT minimum signed value");

check_alu(4'b0011, 32'h00000005, 32'h00000005,
32'h00000000, "SLT equal values");

// ============================================
// SET LESS THAN UNSIGNED (0100)
// ============================================

$display("\n--- SLTU TESTS ---");

check_alu(4'b0100, 32'hFFFFFFFF, 32'h00000001,
32'h00000000, "SLTU maximum unsigned value");

check_alu(4'b0100, 32'h00000001, 32'hFFFFFFFF,
32'h00000001, "SLTU unsigned comparison");

check_alu(4'b0100, 32'h00000000, 32'h00000001,
32'h00000001, "SLTU zero less than one");

check_alu(4'b0100, 32'h00000005, 32'h00000005,
32'h00000000, "SLTU equal values");

// ============================================
// XOR (0101)
// ============================================

$display("\n--- XOR TESTS ---");

check_alu(4'b0101, 32'hAAAAAAAA, 32'h55555555,
32'hFFFFFFFF, "XOR complementary patterns");

check_alu(4'b0101, 32'hFFFFFFFF, 32'hFFFFFFFF,
32'h00000000, "XOR same values");

check_alu(4'b0101, 32'h12345678, 32'h87654321,
32'h95511559, "XOR different patterns");

// ============================================
// SHIFT RIGHT LOGICAL (0110)
// ============================================

$display("\n--- SRL TESTS ---");

check_alu(4'b0110, 32'h80000000, 32'h00000001,
32'h40000000, "SRL shift by one");

check_alu(4'b0110, 32'h80000000, 32'h0000001F,
32'h00000001, "SRL shift by 31");

check_alu(4'b0110, 32'hFFFFFFFF, 32'h00000000,
32'hFFFFFFFF, "SRL shift by zero");

// ============================================
// SHIFT RIGHT ARITHMETIC (0111)
// ============================================

$display("\n--- SRA TESTS ---");

check_alu(4'b0111, 32'h80000000, 32'h00000001,
32'hC0000000, "SRA negative shift by one");

check_alu(4'b0111, 32'h80000000, 32'h0000001F,
32'hFFFFFFFF, "SRA negative shift by 31");

check_alu(4'b0111, 32'h7FFFFFFF, 32'h00000001,
32'h3FFFFFFF, "SRA positive shift by one");

// ============================================
// OR (1000)
// ============================================

$display("\n--- OR TESTS ---");

check_alu(4'b1000, 32'hAAAAAAAA, 32'h55555555,
32'hFFFFFFFF, "OR complementary patterns");

check_alu(4'b1000, 32'h00000000, 32'h12345678,
32'h12345678, "OR with zero");

// ============================================
// AND (1001)
// ============================================

$display("\n--- AND TESTS ---");

check_alu(4'b1001, 32'hFFFFFFFF, 32'h12345678,
32'h12345678, "AND with all ones");

check_alu(4'b1001, 32'hAAAAAAAA, 32'h55555555,
32'h00000000, "AND complementary patterns");

// ============================================
// LUI / PASS OPERAND B (1010)
// ============================================

$display("\n--- LUI TESTS ---");

check_alu(4'b1010, 32'h12345678, 32'hABCDEF12,
32'hABCDEF12, "LUI pass operand B");

check_alu(4'b1010, 32'hFFFFFFFF, 32'h00000000,
32'h00000000, "LUI pass zero");

// ============================================
// DEFAULT OPCODE
// ============================================

$display("\n--- DEFAULT OPCODE TESTS ---");

check_alu(4'b1011, 32'h12345678, 32'h87654321,
32'h00000000, "Invalid opcode");

// ============================================
// FINAL VERIFICATION SUMMARY
// ============================================

$display("\n============================================");
$display("             ALU UNIT TEST SUMMARY");
$display("============================================");

$display("Total Tests : %0d", test_count);
$display("Passed      : %0d", pass_count);
$display("Failed      : %0d", fail_count);

if (fail_count == 0)
$display("RESULT: ALL ALU TESTS PASSED");
else
$display("RESULT: ALU VERIFICATION FAILED");

$display("============================================");

$finish;

end

endmodule
