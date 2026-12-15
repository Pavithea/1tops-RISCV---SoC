`timescale 1ns/1ps
module tb_hazard;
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
logic write_done;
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
// HAZARD SCOREBOARD
//////////////////////////////////////////////////////////

integer total_tests;
integer pass_count;
integer fail_count;

logic [4:0]  prev_rd;
logic [31:0] prev_data;
logic        prev_rf_we;
logic mem_we_d;
logic hazard_detected;
logic forwarding_pass;
logic stall_detected;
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
        bins LUI      = {7'b0110111};
        bins AUIPC    = {7'b0010111};
        bins JAL      = {7'b1101111};
        bins JALR     = {7'b1100111};
        bins BRANCH   = {7'b1100011};
        bins LOAD     = {7'b0000011};
        bins STORE    = {7'b0100011};
        bins OP_IMM   = {7'b0010011};
        bins OP       = {7'b0110011};
    }
branch_taken_cp : coverpoint br_taken_dbg
{
    bins taken     = {1'b1};
    bins not_taken = {1'b0};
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

    prev_rd         = 5'd0;
    prev_data       = 32'h00000000;
    prev_rf_we      = 1'b0;

    hazard_detected = 1'b0;
    forwarding_pass = 1'b0;
    stall_detected  = 1'b0;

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
    mem_we_d = 1'b0;
    //--------------------------------------------------
    // Hold reset for 5 clock cycles
    //--------------------------------------------------

    repeat (5)
        @(posedge clk);

    rst = 1'b0;

    $display("");
    $display("============================================");
    $display("      RV32I HAZARD VERIFICATION TEST");
    $display("============================================");
    $display("[%0t] RESET RELEASED", $time);
    $display("============================================");
    $display("");

end
//////////////////////////////////////////////////////////
// RV32I HAZARD INSTRUCTION MEMORY INITIALIZATION
//////////////////////////////////////////////////////////

initial begin

    //--------------------------------------------------
    // Default all instructions to NOP
    //--------------------------------------------------

    for (i = 0; i < 256; i = i + 1)
        instruction_mem[i] = 32'h00000013;

    //////////////////////////////////////////////////////
    // TEST 1 : Initialize Registers
    //////////////////////////////////////////////////////

    instruction_mem[0] = 32'h00500093;
    // ADDI x1, x0, 5

    instruction_mem[1] = 32'h00A00113;
    // ADDI x2, x0, 10

    //////////////////////////////////////////////////////
    // TEST 2 : RAW Hazard
    //////////////////////////////////////////////////////

    instruction_mem[2] = 32'h002081B3;
    // ADD x3, x1, x2
    // x3 = 15

    instruction_mem[3] = 32'h40118233;
    // SUB x4, x3, x1
    // RAW dependency on x3
    // Expected x4 = 10

    //////////////////////////////////////////////////////
    // TEST 3 : Back-to-Back RAW
    //////////////////////////////////////////////////////

    instruction_mem[4] = 32'h004202B3;
    // ADD x5, x4, x4
    // x5 = 20

    instruction_mem[5] = 32'h00528333;
    // ADD x6, x5, x5
    // x6 = 40

    //////////////////////////////////////////////////////
    // TEST 4 : Store
    //////////////////////////////////////////////////////

    instruction_mem[6] = 32'h00602023;
    // SW x6,0(x0)

    //////////////////////////////////////////////////////
    // TEST 5 : Load
    //////////////////////////////////////////////////////

    instruction_mem[7] = 32'h00002383;
    // LW x7,0(x0)

    //////////////////////////////////////////////////////
    // TEST 6 : Load-Use Hazard
    //////////////////////////////////////////////////////

    instruction_mem[8] = 32'h00738433;
    // ADD x8,x7,x7
    // Immediate dependency on loaded value

    //////////////////////////////////////////////////////
    // TEST 7 : Forwarding
    //////////////////////////////////////////////////////

    instruction_mem[9] = 32'h008404B3;
    // ADD x9,x8,x8

    instruction_mem[10] = 32'h00948533;
    // ADD x10,x9,x9

    //////////////////////////////////////////////////////
    // TEST 8 : Final Dependency
    //////////////////////////////////////////////////////

    instruction_mem[11] = 32'h00A505B3;
    // ADD x11,x10,x10

    //////////////////////////////////////////////////////
    // End Program
    //////////////////////////////////////////////////////

    instruction_mem[12] = 32'h00000013;
    instruction_mem[13] = 32'h00000013;
    instruction_mem[14] = 32'h00000013;

end
//////////////////////////////////////////////////////////
// INSTRUCTION MEMORY RESPONSE MODEL
//////////////////////////////////////////////////////////

initial begin

    imem_ready     = 1'b0;
    imem_rdata     = 32'h00000013;
    imem_resp_addr = 32'h00000000;
    imem_error     = 1'b0;

    // Wait until reset is released
    wait (!rst);

    forever begin

        @(posedge clk);

        //--------------------------------------------------
        // Default outputs
        //--------------------------------------------------

        imem_ready = 1'b0;
        imem_error = 1'b0;

        //--------------------------------------------------
        // Instruction Fetch
        //--------------------------------------------------

        if (imem_req) begin

            imem_resp_addr = imem_addr;

            if (imem_addr < (256*4))
                imem_rdata = instruction_mem[imem_addr[9:2]];
            else
                imem_rdata = 32'h00000013;

            //--------------------------------------------------
            // Debug Fetch
            //--------------------------------------------------

            $display(
                "[IMEM] PC=%h INDEX=%0d INST=%h",
                imem_addr,
                imem_addr[9:2],
                imem_rdata
            );

            //--------------------------------------------------
            // Ready Pulse
            //--------------------------------------------------

            imem_ready = 1'b1;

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
        write_done <= 1'b0;

    end
    else begin

        //--------------------------------------------------
        // Default
        //--------------------------------------------------

        dmem_ready <= 1'b0;
        dmem_error <= 1'b0;

        //--------------------------------------------------
        // Debug
        //--------------------------------------------------

        $display("[DMEM] req=%0b wr=%0b ready=%0b write_done=%0b addr=%h",
                 dmem_req,
                 dmem_wr,
                 dmem_ready,
                 write_done,
                 dmem_addr);

        //--------------------------------------------------
        // Memory Request
        //--------------------------------------------------

        if (dmem_req) begin

            //--------------------------------------------------
            // Valid Address
            //--------------------------------------------------

            if (dmem_addr < 32'd1024) begin

                //--------------------------------------------------
                // STORE (Accept only once)
                //--------------------------------------------------

                if (dmem_wr && !write_done) begin

                    case (dmem_acc_mode)

                        //------------------------------------------
                        // SB
                        //------------------------------------------

                        3'b000:
                            data_mem_byte[dmem_addr]
                                <= dmem_wdata[7:0];

                        //------------------------------------------
                        // SH
                        //------------------------------------------

                        3'b001: begin

                            data_mem_byte[dmem_addr]
                                <= dmem_wdata[7:0];

                            data_mem_byte[dmem_addr+1]
                                <= dmem_wdata[15:8];

                        end

                        //------------------------------------------
                        // SW
                        //------------------------------------------

                        3'b010: begin

                            data_mem_byte[dmem_addr]
                                <= dmem_wdata[7:0];

                            data_mem_byte[dmem_addr+1]
                                <= dmem_wdata[15:8];

                            data_mem_byte[dmem_addr+2]
                                <= dmem_wdata[23:16];

                            data_mem_byte[dmem_addr+3]
                                <= dmem_wdata[31:24];

                        end

                    endcase

                    $display("[MEM WRITE] ADDR=%h DATA=%h",
                              dmem_addr,
                              dmem_wdata);

                    write_done <= 1'b1;
                    dmem_ready <= 1'b1;

                end

                //--------------------------------------------------
                // LOAD
                //--------------------------------------------------

                else if (!dmem_wr) begin

                    dmem_ready <= 1'b1;

                end

            end

            //--------------------------------------------------
            // Invalid Address
            //--------------------------------------------------

            else begin

                dmem_ready <= 1'b1;
                dmem_error <= 1'b1;

            end

        end

        //--------------------------------------------------
        // Ready for next transaction
        //--------------------------------------------------

        if (!dmem_req)
            write_done <= 1'b0;

    end

end
//////////////////////////////////////////////////////////
// HAZARD MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        $display("==========================================================");
        $display("TIME        : %0t", $time);
        $display("PC          : %08h", pc_debug);
        $display("INST        : %08h", inst_debug);

        //--------------------------------------------------
        // Register Write Back
        //--------------------------------------------------

        if (rf_we) begin

            $display("RF WRITE    : x%0d <= %08h",
                     rf_waddr,
                     rf_wdata);

        end

        //--------------------------------------------------
        // Memory Write
        //--------------------------------------------------

       // if (mem_we ) begin
       
          if (mem_we && !mem_we_d) begin

            $display("MEM WRITE   : ADDR=%08h DATA=%08h",
                     mem_addr,
                     mem_wdata);

        end

        //--------------------------------------------------
        // Memory Read
        //--------------------------------------------------

        if (mem_re) begin

            $display("MEM READ    : ADDR=%08h DATA=%08h",
                     mem_addr,
                     mem_rdata);

        end

        //--------------------------------------------------
        // Hazard Detection
        //--------------------------------------------------

        if (prev_rf_we &&
            (prev_rd != 5'd0) &&
            (rf_we) &&
            (rf_waddr == prev_rd)) begin

            hazard_detected <= 1'b1;

            $display("***** RAW HAZARD DETECTED *****");
            $display("Previous RD : x%0d", prev_rd);
            $display("Current RD  : x%0d", rf_waddr);

        end
        else begin

            hazard_detected <= 1'b0;

        end
        //--------------------------------------------------
        // Save Current Register Write
        //--------------------------------------------------

        prev_rd    <= rf_waddr;
        prev_data  <= rf_wdata;
        prev_rf_we <= rf_we;

        //--------------------------------------------------
        // Save Previous Memory Write Enable
        //--------------------------------------------------

        mem_we_d <= mem_we;

    end

end
//////////////////////////////////////////////////////////
// HAZARD SCOREBOARD
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst && rf_we) begin

        total_tests = total_tests + 1;

        case (rf_waddr)

        //////////////////////////////////////////////////////
        // x1 = 5
        //////////////////////////////////////////////////////
        5'd1: begin
            if (rf_wdata == 32'd5) begin
                pass_count = pass_count + 1;
                $display("[PASS] x1 = %0d", rf_wdata);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x1 Expected=5 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x2 = 10
        //////////////////////////////////////////////////////
        5'd2: begin
            if (rf_wdata == 32'd10) begin
                pass_count = pass_count + 1;
                $display("[PASS] x2 = %0d", rf_wdata);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x2 Expected=10 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x3 = 15
        //////////////////////////////////////////////////////
        5'd3: begin
            if (rf_wdata == 32'd15) begin
                pass_count = pass_count + 1;
                $display("[PASS] RAW Hazard (x3=15)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] RAW Hazard x3 Expected=15 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x4 = 10
        //////////////////////////////////////////////////////
        5'd4: begin
            if (rf_wdata == 32'd10) begin
                pass_count = pass_count + 1;
                $display("[PASS] RAW Hazard (x4=10)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x4 Expected=10 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x5 = 20
        //////////////////////////////////////////////////////
        5'd5: begin
            if (rf_wdata == 32'd20) begin
                pass_count = pass_count + 1;
                $display("[PASS] Forwarding (x5=20)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x5 Expected=20 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x6 = 40
        //////////////////////////////////////////////////////
        5'd6: begin
            if (rf_wdata == 32'd40) begin
                pass_count = pass_count + 1;
                $display("[PASS] Forwarding (x6=40)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x6 Expected=40 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x7 = 40
        //////////////////////////////////////////////////////
        5'd7: begin
            if (rf_wdata == 32'd40) begin
                pass_count = pass_count + 1;
                $display("[PASS] Load (x7=40)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x7 Expected=40 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x8 = 80
        //////////////////////////////////////////////////////
        5'd8: begin
            if (rf_wdata == 32'd80) begin
                pass_count = pass_count + 1;
                $display("[PASS] Load-Use Hazard (x8=80)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x8 Expected=80 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x9 = 160
        //////////////////////////////////////////////////////
        5'd9: begin
            if (rf_wdata == 32'd160) begin
                pass_count = pass_count + 1;
                $display("[PASS] Forwarding Chain (x9=160)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x9 Expected=160 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x10 = 320
        //////////////////////////////////////////////////////
        5'd10: begin
            if (rf_wdata == 32'd320) begin
                pass_count = pass_count + 1;
                $display("[PASS] Forwarding Chain (x10=320)");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x10 Expected=320 Actual=%0d", rf_wdata);
            end
        end

        //////////////////////////////////////////////////////
        // x11 = 640
        //////////////////////////////////////////////////////
        5'd11: begin
            if (rf_wdata == 32'd640) begin
                pass_count = pass_count + 1;
                $display("[PASS] Hazard Verification Complete");
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] x11 Expected=640 Actual=%0d", rf_wdata);
            end
        end

        default: begin
            total_tests = total_tests - 1;
        end

        endcase

    end

end 
initial begin
    wait(total_tests >= 11);

    #20;

    $display("");
    $display("========================================");
    $display("HAZARD TEST SUMMARY");
    $display("========================================");
    $display("TOTAL TESTS : %0d", total_tests);
    $display("PASS        : %0d", pass_count);
    $display("FAIL        : %0d", fail_count);
    $display("========================================");

    $finish;
end
initial begin

    #5000;

    $display("");
    $display("========================================");
    $display("SIMULATION TIMEOUT");
    $display("========================================");

    $finish;

end
endmodule
