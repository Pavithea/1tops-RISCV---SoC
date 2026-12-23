`timescale 1ns/1ps

module tb_p08g_instruction_access_fault;

    localparam integer NUM_TESTS = 12;
    localparam integer EXPECTED_RETIRES = 8;
    localparam [31:0] NOP = 32'h00000013;

    reg clk;
    reg rst;

    reg timer_irq;
    reg software_irq;
    reg external_irq;

    wire        imem_req;
    wire [31:0] imem_addr;
    reg         imem_ready;
    reg  [31:0] imem_rdata;
    reg  [31:0] imem_resp_addr;
    reg         imem_error;

    wire        dmem_req;
    wire        dmem_wr;
    wire [31:0] dmem_addr;
    wire [2:0]  dmem_acc_mode;
    wire [31:0] dmem_wdata;
    reg         dmem_ready;
    reg  [31:0] dmem_rdata;
    reg         dmem_error;

    wire [31:0] pc_debug;
    wire [31:0] inst_debug;
    wire        rf_we;
    wire [4:0]  rf_waddr;
    wire [31:0] rf_wdata;
    wire        mem_we;
    wire        mem_re;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [31:0] mem_rdata;
    wire        br_taken_dbg;
    wire        trap_taken;
    wire [31:0] epc_debug;
    wire        timer_irq_dbg;
    wire        illegal_inst_dbg;

    reg [31:0] instr_mem    [0:NUM_TESTS-1];
    reg [31:0] expected_pc   [0:EXPECTED_RETIRES-1];
    reg        expected_rf_we[0:EXPECTED_RETIRES-1];
    reg [4:0]  expected_rd   [0:EXPECTED_RETIRES-1];
    reg [31:0] expected_data [0:EXPECTED_RETIRES-1];

    integer pass_count;
    integer fail_count;
    integer retire_count;
    integer timeout_count;
    integer trap_count;
    integer imem_fault_response_count;
    integer wrong_path_write_count;
    integer i;

    reg service_enable;
    reg monitor_enable;

    processor_soc dut (
        .clk              (clk),
        .rst              (rst),

        .timer_irq        (timer_irq),
        .software_irq     (software_irq),
        .external_irq     (external_irq),

        .imem_req         (imem_req),
        .imem_addr        (imem_addr),
        .imem_ready       (imem_ready),
        .imem_rdata       (imem_rdata),
        .imem_resp_addr   (imem_resp_addr),
        .imem_error       (imem_error),

        .dmem_req         (dmem_req),
        .dmem_wr          (dmem_wr),
        .dmem_addr        (dmem_addr),
        .dmem_acc_mode    (dmem_acc_mode),
        .dmem_wdata       (dmem_wdata),
        .dmem_ready       (dmem_ready),
        .dmem_rdata       (dmem_rdata),
        .dmem_error       (dmem_error),

        .pc_debug         (pc_debug),
        .inst_debug       (inst_debug),
        .rf_we            (rf_we),
        .rf_waddr         (rf_waddr),
        .rf_wdata         (rf_wdata),
        .mem_we           (mem_we),
        .mem_re           (mem_re),
        .mem_addr         (mem_addr),
        .mem_wdata        (mem_wdata),
        .mem_rdata        (mem_rdata),
        .br_taken_dbg     (br_taken_dbg),
        .trap_taken       (trap_taken),
        .epc_debug        (epc_debug),
        .timer_irq_dbg    (timer_irq_dbg),
        .illegal_inst_dbg (illegal_inst_dbg)
    );

    always #5 clk = ~clk;

    task automatic check;
        input condition;
        input [8*150-1:0] message;
        begin
            if (condition) begin
                pass_count = pass_count + 1;
                $display("[PASS][P08G] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P08G] %0s time=%0t pc=%08x inst=%08x rd=x%0d data=%08x",
                    message,
                    $time,
                    pc_debug,
                    inst_debug,
                    rf_waddr,
                    rf_wdata
                );
            end
        end
    endtask

    /*
     * Tagged instruction-memory responder.
     *
     * Fetch address 0x0c is completed with imem_error=1. The instruction
     * returned with an error is ignored by the core and must produce:
     *   mepc   = 0x0000000c
     *   mcause = 1
     *   mtval  = 0x0000000c
     */
    always @(negedge clk) begin
        if (rst || !service_enable) begin
            imem_ready     <= 1'b0;
            imem_rdata     <= NOP;
            imem_resp_addr <= 32'b0;
            imem_error     <= 1'b0;
        end
        else if (imem_req &&
                 imem_addr[1:0] == 2'b00 &&
                 (imem_addr >> 2) < NUM_TESTS) begin

            imem_ready     <= 1'b1;
            imem_resp_addr <= imem_addr;

            if (imem_addr == 32'h0000000c) begin
                imem_rdata <= 32'h12345678;
                imem_error <= 1'b1;

                imem_fault_response_count =
                    imem_fault_response_count + 1;

                $display(
                    "[IMEM-FAULT][P08G] pc=%08x error=1 time=%0t",
                    imem_addr,
                    $time
                );
            end
            else begin
                imem_rdata <= instr_mem[imem_addr >> 2];
                imem_error <= 1'b0;

                $display(
                    "[FETCH][P08G] pc=%08x inst=%08x time=%0t",
                    imem_addr,
                    instr_mem[imem_addr >> 2],
                    $time
                );
            end
        end
        else begin
            imem_ready     <= 1'b0;
            imem_rdata     <= NOP;
            imem_resp_addr <= 32'b0;
            imem_error     <= 1'b0;
        end
    end

    /*
     * Instruction access-fault exception scoreboard.
     *
     * The fetch at PC 0x0c completes with imem_error=1. The processor must
     * suppress all architectural effects for that fetch and redirect to mtvec.
     *
     * Expected:
     *   mepc   = 0x0000000c
     *   mcause = 1
     *   mtval  = 0x0000000c
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst) begin
            if (trap_taken) begin
                trap_count = trap_count + 1;

                $display(
                    "[TRAP][P08G] epc=%08x mepc=%08x mcause=%08x mtval=%08x time=%0t",
                    epc_debug,
                    dut.csr_reg_i.csr_mem[3],
                    dut.csr_reg_i.csr_mem[4],
                    dut.csr_reg_i.csr_mem[5],
                    $time
                );
            end

            if (dut.valid_MW) begin
                if (retire_count < EXPECTED_RETIRES) begin
                    $display(
                        "[RETIRE][P08G] index=%0d pc=%08x inst=%08x rf_we=%0b rd=x%0d data=%08x imem_fault=%0b time=%0t",
                        retire_count,
                        pc_debug,
                        inst_debug,
                        rf_we,
                        rf_waddr,
                        rf_wdata,
                        dut.imem_error_MW,
                        $time
                    );

                    check(
                        pc_debug === expected_pc[retire_count],
                        "Retired PC matches expected instruction-access-fault flow"
                    );

                    check(
                        rf_we === expected_rf_we[retire_count],
                        "Register write-enable matches expected instruction"
                    );

                    if (expected_pc[retire_count] != 32'h0000000c) begin
                        check(
                            inst_debug ===
                                instr_mem[expected_pc[retire_count] >> 2],
                            "Retired instruction matches expected program word"
                        );
                    end
                    else begin
                        check(
                            dut.imem_error_MW === 1'b1,
                            "Faulting retirement carries instruction-memory error"
                        );
                    end

                    if (expected_rf_we[retire_count]) begin
                        check(
                            rf_waddr === expected_rd[retire_count],
                            "Destination register is correct"
                        );

                        check(
                            rf_wdata === expected_data[retire_count],
                            "Register write-back data is correct"
                        );
                    end

                    if (pc_debug == 32'h00000010 ||
                        (rf_we && rf_waddr == 5'd3 &&
                         rf_wdata == 32'd99)) begin

                        wrong_path_write_count =
                            wrong_path_write_count + 1;
                        fail_count = fail_count + 1;

                        $display(
                            "[FAIL][P08G] Younger instruction committed after instruction fault pc=%08x rd=x%0d data=%08x",
                            pc_debug,
                            rf_waddr,
                            rf_wdata
                        );
                    end

                    retire_count = retire_count + 1;
                end
                else begin
                    fail_count = fail_count + 1;

                    $display(
                        "[FAIL][P08G] Unexpected extra retirement pc=%08x inst=%08x",
                        pc_debug,
                        inst_debug
                    );
                end
            end
        end
    end

    initial begin
        /*
         * 0x00: addi  x1,x0,0x20
         * 0x04: csrrw x0,mtvec,x1  -> mtvec=0x20
         * 0x08: addi  x2,x0,2
         * 0x0c: instruction fetch access fault
         * 0x10: addi  x3,x0,99     -> younger instruction; must flush
         *
         * Trap handler at mtvec=0x20:
         * 0x20: csrrs x4,mepc,x0   -> x4=0x0c
         * 0x24: csrrs x5,mcause,x0 -> x5=1
         * 0x28: csrrs x6,mtval,x0  -> x6=0x0c
         * 0x2c: addi  x7,x0,7      -> completion marker
         */

        instr_mem[0]  = 32'h02000093;
        instr_mem[1]  = 32'h30509073;
        instr_mem[2]  = 32'h00200113;
        instr_mem[3]  = NOP;          // responder injects imem_error here
        instr_mem[4]  = 32'h06300193;
        instr_mem[5]  = NOP;
        instr_mem[6]  = NOP;
        instr_mem[7]  = NOP;
        instr_mem[8]  = 32'h34102273;
        instr_mem[9]  = 32'h342022f3;
        instr_mem[10] = 32'h34302373;
        instr_mem[11] = 32'h00700393;

        expected_pc[0]    = 32'h00000000;
        expected_rf_we[0] = 1'b1;
        expected_rd[0]    = 5'd1;
        expected_data[0]  = 32'h00000020;

        expected_pc[1]    = 32'h00000004;
        expected_rf_we[1] = 1'b0;
        expected_rd[1]    = 5'd0;
        expected_data[1]  = 32'h00000000;

        expected_pc[2]    = 32'h00000008;
        expected_rf_we[2] = 1'b1;
        expected_rd[2]    = 5'd2;
        expected_data[2]  = 32'h00000002;

        expected_pc[3]    = 32'h0000000c;
        expected_rf_we[3] = 1'b0;
        expected_rd[3]    = 5'd0;
        expected_data[3]  = 32'h00000000;

        expected_pc[4]    = 32'h00000020;
        expected_rf_we[4] = 1'b1;
        expected_rd[4]    = 5'd4;
        expected_data[4]  = 32'h0000000c;

        expected_pc[5]    = 32'h00000024;
        expected_rf_we[5] = 1'b1;
        expected_rd[5]    = 5'd5;
        expected_data[5]  = 32'h00000001;

        expected_pc[6]    = 32'h00000028;
        expected_rf_we[6] = 1'b1;
        expected_rd[6]    = 5'd6;
        expected_data[6]  = 32'h0000000c;

        expected_pc[7]    = 32'h0000002c;
        expected_rf_we[7] = 1'b1;
        expected_rd[7]    = 5'd7;
        expected_data[7]  = 32'h00000007;
    end

    initial begin
        clk          = 1'b0;
        rst          = 1'b1;

        timer_irq    = 1'b0;
        software_irq = 1'b0;
        external_irq = 1'b0;

        imem_ready     = 1'b0;
        imem_rdata     = NOP;
        imem_resp_addr = 32'b0;
        imem_error     = 1'b0;

        dmem_ready = 1'b0;
        dmem_rdata = 32'b0;
        dmem_error = 1'b0;

        pass_count     = 0;
        fail_count     = 0;
        retire_count   = 0;
        timeout_count          = 0;
        trap_count             = 0;
        imem_fault_response_count = 0;
        wrong_path_write_count = 0;
        service_enable         = 1'b0;
        monitor_enable = 1'b0;

        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst = 1'b0;

        service_enable = 1'b1;
        monitor_enable = 1'b1;

        timeout_count = 0;

        while (retire_count < EXPECTED_RETIRES &&
               timeout_count < 120) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        service_enable = 1'b0;

        check(
            retire_count == EXPECTED_RETIRES,
            "All expected pre-trap and handler instructions completed"
        );

        check(
            trap_count == 1,
            "Exactly one instruction access-fault redirect occurred"
        );

        check(
            imem_fault_response_count == 1,
            "Exactly one instruction-memory fault response was injected"
        );

        check(
            wrong_path_write_count == 0,
            "Younger instruction after faulting fetch was flushed"
        );

        check(
            dut.csr_reg_i.csr_mem[2] === 32'h00000020,
            "mtvec contains handler address 0x20"
        );

        check(
            dut.csr_reg_i.csr_mem[3] === 32'h0000000c,
            "mepc contains faulting fetch PC 0x0c"
        );

        check(
            dut.csr_reg_i.csr_mem[4] === 32'h00000001,
            "mcause contains instruction access-fault cause 1"
        );

        check(
            dut.csr_reg_i.csr_mem[5] === 32'h0000000c,
            "mtval contains faulting instruction address 0x0c"
        );

        check(
            dut.reg_file_i.reg_mem[3] === 32'h00000000,
            "Younger instruction did not modify x3"
        );

        check(
            dmem_req === 1'b0,
            "Instruction access-fault test generated no data-memory request"
        );

        check(
            imem_addr === 32'h00000030,
            "Fetch PC reached address 0x30 after trap handler"
        );

        check(
            rf_we === 1'b1 &&
            rf_waddr === 5'd7 &&
            rf_wdata === 32'h00000007,
            "Trap handler completion marker was written"
        );

        $display("============================================================");
        $display("P08G INSTRUCTION ACCESS FAULT FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d EXPECTED=%0d",
            pass_count,
            fail_count,
            retire_count,
            EXPECTED_RETIRES
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display("[PASS][P08G] PROCESSOR INSTRUCTION ACCESS FAULT PASSED");
            $finish;
        end
        else begin
            $display("[FAIL][P08G] PROCESSOR INSTRUCTION ACCESS FAULT FAILED");
            $fatal(1);
        end
    end

    initial begin
        #20000;
        $display(
            "[FAIL][P08G] GLOBAL TIMEOUT pc=%08x inst=%08x retires=%0d",
            pc_debug,
            inst_debug,
            retire_count
        );
        $fatal(1);
    end

endmodule
