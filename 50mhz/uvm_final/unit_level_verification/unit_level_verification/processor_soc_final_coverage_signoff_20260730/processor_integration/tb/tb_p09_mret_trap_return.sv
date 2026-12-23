`timescale 1ns/1ps

module tb_p09_mret_trap_return;

    localparam integer NUM_TESTS = 13;
    localparam integer EXPECTED_RETIRES = 11;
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
    integer ecall_seen_count;
    integer mret_seen_count;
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
                $display("[PASS][P09] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P09] %0s time=%0t pc=%08x inst=%08x rd=x%0d data=%08x",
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
     * Zero-wait-state tagged instruction responder.
     *
     * The response is prepared on the negative edge and sampled by the DUT
     * on the following positive edge. This permits consecutive instructions
     * to enter the pipeline without deliberate TB bubbles.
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
            imem_rdata     <= instr_mem[imem_addr >> 2];
            imem_error     <= 1'b0;

            $display(
                "[FETCH][P09] pc=%08x inst=%08x time=%0t",
                imem_addr,
                instr_mem[imem_addr >> 2],
                $time
            );
        end
        else begin
            imem_ready     <= 1'b0;
            imem_rdata     <= NOP;
            imem_resp_addr <= 32'b0;
            imem_error     <= 1'b0;
        end
    end

    /*
     * ECALL trap-entry and MRET return scoreboard.
     *
     * ECALL at PC 0x0c traps to mtvec=0x20.
     * The handler changes mepc from 0x0c to 0x10 and executes MRET.
     * Execution must then resume at PC 0x10.
     *
     * Expected architectural PC flow:
     *   0x00, 0x04, 0x08, 0x0c,
     *   0x20, 0x24, 0x28, 0x2c, 0x30,
     *   0x10, 0x14
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst) begin
            if (trap_taken) begin
                trap_count = trap_count + 1;

                $display(
                    "[REDIRECT][P09] epc=%08x mepc=%08x mcause=%08x mstatus=%08x time=%0t",
                    epc_debug,
                    dut.csr_reg_i.csr_mem[3],
                    dut.csr_reg_i.csr_mem[4],
                    dut.csr_reg_i.csr_mem[0],
                    $time
                );
            end

            if (dut.is_ecall_MW)
                ecall_seen_count = ecall_seen_count + 1;

            if (dut.is_mret_MW)
                mret_seen_count = mret_seen_count + 1;

            if (dut.valid_MW) begin
                if (retire_count < EXPECTED_RETIRES) begin
                    $display(
                        "[RETIRE][P09] index=%0d pc=%08x inst=%08x rf_we=%0b rd=x%0d data=%08x ecall=%0b mret=%0b time=%0t",
                        retire_count,
                        pc_debug,
                        inst_debug,
                        rf_we,
                        rf_waddr,
                        rf_wdata,
                        dut.is_ecall_MW,
                        dut.is_mret_MW,
                        $time
                    );

                    check(
                        pc_debug === expected_pc[retire_count],
                        "Retired PC matches expected trap-return flow"
                    );

                    check(
                        inst_debug ===
                            instr_mem[expected_pc[retire_count] >> 2],
                        "Retired instruction matches expected program word"
                    );

                    check(
                        rf_we === expected_rf_we[retire_count],
                        "Register write-enable matches expected instruction"
                    );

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

                    retire_count = retire_count + 1;
                end
                else begin
                    fail_count = fail_count + 1;

                    $display(
                        "[FAIL][P09] Unexpected extra retirement pc=%08x inst=%08x",
                        pc_debug,
                        inst_debug
                    );
                end
            end
        end
    end

    initial begin
        /*
         * Main program:
         * 0x00: addi  x1,x0,0x20
         * 0x04: csrrw x0,mtvec,x1
         * 0x08: addi  x2,x0,2
         * 0x0c: ecall
         * 0x10: addi  x8,x0,8      -> resumed after MRET
         * 0x14: addi  x9,x0,9      -> continuation marker
         *
         * Trap handler:
         * 0x20: csrrs x4,mepc,x0   -> x4=0x0c
         * 0x24: addi  x4,x4,4      -> x4=0x10
         * 0x28: csrrw x0,mepc,x4   -> mepc=0x10
         * 0x2c: addi  x7,x0,7      -> handler marker
         * 0x30: mret               -> return to 0x10
         */

        instr_mem[0]  = 32'h02000093; // addi  x1,x0,0x20
        instr_mem[1]  = 32'h30509073; // csrrw x0,mtvec,x1
        instr_mem[2]  = 32'h00200113; // addi  x2,x0,2
        instr_mem[3]  = 32'h00000073; // ecall
        instr_mem[4]  = 32'h00800413; // addi  x8,x0,8
        instr_mem[5]  = 32'h00900493; // addi  x9,x0,9
        instr_mem[6]  = NOP;
        instr_mem[7]  = NOP;
        instr_mem[8]  = 32'h34102273; // csrrs x4,mepc,x0
        instr_mem[9]  = 32'h00420213; // addi  x4,x4,4
        instr_mem[10] = 32'h34121073; // csrrw x0,mepc,x4
        instr_mem[11] = 32'h00700393; // addi  x7,x0,7
        instr_mem[12] = 32'h30200073; // mret

        /*
         * Extend instruction memory for MRET at address 0x30.
         */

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
        expected_rd[5]    = 5'd4;
        expected_data[5]  = 32'h00000010;

        expected_pc[6]    = 32'h00000028;
        expected_rf_we[6] = 1'b0;
        expected_rd[6]    = 5'd0;
        expected_data[6]  = 32'h00000000;

        expected_pc[7]    = 32'h0000002c;
        expected_rf_we[7] = 1'b1;
        expected_rd[7]    = 5'd7;
        expected_data[7]  = 32'h00000007;

        expected_pc[8]    = 32'h00000030;
        expected_rf_we[8] = 1'b0;
        expected_rd[8]    = 5'd0;
        expected_data[8]  = 32'h00000000;

        expected_pc[9]    = 32'h00000010;
        expected_rf_we[9] = 1'b1;
        expected_rd[9]    = 5'd8;
        expected_data[9]  = 32'h00000008;

        expected_pc[10]    = 32'h00000014;
        expected_rf_we[10] = 1'b1;
        expected_rd[10]    = 5'd9;
        expected_data[10]  = 32'h00000009;
    end

    /*
     * MRET is fetched separately because address 0x30 is index 12.
     */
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
        ecall_seen_count       = 0;
        mret_seen_count        = 0;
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

        /*
         * Allow the final retired register write and monitor updates
         * to settle before checking architectural state.
         */
        @(negedge clk);

        check(
            retire_count == EXPECTED_RETIRES,
            "All expected trap, handler, MRET and resumed instructions completed"
        );

        check(
            trap_count == 2,
            "Exactly two redirect pulses occurred: ECALL entry and MRET return"
        );

        check(
            ecall_seen_count >= 1,
            "ECALL condition was observed"
        );

        check(
            mret_seen_count >= 1,
            "MRET condition was observed"
        );

        check(
            dut.csr_reg_i.csr_mem[3] === 32'h00000010,
            "Handler updated mepc to resume address 0x10"
        );

        check(
            dut.csr_reg_i.csr_mem[4] === 32'h0000000b,
            "mcause retains Machine-mode ECALL cause 11"
        );

        check(
            dut.csr_reg_i.csr_mem[5] === 32'h00000000,
            "mtval remains zero for ECALL"
        );

        check(
            dut.csr_reg_i.csr_mem[0][3] === 1'b0,
            "MRET restored mstatus.MIE to the pre-trap value zero"
        );

        check(
            dut.csr_reg_i.csr_mem[0][7] === 1'b1,
            "MRET set mstatus.MPIE to one"
        );

        check(
            dut.reg_file_i.reg_mem[8] === 32'h00000008,
            "Execution resumed at PC 0x10 after MRET"
        );

        check(
            dut.reg_file_i.reg_mem[9] === 32'h00000009,
            "Execution continued normally after MRET"
        );

        check(
            dmem_req === 1'b0,
            "MRET test generated no data-memory request"
        );

        $display("============================================================");
        $display("P09 MRET TRAP RETURN FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d EXPECTED=%0d",
            pass_count,
            fail_count,
            retire_count,
            EXPECTED_RETIRES
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display("[PASS][P09] PROCESSOR MRET TRAP RETURN PASSED");
            $finish;
        end
        else begin
            $display("[FAIL][P09] PROCESSOR MRET TRAP RETURN FAILED");
            $fatal(1);
        end
    end

    initial begin
        #20000;
        $display(
            "[FAIL][P09] GLOBAL TIMEOUT pc=%08x inst=%08x retires=%0d",
            pc_debug,
            inst_debug,
            retire_count
        );
        $fatal(1);
    end

endmodule
