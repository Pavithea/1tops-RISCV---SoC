`timescale 1ns/1ps
module tb_core_sanity;
//////////////////////////////////////////////////////////
// PARAMETERS
//////////////////////////////////////////////////////////
parameter CLK_PERIOD = 10;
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
// DEBUG SIGNALS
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
// TEST MEMORIES
//////////////////////////////////////////////////////////

logic [31:0] instruction_mem [0:255];
logic [7:0]  data_mem_byte [0:1023];

integer i;
integer k;

//////////////////////////////////////////////////////////
// SCOREBOARD COUNTERS 
//////////////////////////////////////////////////////////

integer total_tests;
integer pass_count;
integer fail_count;

//////////////////////////////////////////////////////////
// BRANCH TARGET CHECKER
//////////////////////////////////////////////////////////

logic [31:0] expected_branch_target;
logic        branch_check_pending;
//////////////////////////////////////////////////////////
// DUTlogic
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
always @(posedge clk) begin
    if (!rst)
        opcode_cov.sample();
end
//////////////////////////////////////////////////////////
// SCOREBOARD INITIALIZATION
//////////////////////////////////////////////////////////

initial begin

    total_tests = 0;
    pass_count  = 0;
    fail_count  = 0;

    expected_branch_target = 32'h0;
    branch_check_pending   = 1'b0;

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
// INSTRUCTION MEMORY INITIALIZATION
//////////////////////////////////////////////////////////

initial begin

    //--------------------------------------------------
    // Default every location to NOP
    //--------------------------------------------------

    for (i = 0; i < 256; i = i + 1)
        instruction_mem[i] = 32'h00000013;   // NOP

    //////////////////////////////////////////////////////
    // INITIAL REGISTER VALUES
    //////////////////////////////////////////////////////

    instruction_mem[0] = 32'h00500093;
    // ADDI x1, x0, 5

    instruction_mem[1] = 32'h00A00113;
    // ADDI x2, x0, 10


    //////////////////////////////////////////////////////
    // BRANCH NOT TAKEN TESTS
    //////////////////////////////////////////////////////

    instruction_mem[2] = 32'h00208463;
    // BEQ x1,x2,+8
    // 5 == 10 -> FALSE

    instruction_mem[3] = 32'h00109463;
    // BNE x1,x1,+8
    // 5 != 5 -> FALSE

    instruction_mem[4] = 32'h00114463;
    // BLT x2,x1,+8
    // 10 < 5 -> FALSE

    instruction_mem[5] = 32'h0020D463;
    // BGE x1,x2,+8
    // 5 >= 10 -> FALSE

    instruction_mem[6] = 32'h00116463;
    // BLTU x2,x1,+8
    // unsigned 10 < 5 -> FALSE

    instruction_mem[7] = 32'h0020F463;
    // BGEU x1,x2,+8
    // unsigned 5 >= 10 -> FALSE


    //////////////////////////////////////////////////////
    // PREPARE FOR BRANCH TAKEN TESTS
    //////////////////////////////////////////////////////

    instruction_mem[8] = 32'h00500113;
    // ADDI x2,x0,5


    //////////////////////////////////////////////////////
    // BEQ TAKEN
    //////////////////////////////////////////////////////

    instruction_mem[9]  = 32'h00208463;
    // BEQ x1,x2,+8
    // Taken

    instruction_mem[10] = 32'h00100293;
    // SKIPPED

    instruction_mem[11] = 32'h00100313;
    // TARGET


    //////////////////////////////////////////////////////
    // BNE TAKEN
    //////////////////////////////////////////////////////

    instruction_mem[12] = 32'h00600113;
    // x2 = 6

    instruction_mem[13] = 32'h00209463;
    // Taken

    instruction_mem[14] = 32'h00200393;
    // SKIPPED

    instruction_mem[15] = 32'h00200413;
    // TARGET


    //////////////////////////////////////////////////////
    // BLT TAKEN
    //////////////////////////////////////////////////////

    instruction_mem[16] = 32'h0020C463;
    // 5 < 6
    // Taken

    instruction_mem[17] = 32'h00300493;
    // SKIPPED

    instruction_mem[18] = 32'h00300513;
    // TARGET


    //////////////////////////////////////////////////////
    // BGE TAKEN
    //////////////////////////////////////////////////////

    instruction_mem[19] = 32'h00100113;
    // x2 = 1

    instruction_mem[20] = 32'h0020D463;
    // 5 >= 1
    // Taken

    instruction_mem[21] = 32'h00400593;
    // SKIPPED

    instruction_mem[22] = 32'h00400613;
    // TARGET


    //////////////////////////////////////////////////////
    // PROGRAM END
    //////////////////////////////////////////////////////

    instruction_mem[23] = 32'h00000013;
    instruction_mem[24] = 32'h00000013;
    instruction_mem[25] = 32'h00000013;

end
//////////////////////////////////////////////////////////
// INSTRUCTION MEMORY RESPONSE MODEL
//////////////////////////////////////////////////////////

initial begin

    imem_ready     = 1'b0;
    imem_rdata     = 32'h00000013;
    imem_resp_addr = 32'h0;
    imem_error     = 1'b0;

    wait(!rst);

    forever begin

        @(posedge clk);

        imem_ready = 1'b0;

        if(imem_req) begin

            imem_resp_addr = imem_addr;

            if(imem_addr < (256*4))
                imem_rdata = instruction_mem[imem_addr[9:2]];
            else
                imem_rdata = 32'h00000013;

            imem_ready = 1'b1;

        end

    end

end 
//////////////////////////////////////////////////////////
// INSTRUCTION FETCH DEBUG
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        if (imem_req) begin

            $display("");
            $display("==============================================");
            $display("          INSTRUCTION FETCH");
            $display("==============================================");
            $display("TIME            : %0t", $time);
            $display("FETCH PC        : %08h", imem_addr);
            $display("FETCH INDEX     : %0d", imem_addr[9:2]);
            $display("FETCH INST      : %08h", imem_rdata);
            $display("IMEM_REQ        : %b", imem_req);
            $display("IMEM_READY      : %b", imem_ready);
            $display("==============================================");
            $display("");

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
// DATA MEMORY MODEL
//////////////////////////////////////////////////////////

always_comb begin
    dmem_rdata = 32'h00000000;
end

always @(posedge clk) begin

    if (rst) begin
        dmem_ready <= 1'b0;
        dmem_error <= 1'b0;
    end
    else begin

        dmem_ready <= 1'b0;
        dmem_error <= 1'b0;

        if (dmem_req) begin
            dmem_ready <= 1'b1;
        end

    end

end
//////////////////////////////////////////////////////////
// PC / INSTRUCTION / BRANCH MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        $display("------------------------------------------------");
        $display("TIME        : %0t", $time);
        $display("PC          : %08h", pc_debug);
        $display("INST        : %08h", inst_debug);
        $display("IMEM_ADDR   : %08h", imem_addr);
        $display("IMEM_REQ    : %b", imem_req);
        $display("IMEM_READY  : %b", imem_ready);
        $display("BR_TAKEN    : %b", br_taken_dbg);
        $display("------------------------------------------------");

    end

end
///////////////////////////////////////////////////////////
// BRANCH TARGET CHECKER
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (rst) begin

        branch_check_pending   <= 1'b0;
        expected_branch_target <= 32'h00000000;

    end
    else begin

//--------------------------------------------------
// STEP 1 : Check previous branch target
//--------------------------------------------------

       if (branch_check_pending) begin

    total_tests = total_tests + 1;

    if (imem_addr == expected_branch_target) begin

        pass_count = pass_count + 1;

        $display("[TARGET PASS] Expected=%08h Actual=%08h",
                 expected_branch_target,
                 imem_addr);

    end
    else begin

        fail_count = fail_count + 1;

        $display("[TARGET FAIL] Expected=%08h Actual=%08h",
                 expected_branch_target,
                 imem_addr);

    end

    branch_check_pending <= 1'b0;

end
        //--------------------------------------------------
        // STEP 2 : Capture branch target
        //--------------------------------------------------

        if (br_taken_dbg) begin

            case (imem_addr)

                // BEQ
                32'h00000028: begin
                    expected_branch_target <= 32'h0000002C;
                    branch_check_pending   <= 1'b1;
                end

                // BNE
                32'h00000038: begin
                    expected_branch_target <= 32'h0000003C;
                    branch_check_pending   <= 1'b1;
                end

                // BLT
                32'h00000044: begin
                    expected_branch_target <= 32'h00000048;
                    branch_check_pending   <= 1'b1;
                end

                // BGE
                32'h00000054: begin
                    expected_branch_target <= 32'h00000058;
                    branch_check_pending   <= 1'b1;
                end

                default: begin
                    branch_check_pending <= 1'b0;
                end

            endcase

        end

    end

end
//////////////////////////////////////////////////////////
// BRANCH SCOREBOARD (NOT TAKEN ONLY)
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst && (inst_debug[6:0] == 7'b1100011)) begin

        total_tests = total_tests + 1;

        case (pc_debug)

        //////////////////////////////////////////////////////
        // BEQ NOT TAKEN
        //////////////////////////////////////////////////////
        32'h00000008: begin
            if (!br_taken_dbg) begin
                pass_count = pass_count + 1;
                $display("[PASS] BEQ NOT TAKEN");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] BEQ NOT TAKEN");
            end
        end

        //////////////////////////////////////////////////////
        // BNE NOT TAKEN
        //////////////////////////////////////////////////////
        32'h0000000C: begin
            if (!br_taken_dbg) begin
                pass_count = pass_count + 1;
                $display("[PASS] BNE NOT TAKEN");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] BNE NOT TAKEN");
            end
        end

        //////////////////////////////////////////////////////
        // BLT NOT TAKEN
        //////////////////////////////////////////////////////
        32'h00000010: begin
            if (!br_taken_dbg) begin
                pass_count = pass_count + 1;
                $display("[PASS] BLT NOT TAKEN");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] BLT NOT TAKEN");
            end
        end

        //////////////////////////////////////////////////////
        // BGE NOT TAKEN
        //////////////////////////////////////////////////////
        32'h00000014: begin
            if (!br_taken_dbg) begin
                pass_count = pass_count + 1;
                $display("[PASS] BGE NOT TAKEN");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] BGE NOT TAKEN");
            end
        end

        //////////////////////////////////////////////////////
        // BLTU NOT TAKEN
        //////////////////////////////////////////////////////
        32'h00000018: begin
            if (!br_taken_dbg) begin
                pass_count = pass_count + 1;
                $display("[PASS] BLTU NOT TAKEN");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] BLTU NOT TAKEN");
            end
        end

        //////////////////////////////////////////////////////
        // BGEU NOT TAKEN
        //////////////////////////////////////////////////////
        32'h0000001C: begin
            if (!br_taken_dbg) begin
                pass_count = pass_count + 1;
                $display("[PASS] BGEU NOT TAKEN");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] BGEU NOT TAKEN");
            end
        end

        default: begin
            total_tests = total_tests - 1;
        end

        endcase

    end

end
//////////////////////////////////////////////////////////
// BRANCH TAKEN SCOREBOARD
//////////////////////////////////////////////////////////

logic        branch_pending;
logic [31:0] expected_pc;
logic [31:0] branch_pc;

always @(posedge clk) begin

    if (rst) begin
        branch_pending <= 1'b0;
        expected_pc    <= 32'h0;
        branch_pc      <= 32'h0;
    end
    else begin

        //--------------------------------------------------
        // Check redirected PC on the next cycle
        //--------------------------------------------------
        if (branch_pending) begin

            total_tests = total_tests + 1;

            if (imem_addr == expected_pc) begin
                pass_count = pass_count + 1;

                $display("[PASS] Branch Taken");
                $display("       Branch PC      = %08h", branch_pc);
                $display("       Expected Target= %08h", expected_pc);
                $display("       Actual Target  = %08h", imem_addr);
            end
            else begin
                fail_count = fail_count + 1;

                $display("[FAIL] Branch Taken");
                $display("       Branch PC      = %08h", branch_pc);
                $display("       Expected Target= %08h", expected_pc);
                $display("       Actual Target  = %08h", imem_addr);
            end

            branch_pending <= 1'b0;

        end

        //--------------------------------------------------
        // Capture branch decision
        //--------------------------------------------------
        if (br_taken_dbg) begin

            branch_pc <= pc_debug;

            case (imem_addr)

                // BEQ instruction address
                32'h00000028: expected_pc <= 32'h0000002C;

                // BNE instruction address
                32'h00000038: expected_pc <= 32'h0000003C;

                // BLT instruction address
                32'h00000044: expected_pc <= 32'h00000048;

                // BGE instruction address
                32'h00000054: expected_pc <= 32'h00000058;

                default: expected_pc <= 32'h00000000;

            endcase

            branch_pending <= 1'b1;

        end

    end

end
//////////////////////////////////////////////////////////
// FINAL SCOREBOARD REPORT
//////////////////////////////////////////////////////////

initial begin

    //--------------------------------------------------
    // Wait until reset is released
    //--------------------------------------------------

    wait (!rst);

    //--------------------------------------------------
    // Allow the branch program to complete
    //--------------------------------------------------

    repeat (80)
        @(posedge clk);

    //--------------------------------------------------
    // Print Report
    //--------------------------------------------------

    $display("");
    $display("==============================================");
    $display("      BRANCH CORE SANITY REPORT");
    $display("==============================================");
    $display("TOTAL TESTS   = %0d", total_tests);
    $display("TOTAL PASS    = %0d", pass_count);
    $display("TOTAL FAIL    = %0d", fail_count);
    $display("----------------------------------------------");
    $display("FUNCTIONAL COVERAGE = %0.2f%%",
             opcode_cov.get_coverage());
    $display("----------------------------------------------");

    if ((fail_count == 0) && (total_tests > 0))
        $display("BRANCH CORE SANITY : PASS");
    else
        $display("BRANCH CORE SANITY : FAIL");

    $display("==============================================");
    $display("");

    $finish;

end
//////////////////////////////////////////////////////////
// SAFETY TIMEOUT
//////////////////////////////////////////////////////////

initial begin

    //--------------------------------------------------
    // Timeout after 5 us
    //--------------------------------------------------

    #5000;

    $display("");
    $display("==============================================");
    $display("        BRANCH CORE SANITY TIMEOUT");
    $display("==============================================");
    $display("PC              = %08h", pc_debug);
    $display("INST            = %08h", inst_debug);
    $display("TOTAL TESTS     = %0d", total_tests);
    $display("TOTAL PASS      = %0d", pass_count);
    $display("TOTAL FAIL      = %0d", fail_count);
    $display("==============================================");
    $display("");

    $finish;
end
endmodule


