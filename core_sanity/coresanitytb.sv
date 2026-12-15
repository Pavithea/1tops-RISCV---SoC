`timescale 1ns/1ps
module tb_core_sanity;
//////////////////////////////////////////////////////////
// PARAMETERS
//////////////////////////////////////////////////////////
parameter CLK_PERIOD = 10;   // 10 ns = 100 MHz
//////////////////////////////////////////////////////////
// CLOCK / RESET
//////////////////////////////////////////////////////////
logic clk;
logic rst;
//////////////////////////////////////////////////////////
// INTERRUPTS
//////////////////////////////////////////////////////////
logic timer_irq;
logic software_irq;
logic external_irq;
//////////////////////////////////////////////////////////
// INSTRUCTION MEMORY INTERFACE
//////////////////////////////////////////////////////////
logic        imem_req;
logic [31:0] imem_addr;
logic        imem_ready;
logic [31:0] imem_rdata;
logic [31:0] imem_resp_addr;
logic        imem_error;
//////////////////////////////////////////////////////////
// DATA MEMORY INTERFACE
//////////////////////////////////////////////////////////
logic        dmem_req;
logic        dmem_wr;
logic [31:0] dmem_addr;
logic [2:0]  dmem_acc_mode;
logic [31:0] dmem_wdata;
logic        dmem_ready;
logic [31:0] dmem_rdata;
logic        dmem_error;
//////////////////////////////////////////////////////////
// DEBUG OUTPUTS
//////////////////////////////////////////////////////////    
logic [31:0] pc_debug;
logic [31:0] inst_debug;

logic        rf_we;
logic [4:0]  rf_waddr;
logic [31:0] rf_wdata;

logic        mem_we;
logic        mem_re;
logic [31:0] mem_addr;
logic [31:0] mem_wdata;
logic [31:0] mem_rdata;

logic        br_taken_dbg;
logic        trap_taken;

logic [31:0] epc_debug;

logic        timer_irq_dbg;
logic        illegal_inst_dbg;
//////////////////////////////////////////////////////////
// TESTBENCH MEMORIES
//////////////////////////////////////////////////////////

logic [31:0] instruction_mem [0:255];

// Byte-addressable data memory
// Required for SB/SH/SW and LB/LH/LW/LBU/LHU
logic [7:0] data_mem_byte [0:1023];

integer i;
integer k;
//////////////////////////////////////////////////////////
// SCOREBOARD
//////////////////////////////////////////////////////////

integer total_tests;
integer pass_count;
integer fail_count;

logic [31:0] expected_reg [0:31];
logic        check_reg    [0:31];
//////////////////////////////////////////////////////////
// DUT
//////////////////////////////////////////////////////////

processor_soc dut (

    .clk                (clk),
    .rst                (rst),

    .timer_irq          (timer_irq),
    .software_irq       (software_irq),
    .external_irq       (external_irq),

    //---------------- Instruction Memory ----------------

    .imem_req           (imem_req),
    .imem_addr          (imem_addr),
    .imem_ready         (imem_ready),
    .imem_rdata         (imem_rdata),
    .imem_resp_addr     (imem_resp_addr),
    .imem_error         (imem_error),

    //---------------- Data Memory ----------------

    .dmem_req           (dmem_req),
    .dmem_wr            (dmem_wr),
    .dmem_addr          (dmem_addr),
    .dmem_acc_mode      (dmem_acc_mode),
    .dmem_wdata         (dmem_wdata),
    .dmem_ready         (dmem_ready),
    .dmem_rdata         (dmem_rdata),
    .dmem_error         (dmem_error),

    //---------------- Debug ----------------

    .pc_debug           (pc_debug),
    .inst_debug         (inst_debug),

    .rf_we              (rf_we),
    .rf_waddr           (rf_waddr),
    .rf_wdata           (rf_wdata),

    .mem_we             (mem_we),
    .mem_re             (mem_re),
    .mem_addr           (mem_addr),
    .mem_wdata          (mem_wdata),
    .mem_rdata          (mem_rdata),

    .br_taken_dbg       (br_taken_dbg),
    .trap_taken         (trap_taken),

    .epc_debug          (epc_debug),

    .timer_irq_dbg      (timer_irq_dbg),
    .illegal_inst_dbg   (illegal_inst_dbg)

);
//////////////////////////////////////////////////////////
// RV32I OPCODE COVERAGE
//////////////////////////////////////////////////////////
covergroup rv32i_opcode_cg @(posedge clk iff (!rst));

opcode_cp : coverpoint inst_debug[6:0]
{
    bins LUI    = {7'b0110111};
    bins AUIPC  = {7'b0010111};
    bins JAL    = {7'b1101111};
    bins JALR   = {7'b1100111};
    bins BRANCH = {7'b1100011};
    bins LOAD   = {7'b0000011};
    bins STORE  = {7'b0100011};
    bins OP_IMM = {7'b0010011};
    bins OP     = {7'b0110011};
}

branch_taken_cp : coverpoint br_taken_dbg
{
    bins taken     = {1};
    bins not_taken = {0};
}

endgroup
rv32i_opcode_cg opcode_cov = new();
//////////////////////////////////////////////////////////
// SCOREBOARD INITIALIZATION
//////////////////////////////////////////////////////////

initial begin

    total_tests = 0;
    pass_count  = 0;
    fail_count  = 0;

    //--------------------------------------------------
    // Disable checking initially
    //--------------------------------------------------

    for (i = 0; i < 32; i = i + 1) begin
        expected_reg[i] = 32'h00000000;
        check_reg[i]    = 1'b0;
    end
    //////////////////////////////////////////////////////
    // EXPECTED REGISTER RESULTS
    //////////////////////////////////////////////////////
    // ADDI x1,x0,5
    expected_reg[1] = 32'h00000005;
    check_reg[1]    = 1'b1;

    // ADDI x2,x0,10
    expected_reg[2] = 32'h0000000A;
    check_reg[2]    = 1'b1;

    // SLTI
    expected_reg[3] = 32'h00000001;
    check_reg[3]    = 1'b1;

    // SLTIU
    expected_reg[4] = 32'h00000001;
    check_reg[4]    = 1'b1;

    // XORI
    expected_reg[5] = 32'h00000006;
    check_reg[5]    = 1'b1;

    // ORI
    expected_reg[6] = 32'h0000000D;
    check_reg[6]    = 1'b1;

    // ANDI
    expected_reg[7] = 32'h00000001;
    check_reg[7]    = 1'b1;

    // SLLI
    expected_reg[8] = 32'h0000000A;
    check_reg[8]    = 1'b1;

    // SRLI
    expected_reg[9] = 32'h00000005;
    check_reg[9]    = 1'b1;

    // SRAI
    expected_reg[10] = 32'h00000005;
    check_reg[10]    = 1'b1;

    // ADD
    expected_reg[11] = 32'h0000000F;
    check_reg[11]    = 1'b1;

    // SUB
    expected_reg[12] = 32'h00000005;
    check_reg[12]    = 1'b1;

    // SLL
    expected_reg[13] = 32'h000000A0;
    check_reg[13]    = 1'b1;

    // SLT
    expected_reg[14] = 32'h00000001;
    check_reg[14]    = 1'b1;

    // SLTU
    expected_reg[15] = 32'h00000001;
    check_reg[15]    = 1'b1;

    // XOR
    expected_reg[16] = 32'h0000000F;
    check_reg[16]    = 1'b1;

    // SRL
    expected_reg[17] = 32'h00000000;
    check_reg[17]    = 1'b1;

    // SRA
    expected_reg[18] = 32'h00000000;
    check_reg[18]    = 1'b1;

    // OR
    expected_reg[19] = 32'h0000000F;
    check_reg[19]    = 1'b1;

end

//////////////////////////////////////////////////////////
// CLOCK GENERATION
//////////////////////////////////////////////////////////

initial begin

    clk = 1'b0;

    forever #(CLK_PERIOD/2)
        clk = ~clk;

end


//////////////////////////////////////////////////////////
// RESET GENERATION
//////////////////////////////////////////////////////////

initial begin

    rst = 1'b1;

    timer_irq    = 1'b0;
    software_irq = 1'b0;
    external_irq = 1'b0;

    // Hold reset for 5 positive clock edges
    repeat (5)
        @(posedge clk);

    rst = 1'b0;

    $display("");
    $display("============================================");
    $display("        RV32I CORE SANITY TEST");
    $display("============================================");
    $display("[%0t] RESET RELEASED", $time);
    $display("============================================");
    $display("");

end
//////////////////////////////////////////////////////////
// RV32I INSTRUCTION MEMORY INITIALIZATION
//////////////////////////////////////////////////////////

initial begin

    // Default every location to NOP
    for (i = 0; i < 256; i = i + 1)
        instruction_mem[i] = 32'h00000013;


    //////////////////////////////////////////////////////
    // 1. IMMEDIATE ARITHMETIC
    //////////////////////////////////////////////////////

    instruction_mem[0] = 32'h00500093;
    // ADDI x1, x0, 5
    // x1 = 5

    instruction_mem[1] = 32'h00A00113;
    // ADDI x2, x0, 10
    // x2 = 10

    instruction_mem[2] = 32'h00A0A193;
    // SLTI x3, x1, 10
    // x3 = 1

    instruction_mem[3] = 32'h00A0B213;
    // SLTIU x4, x1, 10
    // x4 = 1

    instruction_mem[4] = 32'h0030C293;
    // XORI x5, x1, 3
    // x5 = 6

    instruction_mem[5] = 32'h0080E313;
    // ORI x6, x1, 8
    // x6 = 13

    instruction_mem[6] = 32'h0030F393;
    // ANDI x7, x1, 3
    // x7 = 1


    //////////////////////////////////////////////////////
    // 2. SHIFT IMMEDIATE
    //////////////////////////////////////////////////////

    instruction_mem[7] = 32'h00109413;
    // SLLI x8, x1, 1
    // 5 << 1 = 10

    instruction_mem[8] = 32'h00145493;
    // SRLI x9, x8, 1
    // 10 >> 1 = 5

    instruction_mem[9] = 32'h40145513;
    // SRAI x10, x8, 1
    // 10 >>> 1 = 5


    //////////////////////////////////////////////////////
    // 3. REGISTER-REGISTER ARITHMETIC
    //////////////////////////////////////////////////////

    instruction_mem[10] = 32'h002085B3;
    // ADD x11, x1, x2
    // 5 + 10 = 15

    instruction_mem[11] = 32'h40110633;
    // SUB x12, x2, x1
    // 10 - 5 = 5

    instruction_mem[12] = 32'h001096B3;
    // SLL x13, x1, x1
    // 5 << 5 = 160

    instruction_mem[13] = 32'h0020A733;
    // SLT x14, x1, x2
    // x14 = 1

    instruction_mem[14] = 32'h0020B7B3;
    // SLTU x15, x1, x2
    // x15 = 1

    instruction_mem[15] = 32'h0020C833;
    // XOR x16, x1, x2
    // 5 XOR 10 = 15

    instruction_mem[16] = 32'h001158B3;
    // SRL x17, x2, x1

    instruction_mem[17] = 32'h40115933;
    // SRA x18, x2, x1

    instruction_mem[18] = 32'h0020E9B3;
    // OR x19, x1, x2
    // 5 OR 10 = 15

    instruction_mem[19] = 32'h0020FA33;
    // AND x20, x1, x2
    // 5 AND 10 = 0


    //////////////////////////////////////////////////////
    // 4. U-TYPE
    //////////////////////////////////////////////////////

    instruction_mem[20] = 32'h00001AB7;
    // LUI x21, 0x1
    // x21 = 0x00001000

    instruction_mem[21] = 32'h00000B17;
    // AUIPC x22, 0
    // x22 = current PC


    //////////////////////////////////////////////////////
    // 5. DATA MEMORY BASE ADDRESS
    //////////////////////////////////////////////////////

    instruction_mem[22] = 32'h10000B93;
    // ADDI x23, x0, 0x100
    //
    // x23 = 0x00000100
    //
    // Data-memory test base address


    //////////////////////////////////////////////////////
    // 6. STORE INSTRUCTIONS
    //////////////////////////////////////////////////////

    instruction_mem[23] = 32'h001B8023;
    // SB x1, 0(x23)
    //
    // memory[0x100] = 0x05


    instruction_mem[24] = 32'h002B9123;
    // SH x2, 2(x23)
    //
    // memory[0x102] = 0x000A


    instruction_mem[25] = 32'h00BBA223;
    // SW x11, 4(x23)
    //
    // memory[0x104] = 0x0000000F


    //////////////////////////////////////////////////////
    // 7. LOAD INSTRUCTIONS
    //////////////////////////////////////////////////////

    instruction_mem[26] = 32'h000B8C03;
    // LB x24, 0(x23)
    //
    // Expected x24 = 5


    instruction_mem[27] = 32'h002B9C83;
    // LH x25, 2(x23)
    //
    // Expected x25 = 10


    instruction_mem[28] = 32'h004BAD03;
    // LW x26, 4(x23)
    //
    // Expected x26 = 15


    instruction_mem[29] = 32'h000BCD83;
    // LBU x27, 0(x23)
    //
    // Expected x27 = 5


    instruction_mem[30] = 32'h002BDE03;
    // LHU x28, 2(x23)
    //
    // Expected x28 = 10

    //////////////////////////////////////////////////////
    // 8. BRANCH INSTRUCTIONS
    //
    // These are intentionally NOT TAKEN.
    //
    // This allows the following instruction to execute.
    //////////////////////////////////////////////////////


    //----------------------------------------------------
    // BEQ
    //----------------------------------------------------

    instruction_mem[31] = 32'h00208463;
    // BEQ x1, x2, +8
    //
    // 5 == 10 -> FALSE
    // Branch NOT taken


    //----------------------------------------------------
    // BNE
    //----------------------------------------------------

    instruction_mem[32] = 32'h00109463;
    // BNE x1, x1, +8
    //
    // 5 != 5 -> FALSE
    // Branch NOT taken


    //----------------------------------------------------
    // BLT
    //----------------------------------------------------

    instruction_mem[33] = 32'h00114463;
    // BLT x2, x1, +8
    //
    // 10 < 5 -> FALSE


    //----------------------------------------------------
    // BGE
    //----------------------------------------------------

    instruction_mem[34] = 32'h0020D463;
    // BGE x1, x2, +8
    //
    // 5 >= 10 -> FALSE
    //----------------------------------------------------
    // BLTU
    //----------------------------------------------------

    instruction_mem[35] = 32'h00116463;
    // BLTU x2, x1, +8
    //
    // x2 = 10
    // x1 = 5
    // unsigned 10 < 5 -> FALSE
    // Expected: NOT TAKEN


    //----------------------------------------------------
    // BGEU
    //----------------------------------------------------

    instruction_mem[36] = 32'h0020F463;
    // BGEU x1, x2, +8
    //
    // x1 = 5
    // x2 = 10
    // unsigned 5 >= 10 -> FALSE
    // Expected: NOT TAKEN

  //////////////////////////////////////////////////////
    // 9. JAL
    //////////////////////////////////////////////////////

    instruction_mem[37] = 32'h00400EEF;
    // JAL x29, +4
    //
    // Jump to next instruction.
    //
    // x29 = PC + 4


    //////////////////////////////////////////////////////
    // 10. JALR
    //////////////////////////////////////////////////////

    instruction_mem[38] = 32'h0A000F13;
    // ADDI x30, x0, 0xA0
    //
    // x30 = address 0xA0


    instruction_mem[39] = 32'h000F0FE7;
    // JALR x31, 0(x30)
    //
    // Target = 0xA0
    // x31 = PC + 4


    //////////////////////////////////////////////////////
    // 11. JALR TARGET
    //////////////////////////////////////////////////////

    instruction_mem[40] = 32'h00100A13;
    // ADDI x20, x0, 1
    //
    // Reaching this instruction confirms JALR worked.


    //////////////////////////////////////////////////////
    // 12. END MARKER
    //////////////////////////////////////////////////////

    instruction_mem[41] = 32'h00000013;
    // NOP

    instruction_mem[42] = 32'h00000013;
    // NOP

end
//////////////////////////////////////////////////////////
// BRANCH DEBUG MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        $display(
            "[BRANCH DEBUG] PC=%h INST=%h BR_TAKEN=%b",
            pc_debug,
            inst_debug,
            br_taken_dbg
        );

    end

end

    //////////////////////////////////////////////////////
    // RV32I SANITY PROGRAM
    //////////////////////////////////////////////////////

    // -----------------------------------------------
    // Immediate instructions
    // -----------------------------------------------
//////////////////////////////////////////////////////////
// INSTRUCTION MEMORY RESPONSE MODEL
//
// The processor expects:
//    imem_req
//       |
//       v
//  memory request
//       |
//       v
// imem_ready = 1 for one cycle
//
// imem_resp_addr must equal requested PC.
//////////////////////////////////////////////////////////

initial begin

    imem_ready     = 1'b0;
    imem_rdata     = 32'h00000013;
    imem_resp_addr = 32'h00000000;
    imem_error     = 1'b0;

    // Wait for reset release
    wait (rst == 1'b0);

    forever begin

        //--------------------------------------------------
        // Wait for request
        //--------------------------------------------------

        @(posedge clk);

        if (imem_req == 1'b1) begin

            //------------------------------------------------
            // Return instruction corresponding to PC
            //------------------------------------------------

            imem_resp_addr = imem_addr;

            if (imem_addr[31:10] == 22'd0)
                imem_rdata = instruction_mem[imem_addr[9:2]];
            else
                imem_rdata = 32'h00000013;

            imem_error = 1'b0;

            //------------------------------------------------
            // Generate one-cycle ready pulse
            //------------------------------------------------

            imem_ready = 1'b1;

            @(posedge clk);

            imem_ready = 1'b0;

        end

    end

end
//////////////////////////////////////////////////////////
// DATA MEMORY INITIALIZATION
//////////////////////////////////////////////////////////

initial begin

    for (k = 0; k < 1024; k = k + 1)
        data_mem_byte[k] = 8'h00;

    dmem_ready = 1'b0;
    dmem_error = 1'b0;

end


//////////////////////////////////////////////////////////
// COMBINATIONAL DATA MEMORY READ
//
// dmem_acc_mode:
//
// 000 = Byte
// 001 = Halfword
// 010 = Word
// 100 = Unsigned Byte
// 101 = Unsigned Halfword
//////////////////////////////////////////////////////////

always_comb begin

    dmem_rdata = 32'h00000000;

    if (dmem_req && !dmem_wr &&
        (dmem_addr < 32'd1024)) begin

        case (dmem_acc_mode)

            //------------------------------------------------
            // LB - Load Byte Signed
            //------------------------------------------------

            3'b000: begin

                dmem_rdata =
                {
                    {24{data_mem_byte[dmem_addr][7]}},
                    data_mem_byte[dmem_addr]
                };

            end


            //------------------------------------------------
            // LH - Load Halfword Signed
            //------------------------------------------------

            3'b001: begin

                dmem_rdata =
                {
                    {16{data_mem_byte[dmem_addr + 1][7]}},
                    data_mem_byte[dmem_addr + 1],
                    data_mem_byte[dmem_addr]
                };

            end


            //------------------------------------------------
            // LW - Load Word
            //------------------------------------------------

            3'b010: begin

                dmem_rdata =
                {
                    data_mem_byte[dmem_addr + 3],
                    data_mem_byte[dmem_addr + 2],
                    data_mem_byte[dmem_addr + 1],
                    data_mem_byte[dmem_addr]
                };

            end


            //------------------------------------------------
            // LBU - Load Byte Unsigned
            //------------------------------------------------

            3'b011: begin

                dmem_rdata =
                {
                    24'h000000,
                    data_mem_byte[dmem_addr]
                };

            end


            //------------------------------------------------
            // LHU - Load Halfword Unsigned
            //------------------------------------------------

            3'b100: begin

                dmem_rdata =
                {
                    16'h0000,
                    data_mem_byte[dmem_addr + 1],
                    data_mem_byte[dmem_addr]
                };

            end


            default: begin

                dmem_rdata = 32'h00000000;

            end

        endcase

    end

end


//////////////////////////////////////////////////////////
// DATA MEMORY WRITE / RESPONSE
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (rst) begin

        dmem_ready <= 1'b0;
        dmem_error <= 1'b0;

    end

    else begin

        //--------------------------------------------------
        // Default
        //--------------------------------------------------

        dmem_ready <= 1'b0;
        dmem_error <= 1'b0;


        //--------------------------------------------------
        // Memory Request
        //--------------------------------------------------

        if (dmem_req) begin

            //------------------------------------------------
            // Valid address
            //------------------------------------------------

            if (dmem_addr < 32'd1024) begin

//////////////////////////////////////////////////////////
// STORE
//////////////////////////////////////////////////////////

if (dmem_wr && !dmem_ready) begin

    case (dmem_acc_mode)

        //////////////////////////////////////////////////
        // SB
        //////////////////////////////////////////////////

        3'b000: begin

            data_mem_byte[dmem_addr]
                <= dmem_wdata[7:0];

            total_tests = total_tests + 1;

            if ((dmem_addr == 32'h00000100) &&
                (dmem_wdata[7:0] == 8'h05)) begin

                pass_count = pass_count + 1;

                $display(
                    "[SCOREBOARD PASS] SB Expected_ADDR=00000100 Expected_DATA=05 Actual_ADDR=%h Actual_DATA=%h",
                    dmem_addr,
                    dmem_wdata[7:0]
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[SCOREBOARD FAIL] SB Expected_ADDR=00000100 Expected_DATA=05 Actual_ADDR=%h Actual_DATA=%h",
                    dmem_addr,
                    dmem_wdata[7:0]
                );

            end

        end


        //////////////////////////////////////////////////
        // SH
        //////////////////////////////////////////////////

        3'b001: begin

            data_mem_byte[dmem_addr]
                <= dmem_wdata[7:0];

            data_mem_byte[dmem_addr + 1]
                <= dmem_wdata[15:8];

            total_tests = total_tests + 1;

            if ((dmem_addr == 32'h00000102) &&
                (dmem_wdata[15:0] == 16'h000A)) begin

                pass_count = pass_count + 1;

                $display(
                    "[SCOREBOARD PASS] SH Expected_ADDR=00000102 Expected_DATA=000A Actual_ADDR=%h Actual_DATA=%h",
                    dmem_addr,
                    dmem_wdata[15:0]
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[SCOREBOARD FAIL] SH Expected_ADDR=00000102 Expected_DATA=000A Actual_ADDR=%h Actual_DATA=%h",
                    dmem_addr,
                    dmem_wdata[15:0]
                );

            end

        end


        //////////////////////////////////////////////////
        // SW
        //////////////////////////////////////////////////

        3'b010: begin

            data_mem_byte[dmem_addr]
                <= dmem_wdata[7:0];

            data_mem_byte[dmem_addr + 1]
                <= dmem_wdata[15:8];

            data_mem_byte[dmem_addr + 2]
                <= dmem_wdata[23:16];

            data_mem_byte[dmem_addr + 3]
                <= dmem_wdata[31:24];

            total_tests = total_tests + 1;

            if ((dmem_addr == 32'h00000104) &&
                (dmem_wdata == 32'h0000000F)) begin

                pass_count = pass_count + 1;

                $display(
                    "[SCOREBOARD PASS] SW Expected_ADDR=00000104 Expected_DATA=0000000F Actual_ADDR=%h Actual_DATA=%h",
                    dmem_addr,
                    dmem_wdata
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[SCOREBOARD FAIL] SW Expected_ADDR=00000104 Expected_DATA=0000000F Actual_ADDR=%h Actual_DATA=%h",
                    dmem_addr,
                    dmem_wdata
                );

            end

        end

    endcase

end
                //------------------------------------------------
                // Memory transaction complete
                //------------------------------------------------

                dmem_ready <= 1'b1;

            end

            //------------------------------------------------
            // Invalid address
            //------------------------------------------------

            else begin

                dmem_ready <= 1'b1;
                dmem_error <= 1'b1;

            end

        end

    end

end
//////////////////////////////////////////////////////////
// REGISTER WRITE MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst && rf_we) begin

        $display(
            "[%0t] REGISTER WRITE : x%0d = %h",
            $time,
            rf_waddr,
            rf_wdata
        );

    end

end
//////////////////////////////////////////////////////////
// SELF-CHECKING SCOREBOARD
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst && rf_we) begin

        //--------------------------------------------------
        // Registers x1 - x19
        //--------------------------------------------------

        if ((rf_waddr >= 5'd1) &&
            (rf_waddr <= 5'd19) &&
            check_reg[rf_waddr]) begin

            total_tests = total_tests + 1;

            if (rf_wdata === expected_reg[rf_waddr]) begin

                pass_count = pass_count + 1;

                $display(
                    "[SCOREBOARD PASS] x%0d Expected=%h Actual=%h",
                    rf_waddr,
                    expected_reg[rf_waddr],
                    rf_wdata
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[SCOREBOARD FAIL] x%0d Expected=%h Actual=%h",
                    rf_waddr,
                    expected_reg[rf_waddr],
                    rf_wdata
                );

            end

        end


        //////////////////////////////////////////////////////
        // x20 - AND
        //////////////////////////////////////////////////////

        if ((pc_debug == 32'h0000004C) &&
            (rf_waddr == 5'd20)) begin

            total_tests = total_tests + 1;

            if (rf_wdata === 32'h00000000) begin
                pass_count = pass_count + 1;

                $display(
                    "[SCOREBOARD PASS] AND x20 Expected=00000000 Actual=%h",
                    rf_wdata
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[SCOREBOARD FAIL] AND x20 Expected=00000000 Actual=%h",
                    rf_wdata
                );
            end

        end
//////////////////////////////////////////////////////
// LUI x21
//////////////////////////////////////////////////////

if ((pc_debug == 32'h00000050) &&
    (rf_waddr == 5'd21)) begin

    total_tests = total_tests + 1;

    if (rf_wdata === 32'h00001000) begin

        pass_count = pass_count + 1;

        $display(
            "[SCOREBOARD PASS] LUI x21 Expected=00001000 Actual=%h",
            rf_wdata
        );

    end
    else begin

        fail_count = fail_count + 1;

        $display(
            "[SCOREBOARD FAIL] LUI x21 Expected=00001000 Actual=%h",
            rf_wdata
        );

    end

end
//////////////////////////////////////////////////////
// AUIPC x22
//////////////////////////////////////////////////////

if ((pc_debug == 32'h00000054) &&
    (rf_waddr == 5'd22)) begin

    total_tests = total_tests + 1;

    if (rf_wdata === 32'h00000054) begin

        pass_count = pass_count + 1;

        $display(
            "[SCOREBOARD PASS] AUIPC x22 Expected=00000054 Actual=%h",
            rf_wdata
        );

    end
    else begin

        fail_count = fail_count + 1;

        $display(
            "[SCOREBOARD FAIL] AUIPC x22 Expected=00000054 Actual=%h",
            rf_wdata
        );

    end

end
//////////////////////////////////////////////////////
// Base Address x23
// ADDI x23, x0, 0x100
//////////////////////////////////////////////////////

if ((pc_debug == 32'h00000058) &&
    (rf_waddr == 5'd23)) begin

    total_tests = total_tests + 1;

    if (rf_wdata === 32'h00000100) begin

        pass_count = pass_count + 1;

        $display(
            "[SCOREBOARD PASS] ADDI x23 Expected=00000100 Actual=%h",
            rf_wdata
        );

    end
    else begin

        fail_count = fail_count + 1;

        $display(
            "[SCOREBOARD FAIL] ADDI x23 Expected=00000100 Actual=%h",
            rf_wdata
        );

    end

end
//////////////////////////////////////////////////////
// LB x24
// LB x24, 0(x23)
// Expected x24 = 5
//////////////////////////////////////////////////////

if ((pc_debug == 32'h00000068) &&
    (rf_waddr == 5'd24)) begin

    total_tests = total_tests + 1;

    if (rf_wdata === 32'h00000005) begin

        pass_count = pass_count + 1;

        $display(
            "[SCOREBOARD PASS] LB x24 Expected=00000005 Actual=%h",
            rf_wdata
        );

    end
    else begin

        fail_count = fail_count + 1;

        $display(
            "[SCOREBOARD FAIL] LB x24 Expected=00000005 Actual=%h",
            rf_wdata
        );

    end

end

        //////////////////////////////////////////////////////
        // LH x25
        //////////////////////////////////////////////////////

        if ((pc_debug == 32'h0000006C) &&
            (rf_waddr == 5'd25)) begin

            total_tests = total_tests + 1;

            if (rf_wdata === 32'h0000000A) begin
                pass_count = pass_count + 1;
                $display("[SCOREBOARD PASS] LH  x25 = %h",rf_wdata);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[SCOREBOARD FAIL] LH  x25 = %h",rf_wdata);
            end

        end


        //////////////////////////////////////////////////////
        // LW x26
        //////////////////////////////////////////////////////

        if ((pc_debug == 32'h00000070) &&
            (rf_waddr == 5'd26)) begin

            total_tests = total_tests + 1;

            if (rf_wdata === 32'h0000000F) begin
                pass_count = pass_count + 1;
                $display("[SCOREBOARD PASS] LW  x26 = %h",rf_wdata);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[SCOREBOARD FAIL] LW  x26 = %h",rf_wdata);
            end

        end


        //////////////////////////////////////////////////////
        // LBU x27
        //////////////////////////////////////////////////////

        if ((pc_debug == 32'h00000074) &&
            (rf_waddr == 5'd27)) begin

            total_tests = total_tests + 1;

            if (rf_wdata === 32'h00000005) begin
                pass_count = pass_count + 1;
                $display("[SCOREBOARD PASS] LBU x27 = %h",rf_wdata);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[SCOREBOARD FAIL] LBU x27 = %h",rf_wdata);
            end

        end


        //////////////////////////////////////////////////////
        // LHU x28
        //////////////////////////////////////////////////////

        if ((pc_debug == 32'h00000078) &&
            (rf_waddr == 5'd28)) begin

            total_tests = total_tests + 1;

            if (rf_wdata === 32'h0000000A) begin
                pass_count = pass_count + 1;
                $display("[SCOREBOARD PASS] LHU x28 = %h",rf_wdata);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[SCOREBOARD FAIL] LHU x28 = %h",rf_wdata);
            end

        end
//////////////////////////////////////////////////////
// JAL x29
// JAL x29, +4
//
// JAL writes PC + 4 into x29
// PC       = 0x00000094
// PC + 4   = 0x00000098
//////////////////////////////////////////////////////

if ((pc_debug == 32'h00000094) &&
    (rf_waddr == 5'd29)) begin

    total_tests = total_tests + 1;

    if (rf_wdata === 32'h00000098) begin

        pass_count = pass_count + 1;

        $display(
            "[SCOREBOARD PASS] JAL x29 Expected=00000098 Actual=%h",
            rf_wdata
        );

    end
    else begin

        fail_count = fail_count + 1;

        $display(
            "[SCOREBOARD FAIL] JAL x29 Expected=00000098 Actual=%h",
            rf_wdata
        );

    end

end
//////////////////////////////////////////////////////
// ADDI x30
// ADDI x30, x0, 0xA0
//
// Expected:
// x30 = 0x000000A0
//
// x30 is later used as the target address for JALR
//////////////////////////////////////////////////////

if ((pc_debug == 32'h00000098) &&
    (rf_waddr == 5'd30)) begin

    total_tests = total_tests + 1;

    if (rf_wdata === 32'h000000A0) begin

        pass_count = pass_count + 1;

        $display(
            "[SCOREBOARD PASS] ADDI x30 Expected=000000A0 Actual=%h",
            rf_wdata
        );

    end
    else begin

        fail_count = fail_count + 1;

        $display(
            "[SCOREBOARD FAIL] ADDI x30 Expected=000000A0 Actual=%h",
            rf_wdata
        );

    end

end
//////////////////////////////////////////////////////
// JALR x31
// JALR x31, 0(x30)
//
// JALR instruction PC = 0x0000009C
//
// Expected link address:
// x31 = PC + 4
//     = 0x9C + 4
//     = 0xA0
//
// Jump target:
// x30 = 0x000000A0
//////////////////////////////////////////////////////

if ((pc_debug == 32'h0000009C) &&
    (rf_waddr == 5'd31)) begin

    total_tests = total_tests + 1;

    if (rf_wdata === 32'h000000A0) begin

        pass_count = pass_count + 1;

        $display(
            "[SCOREBOARD PASS] JALR x31 Expected=000000A0 Actual=%h",
            rf_wdata
        );

    end
    else begin

        fail_count = fail_count + 1;

        $display(
            "[SCOREBOARD FAIL] JALR x31 Expected=000000A0 Actual=%h",
            rf_wdata
        );

    end
end

        //////////////////////////////////////////////////////
        // FINAL PASS SIGNATURE
        //////////////////////////////////////////////////////

        if ((pc_debug == 32'h000000A0) &&
            (rf_waddr == 5'd20)) begin

            total_tests = total_tests + 1;

            if (rf_wdata === 32'h00000001) begin
                pass_count = pass_count + 1;

                $display(
                    "[SCOREBOARD PASS] FINAL SIGNATURE x20 = %h",
                    rf_wdata
                );

            end
            else begin

                fail_count = fail_count + 1;

                $display(
                    "[SCOREBOARD FAIL] FINAL SIGNATURE x20 = %h",
                    rf_wdata
                );

            end

        end

    end

end

//////////////////////////////////////////////////////////
// INSTRUCTION / PC MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        $display(
            "[%0t] PC=%h INST=%h IMEM_REQ=%b IMEM_READY=%b",
            $time,
            pc_debug,
            inst_debug,
            imem_req,
            imem_ready
        );

    end

end


//////////////////////////////////////////////////////////
// DATA MEMORY MONITOR
//////////////////////////////////////////////////////////
/*
always @(posedge clk) begin

    if (!rst && mem_we) begin

        $display(
            "[%0t] MEMORY WRITE ADDR=%h DATA=%h",
            $time,
            mem_addr,
            mem_wdata
        );

    end


    if (!rst && mem_re) begin

        $display(
            "[%0t] MEMORY READ  ADDR=%h DATA=%h",
            $time,
            mem_addr,
            mem_rdata
        );

    end

end

*/
always @(posedge clk) begin

    if (!rst && mem_re) begin

        $display(
            "[%0t] MEMORY READ ADDR=%h DATA=%h MODE=%b INST=%h",
            $time,
            mem_addr,
            mem_rdata,
            dmem_acc_mode,
            inst_debug
        );

    end

end
//////////////////////////////////////////////////////////
// BRANCH MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst && br_taken_dbg) begin

        $display(
            "[%0t] BRANCH/JUMP TAKEN PC=%h",
            $time,
            pc_debug
        );

    end

end
//////////////////////////////////////////////////////////
// TRAP MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst && trap_taken) begin

        $display("");
        $display("--------------------------------------------");
        $display("TRAP DETECTED");
        $display("EPC = %h", epc_debug);
        $display("--------------------------------------------");
        $display("");

    end

end


//////////////////////////////////////////////////////////
// ILLEGAL INSTRUCTION MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst && illegal_inst_dbg) begin

        $display("");
        $display("ERROR: ILLEGAL INSTRUCTION");
        $display("PC   = %h", pc_debug);
        $display("INST = %h", inst_debug);
        $display("");

    end

end
/*

//////////////////////////////////////////////////////////
// SIMULATION TIMEOUT
//////////////////////////////////////////////////////////

initial begin

    #2000;

    $display("");
    $display("============================================");
    $display("        CORE SANITY TEST COMPLETE");
    $display("============================================");
    $display("Final PC          = %h", pc_debug);
    $display("Final Instruction = %h", inst_debug);
    $display("============================================");
    $display("");

    $finish;

end
*/
//////////////////////////////////////////////////////////
// FINAL SCOREBOARD REPORT
//////////////////////////////////////////////////////////

initial begin

    // Wait for reset release
    wait (rst == 1'b0);

    // Wait for final program signature
    wait (
        rf_we    == 1'b1          &&
        rf_waddr == 5'd20         &&
        rf_wdata == 32'h00000001 &&
        pc_debug == 32'h000000A0
    );

    // Give scoreboard time to update counters
    #1;

    $display("");
    $display("============================================");
    $display("          RV32I SCOREBOARD REPORT");
    $display("============================================");
    $display("TOTAL TESTS = %0d", total_tests);
    $display("TOTAL PASS  = %0d", pass_count);
    $display("TOTAL FAIL  = %0d", fail_count);
    $display("--------------------------------------------");

    if ((fail_count == 0) && (total_tests > 0)) begin
        $display("          CORE SANITY : PASS");
    end
    else begin
        $display("          CORE SANITY : FAIL");
    end

    $display("============================================");
    $display("");

    $finish;

end
//////////////////////////////////////////////////////////
// SAFETY TIMEOUT
//////////////////////////////////////////////////////////

initial begin

    #5000;

    $display("");
    $display("============================================");
    $display("          RV32I CORE SANITY FAIL");
    $display("             TIMEOUT");
    $display("============================================");
    $display("Final PC          = %h", pc_debug);
    $display("Final Instruction = %h", inst_debug);
    $display("============================================");
    $display("");

    $finish;

end
endmodule
