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
// INTERRUPT SCOREBOARD SIGNALS
//////////////////////////////////////////////////////////
logic sw_irq_pending;
logic ext_irq_pending;
logic trap_taken_d;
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
// CLOCK GENERATION
//////////////////////////////////////////////////////////

initial begin
    clk = 0;
    forever #(CLK_PERIOD/2) clk = ~clk;
end
//////////////////////////////////////////////////////////
// RESET GENERATION
//////////////////////////////////////////////////////////

initial begin

    //--------------------------------------------------
    // Assert Reset
    //--------------------------------------------------

    rst = 1'b1;

    timer_irq      = 1'b0;
    software_irq   = 1'b0;
    external_irq   = 1'b0;

    //--------------------------------------------------
    // Initialize Scoreboard Signals
    //--------------------------------------------------

    sw_irq_pending  = 1'b0;
    ext_irq_pending = 1'b0;
    trap_taken_d    = 1'b0;

    total_tests = 0;
    pass_count  = 0;
    fail_count  = 0;

    //--------------------------------------------------
    // Hold Reset
    //--------------------------------------------------

    #(5*CLK_PERIOD);

    //--------------------------------------------------
    // Release Reset
    //--------------------------------------------------

    rst = 1'b0;

    $display("");
    $display("==========================================");
    $display("      RV32I INTERRUPT VERIFICATION TEST");
    $display("==========================================");
    $display("[%0t] RESET RELEASED", $time);
    $display("");

end
//////////////////////////////////////////////////////////
// INSTRUCTION MEMORY INITIALIZATION
//////////////////////////////////////////////////////////

initial begin

    for(i=0;i<256;i=i+1)
        instruction_mem[i]=32'h00000013;
//////////////////////////////////////////////////////
// INTERRUPT TEST PROGRAM
//////////////////////////////////////////////////////

// x1 = 5
instruction_mem[0] = 32'h00500093;   // ADDI x1,x0,5

// x2 = 10
instruction_mem[1] = 32'h00A00113;   // ADDI x2,x0,10

// x3 = x1+x2 =15
instruction_mem[2] = 32'h002081B3;   // ADD x3,x1,x2

// x4 = x3+x2
instruction_mem[3] = 32'h00218233;   // ADD x4,x3,x2

// x5 = x4+x1
instruction_mem[4] = 32'h001202B3;   // ADD x5,x4,x1

// Keep processor running
instruction_mem[5]  = 32'h00000013;
instruction_mem[6]  = 32'h00000013;
instruction_mem[7]  = 32'h00000013;
instruction_mem[8]  = 32'h00000013;
instruction_mem[9]  = 32'h00000013;
instruction_mem[10] = 32'h00000013;
instruction_mem[11] = 32'h00000013;
instruction_mem[12] = 32'h00000013;
instruction_mem[13] = 32'h00000013;
instruction_mem[14] = 32'h00000013;
instruction_mem[15] = 32'h00000013;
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
//////////////////////////////////////////////////////////

