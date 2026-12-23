`timescale 1ns/1ps

module tb_p10b_software_interrupt_mret;

    localparam integer NUM_TESTS = 20;
    localparam integer EXPECTED_RETIRES = 13;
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
    integer software_irq_taken_count;
    integer mret_seen_count;
    integer wrong_path_write_count;
    integer i;

    reg service_enable;
    reg monitor_enable;
    reg software_irq_issued;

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
                $display("[PASS][P10B] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P10B] %0s time=%0t pc=%08x inst=%08x rd=x%0d data=%08x",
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
                "[FETCH][P10B] pc=%08x inst=%08x time=%0t",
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
     * Machine software interrupt and MRET scoreboard.
     *
     * Main code enables mie.MSIE and mstatus.MIE.
     * The testbench asserts software_irq after PC 0x14 retires.
     * The oldest unretired instruction is then PC 0x18, so mepc must be 0x18.
     *
     * Expected flow:
     *   0x00, 0x04, 0x08, 0x0c, 0x10, 0x14,
     *   0x40, 0x44, 0x48, 0x4c,
     *   0x18, 0x1c
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst) begin
            /*
             * Assert the software source only after all interrupt CSRs
             * have been configured.
             */
            if (!software_irq_issued &&
                dut.valid_MW &&
                pc_debug == 32'h00000014) begin

                software_irq        = 1'b1;
                software_irq_issued = 1'b1;

                $display(
                    "[IRQ_ASSERT][P10B] software_irq asserted after setup time=%0t",
                    $time
                );
            end

            /*
             * software_irq_taken_MW is combinational. Count its first assertion,
             * but keep the level-sensitive IRQ high until trap_taken confirms
             * that the CSR state and redirect were captured.
             */
            if (dut.software_irq_taken_MW &&
                software_irq_taken_count == 0) begin

                software_irq_taken_count =
                    software_irq_taken_count + 1;

                $display(
                    "[IRQ_ACCEPT][P10B] software interrupt selected time=%0t",
                    $time
                );
            end

            if (trap_taken) begin
                trap_count = trap_count + 1;

                $display(
                    "[REDIRECT][P10B] epc=%08x mepc=%08x mcause=%08x mstatus=%08x time=%0t",
                    epc_debug,
                    dut.csr_reg_i.csr_mem[3],
                    dut.csr_reg_i.csr_mem[4],
                    dut.csr_reg_i.csr_mem[0],
                    $time
                );

                /*
                 * Clear the external software source only after the software trap
                 * has entered and mcause has been captured.
                 */
                if (software_irq &&
                    dut.csr_reg_i.csr_mem[4] === 32'h80000003) begin
                    software_irq = 1'b0;

                    $display(
                        "[IRQ_CLEAR][P10B] software_irq cleared after trap entry time=%0t",
                        $time
                    );
                end
            end

            if (dut.is_mret_MW)
                mret_seen_count = mret_seen_count + 1;

            if (dut.valid_MW) begin
                if (retire_count < EXPECTED_RETIRES) begin
                    $display(
                        "[RETIRE][P10B] index=%0d pc=%08x inst=%08x rf_we=%0b rd=x%0d data=%08x software_taken=%0b mret=%0b time=%0t",
                        retire_count,
                        pc_debug,
                        inst_debug,
                        rf_we,
                        rf_waddr,
                        rf_wdata,
                        dut.software_irq_taken_MW,
                        dut.is_mret_MW,
                        $time
                    );

                    check(
                        pc_debug === expected_pc[retire_count],
                        "Retired PC matches expected software-interrupt flow"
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
                        "[FAIL][P10B] Unexpected extra retirement pc=%08x inst=%08x",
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
         * 0x00: addi  x1,x0,0x40
         * 0x04: csrrw x0,mtvec,x1
         * 0x08: addi  x2,x0,0x08
         * 0x0c: csrrw x0,mie,x2       -> MTIE=1
         * 0x10: addi  x3,x0,8
         * 0x14: csrrw x0,mstatus,x3   -> MIE=1
         * 0x18: addi  x8,x0,8         -> resume here
         * 0x1c: addi  x9,x0,9
         *
         * Handler at mtvec=0x40:
         * 0x40: csrrs x4,mepc,x0
         * 0x44: csrrs x5,mcause,x0
         * 0x48: csrrs x6,mtval,x0
         * 0x4c: mret
         */

        for (i = 0; i < NUM_TESTS; i = i + 1)
            instr_mem[i] = NOP;

        instr_mem[0]  = 32'h04000093; // addi x1,x0,0x40
        instr_mem[1]  = 32'h30509073; // csrrw x0,mtvec,x1
        instr_mem[2]  = 32'h00800113; // addi x2,x0,0x08
        instr_mem[3]  = 32'h30411073; // csrrw x0,mie,x2
        instr_mem[4]  = 32'h00800193; // addi x3,x0,8
        instr_mem[5]  = 32'h30019073; // csrrw x0,mstatus,x3
        instr_mem[6]  = 32'h00800413; // addi x8,x0,8
        instr_mem[7]  = 32'h00900493; // addi x9,x0,9

        instr_mem[16] = 32'h34102273; // csrrs x4,mepc,x0
        instr_mem[17] = 32'h342022f3; // csrrs x5,mcause,x0
        instr_mem[18] = 32'h34302373; // csrrs x6,mtval,x0
        instr_mem[19] = 32'h30200073; // mret

        expected_pc[0]    = 32'h00000000;
        expected_rf_we[0] = 1'b1;
        expected_rd[0]    = 5'd1;
        expected_data[0]  = 32'h00000040;

        expected_pc[1]    = 32'h00000004;
        expected_rf_we[1] = 1'b0;
        expected_rd[1]    = 5'd0;
        expected_data[1]  = 32'h00000000;

        expected_pc[2]    = 32'h00000008;
        expected_rf_we[2] = 1'b1;
        expected_rd[2]    = 5'd2;
        expected_data[2]  = 32'h00000008;

        expected_pc[3]    = 32'h0000000c;
        expected_rf_we[3] = 1'b0;
        expected_rd[3]    = 5'd0;
        expected_data[3]  = 32'h00000000;

        expected_pc[4]    = 32'h00000010;
        expected_rf_we[4] = 1'b1;
        expected_rd[4]    = 5'd3;
        expected_data[4]  = 32'h00000008;

        expected_pc[5]    = 32'h00000014;
        expected_rf_we[5] = 1'b0;
        expected_rd[5]    = 5'd0;
        expected_data[5]  = 32'h00000000;

        /*
         * PC 0x18 retires during the interrupt-entry cycle. Since mepc also
         * records 0x18 as the oldest unretired boundary, MRET fetches it again.
         */
        expected_pc[6]    = 32'h00000018;
        expected_rf_we[6] = 1'b1;
        expected_rd[6]    = 5'd8;
        expected_data[6]  = 32'h00000008;

        expected_pc[7]    = 32'h00000040;
        expected_rf_we[7] = 1'b1;
        expected_rd[7]    = 5'd4;
        expected_data[7]  = 32'h00000018;

        expected_pc[8]    = 32'h00000044;
        expected_rf_we[8] = 1'b1;
        expected_rd[8]    = 5'd5;
        expected_data[8]  = 32'h80000003;

        expected_pc[9]    = 32'h00000048;
        expected_rf_we[9] = 1'b1;
        expected_rd[9]    = 5'd6;
        expected_data[9]  = 32'h00000000;

        expected_pc[10]    = 32'h0000004c;
        expected_rf_we[10] = 1'b0;
        expected_rd[10]    = 5'd0;
        expected_data[10]  = 32'h00000000;

        expected_pc[11]    = 32'h00000018;
        expected_rf_we[11] = 1'b1;
        expected_rd[11]    = 5'd8;
        expected_data[11]  = 32'h00000008;

        expected_pc[12]    = 32'h0000001c;
        expected_rf_we[12] = 1'b1;
        expected_rd[12]    = 5'd9;
        expected_data[12]  = 32'h00000009;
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
        software_irq_taken_count  = 0;
        mret_seen_count        = 0;
        wrong_path_write_count = 0;
        service_enable         = 1'b0;
        monitor_enable  = 1'b0;
        software_irq_issued = 1'b0;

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
            "All expected software-interrupt, handler, MRET and resumed instructions completed"
        );

        check(
            software_irq_issued === 1'b1,
            "Software interrupt source was asserted"
        );

        check(
            software_irq_taken_count == 1,
            "Exactly one machine software interrupt was accepted"
        );

        check(
            trap_count == 2,
            "Exactly two redirects occurred: software entry and MRET return"
        );

        check(
            mret_seen_count >= 1,
            "MRET condition was observed"
        );

        check(
            dut.csr_reg_i.csr_mem[1][3] === 1'b1,
            "mie.MSIE remains enabled"
        );

        check(
            dut.csr_reg_i.csr_mem[3] === 32'h00000018,
            "mepc contains oldest unretired instruction PC 0x18"
        );

        check(
            dut.csr_reg_i.csr_mem[4] === 32'h80000003,
            "mcause contains machine software interrupt cause"
        );

        check(
            dut.csr_reg_i.csr_mem[5] === 32'h00000000,
            "mtval is zero for software interrupt"
        );

        check(
            dut.csr_reg_i.csr_mem[0][3] === 1'b1,
            "MRET restored pre-interrupt mstatus.MIE value one"
        );

        check(
            dut.csr_reg_i.csr_mem[0][7] === 1'b1,
            "MRET set mstatus.MPIE to one"
        );

        check(
            software_irq === 1'b0,
            "Software interrupt source was cleared before MRET"
        );

        check(
            dut.reg_file_i.reg_mem[4] === 32'h00000018,
            "Handler read the correct mepc value"
        );

        check(
            dut.reg_file_i.reg_mem[5] === 32'h80000003,
            "Handler read the correct software mcause value"
        );

        check(
            dut.reg_file_i.reg_mem[6] === 32'h00000000,
            "Handler read zero mtval"
        );

        check(
            dut.reg_file_i.reg_mem[8] === 32'h00000008,
            "Execution resumed at PC 0x18 after MRET"
        );

        check(
            dut.reg_file_i.reg_mem[9] === 32'h00000009,
            "Execution continued after software interrupt return"
        );

        check(
            dmem_req === 1'b0,
            "Software interrupt test generated no data-memory request"
        );

        $display("============================================================");
        $display("P10B SOFTWARE INTERRUPT MRET FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d EXPECTED=%0d",
            pass_count,
            fail_count,
            retire_count,
            EXPECTED_RETIRES
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display("[PASS][P10B] PROCESSOR SOFTWARE INTERRUPT MRET PASSED");
            $finish;
        end
        else begin
            $display("[FAIL][P10B] PROCESSOR SOFTWARE INTERRUPT MRET FAILED");
            $fatal(1);
        end
    end

    initial begin
        #20000;
        $display(
            "[FAIL][P10B] GLOBAL TIMEOUT pc=%08x inst=%08x retires=%0d",
            pc_debug,
            inst_debug,
            retire_count
        );
        $fatal(1);
    end

endmodule