always_comb begin

    dmem_rdata = 32'h00000000;

    if (dmem_req && !dmem_wr &&
        (dmem_addr < 32'd1024)) begin

        case (dmem_acc_mode)

        //--------------------------------------------------
        // LB
        //--------------------------------------------------
        3'b000: begin

            dmem_rdata = {
                {24{data_mem_byte[dmem_addr][7]}},
                data_mem_byte[dmem_addr]
            };

        end

        //--------------------------------------------------
        // LH
        //--------------------------------------------------
        3'b001: begin

            dmem_rdata = {
                {16{data_mem_byte[dmem_addr+1][7]}},
                data_mem_byte[dmem_addr+1],
                data_mem_byte[dmem_addr]
            };

        end

        //--------------------------------------------------
        // LW
        //--------------------------------------------------
        3'b010: begin

            dmem_rdata = {
                data_mem_byte[dmem_addr+3],
                data_mem_byte[dmem_addr+2],
                data_mem_byte[dmem_addr+1],
                data_mem_byte[dmem_addr]
            };

        end

        //--------------------------------------------------
        // LBU
        //--------------------------------------------------
        3'b011: begin

            dmem_rdata = {
                24'h000000,
                data_mem_byte[dmem_addr]
            };

        end

        //--------------------------------------------------
        // LHU
        //--------------------------------------------------
        3'b100: begin

            dmem_rdata = {
                16'h0000,
                data_mem_byte[dmem_addr+1],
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

        dmem_ready <= 1'b0;
        dmem_error <= 1'b0;

        if (dmem_req) begin

            if (dmem_addr < 32'd1024) begin

                //--------------------------------------------------
                // STORE
                //--------------------------------------------------

                if (dmem_wr) begin

                    case (dmem_acc_mode)

                    //----------------------------------------------
                    // SB
                    //----------------------------------------------
                    3'b000: begin

                        data_mem_byte[dmem_addr]
                            <= dmem_wdata[7:0];

                    end

                    //----------------------------------------------
                    // SH
                    //----------------------------------------------
                    3'b001: begin

                        data_mem_byte[dmem_addr]
                            <= dmem_wdata[7:0];

                        data_mem_byte[dmem_addr+1]
                            <= dmem_wdata[15:8];

                    end

                    //----------------------------------------------
                    // SW
                    //----------------------------------------------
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

                end

                dmem_ready <= 1'b1;

            end
            else begin

                dmem_error <= 1'b1;

            end

        end

    end

end
//////////////////////////////////////////////////////////
// INTERRUPT STIMULUS
//////////////////////////////////////////////////////////

initial begin

    //--------------------------------------------------
    // Wait until processor comes out of reset
    //--------------------------------------------------

    wait(!rst);

    //--------------------------------------------------
    // Wait for program execution
    //--------------------------------------------------

    repeat(10) @(posedge clk);

    //////////////////////////////////////////////////////
    // TIMER INTERRUPT
    //////////////////////////////////////////////////////

    $display("");
    $display("==========================================");
    $display("GENERATING TIMER INTERRUPT");
    $display("==========================================");

    timer_irq = 1'b1;

    @(posedge clk);

    timer_irq = 1'b0;

    //--------------------------------------------------
    // Wait for interrupt servicing
    //--------------------------------------------------

    repeat(10) @(posedge clk);

    //////////////////////////////////////////////////////
    // SOFTWARE INTERRUPT
    //////////////////////////////////////////////////////

    $display("");
    $display("==========================================");
    $display("GENERATING SOFTWARE INTERRUPT");
    $display("==========================================");

    software_irq = 1'b1;
    sw_irq_pending = 1'b1;
    @(posedge clk);

    software_irq = 1'b0;

    //--------------------------------------------------
    // Wait for interrupt servicing
    //--------------------------------------------------

    repeat(10) @(posedge clk);

    //////////////////////////////////////////////////////
    // EXTERNAL INTERRUPT
    //////////////////////////////////////////////////////

    $display("");
    $display("==========================================");
    $display("GENERATING EXTERNAL INTERRUPT");
    $display("==========================================");

    external_irq = 1'b1;
    ext_irq_pending = 1'b1;
    @(posedge clk);

    external_irq = 1'b0;

    //--------------------------------------------------
    // Wait for processor to complete
    //--------------------------------------------------

    repeat(20) @(posedge clk);

end
//////////////////////////////////////////////////////////
// INTERRUPT MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        //--------------------------------------------------
        // General Debug
        //--------------------------------------------------

        $display("==========================================================");
        $display("TIME        : %0t",$time);
        $display("PC          : %08h",pc_debug);
        $display("INST        : %08h",inst_debug);

        //--------------------------------------------------
        // Register Write
        //--------------------------------------------------

        if (rf_we)

            $display("RF WRITE    : x%0d <= %08h",
                     rf_waddr,
                     rf_wdata);

        //--------------------------------------------------
        // Memory Write
        //--------------------------------------------------

        if (mem_we)

            $display("MEM WRITE   : ADDR=%08h DATA=%08h",
                     mem_addr,
                     mem_wdata);

        //--------------------------------------------------
        // Memory Read
        //--------------------------------------------------

        if (mem_re)

            $display("MEM READ    : ADDR=%08h DATA=%08h",
                     mem_addr,
                     mem_rdata);

        //--------------------------------------------------
        // Timer Interrupt
        //--------------------------------------------------

        if (timer_irq_dbg)

            $display("[TIMER IRQ DETECTED]");

        //--------------------------------------------------
        // Trap
        //--------------------------------------------------

        if (trap_taken)

            $display("[TRAP TAKEN] EPC = %08h",
                     epc_debug);

        //--------------------------------------------------
        // Illegal Instruction
        //--------------------------------------------------

        if (illegal_inst_dbg)

            $display("[ILLEGAL INSTRUCTION]");

    end

end
//////////////////////////////////////////////////////////
// TRAP MONITOR
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        if (trap_taken) begin

            $display("");
            $display("==========================================");
            $display("TRAP DETECTED");
            $display("==========================================");
            $display("TIME          = %0t", $time);
            $display("trap_taken    = %0b", trap_taken);
            $display("timer_irq_dbg = %0b", timer_irq_dbg);
            $display("software_irq  = %0b", software_irq);
            $display("external_irq  = %0b", external_irq);
            $display("EPC           = %08h", epc_debug);
            $display("PC            = %08h", pc_debug);
            $display("INST          = %08h", inst_debug);
            $display("==========================================");
            $display("");

        end

    end

end
//////////////////////////////////////////////////////////
// TRAP SIGNAL TRACE
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (!rst) begin

        $display("[IRQ] timer=%0b sw=%0b ext=%0b trap=%0b epc=%08h",
                 timer_irq_dbg,
                 software_irq,
                 external_irq,
                 trap_taken,
                 epc_debug);

    end

end
//////////////////////////////////////////////////////////
// INTERRUPT SCOREBOARD
//////////////////////////////////////////////////////////

always @(posedge clk) begin

    if (rst) begin

        trap_taken_d   <= 1'b0;
        sw_irq_pending <= 1'b0;
        ext_irq_pending <= 1'b0;

    end
    else begin

        //--------------------------------------------------
        // Detect rising edge of trap_taken
        //--------------------------------------------------

        if (trap_taken && !trap_taken_d) begin

            //--------------------------------------------------
            // EPC Verification
            //--------------------------------------------------

            total_tests = total_tests + 1;

            if (epc_debug != 32'h00000000) begin

                pass_count = pass_count + 1;

                $display("[PASS] EPC CAPTURED = %08h",
                         epc_debug);

            end
            else begin

                fail_count = fail_count + 1;

                $display("[FAIL] EPC NOT CAPTURED");

            end

            //--------------------------------------------------
            // Timer Interrupt
            //--------------------------------------------------

            if (timer_irq_dbg) begin

                total_tests = total_tests + 1;

                pass_count = pass_count + 1;

                $display("[PASS] TIMER INTERRUPT");

            end

            //--------------------------------------------------
            // Software Interrupt
            //--------------------------------------------------

            if (sw_irq_pending) begin

                total_tests = total_tests + 1;

                pass_count = pass_count + 1;

                sw_irq_pending <= 1'b0;

                $display("[PASS] SOFTWARE INTERRUPT");

            end

            //--------------------------------------------------
            // External Interrupt
            //--------------------------------------------------

            if (ext_irq_pending) begin

                total_tests = total_tests + 1;

                pass_count = pass_count + 1;

                ext_irq_pending <= 1'b0;

                $display("[PASS] EXTERNAL INTERRUPT");

            end

        end

        //--------------------------------------------------
        // Save previous trap state
        //--------------------------------------------------

        trap_taken_d <= trap_taken;

    end

end
//////////////////////////////////////////////////////////
// FINAL TEST SUMMARY
//////////////////////////////////////////////////////////

initial begin

    //--------------------------------------------------
    // Wait until all interrupt tests complete
    //--------------------------------------------------

    wait(total_tests >= 4);

    #20;

    $display("");
    $display("========================================");
    $display("INTERRUPT TEST SUMMARY");
    $display("========================================");
    $display("TOTAL TESTS : %0d", total_tests);
    $display("PASS        : %0d", pass_count);
    $display("FAIL        : %0d", fail_count);
    $display("========================================");

    $finish;

end
//////////////////////////////////////////////////////////
// SIMULATION TIMEOUT
//////////////////////////////////////////////////////////

initial begin

    #5000;

    $display("");
    $display("========================================");
    $display("SIMULATION TIMEOUT");
    $display("========================================");

    $finish;

end
endmodule
