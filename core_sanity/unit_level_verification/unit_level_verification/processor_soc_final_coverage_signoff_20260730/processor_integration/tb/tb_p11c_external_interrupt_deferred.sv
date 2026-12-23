`timescale 1ns/1ps

module tb_p11c_external_interrupt_deferred;

    localparam integer NUM_INSTR = 24;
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

    reg [31:0] instr_mem [0:NUM_INSTR-1];

    integer pass_count;
    integer fail_count;
    integer timeout_count;
    integer load_count;
    integer dmem_wait_cycles;
    integer external_irq_taken_count;
    integer mret_seen_count;
    integer trap_before_load_complete;

    reg service_enable;
    reg monitor_enable;

    reg        transaction_active;
    reg [31:0] transaction_addr;
    integer    transaction_delay;

    reg external_irq_issued;
    reg external_deferred_seen;
    reg irq_wait_overlap_seen;
    reg load_completed;

    reg [31:0] memory_word;

    integer i;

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
        input [8*160-1:0] message;
        begin
            if (condition) begin
                pass_count = pass_count + 1;
                $display("[PASS][P11C] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P11C] %0s time=%0t pc=%08x inst=%08x",
                    message,
                    $time,
                    pc_debug,
                    inst_debug
                );
            end
        end
    endtask

    /*
     * Tagged instruction-memory responder.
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
                 (imem_addr >> 2) < NUM_INSTR) begin

            imem_ready     <= 1'b1;
            imem_rdata     <= instr_mem[imem_addr >> 2];
            imem_resp_addr <= imem_addr;
            imem_error     <= 1'b0;

            $display(
                "[FETCH][P11C] pc=%08x inst=%08x time=%0t",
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
     * One delayed word-load transaction.
     */
    always @(negedge clk) begin
        if (rst) begin
            dmem_ready         <= 1'b0;
            dmem_rdata         <= 32'b0;
            dmem_error         <= 1'b0;
            transaction_active <= 1'b0;
            transaction_addr   <= 32'b0;
            transaction_delay  <= 0;
            load_count         <= 0;
            dmem_wait_cycles   <= 0;
            load_completed     <= 1'b0;
        end
        else begin
            dmem_ready <= 1'b0;
            dmem_error <= 1'b0;

            if (!transaction_active && dmem_req) begin
                transaction_active <= 1'b1;
                transaction_addr   <= dmem_addr;
                transaction_delay  <= 4;

                $display(
                    "[DMEM-BEGIN][P11C] wr=%0b addr=%08x time=%0t",
                    dmem_wr,
                    dmem_addr,
                    $time
                );
            end
            else if (transaction_active && transaction_delay > 0) begin
                transaction_delay <= transaction_delay - 1;
                dmem_wait_cycles  <= dmem_wait_cycles + 1;

                if (dmem_req !== 1'b1) begin
                    fail_count = fail_count + 1;
                    $display(
                        "[FAIL][P11C] DMEM request dropped during wait"
                    );
                end

                if (dmem_addr !== transaction_addr) begin
                    fail_count = fail_count + 1;
                    $display(
                        "[FAIL][P11C] DMEM address changed during wait"
                    );
                end
            end
            else if (transaction_active) begin
                dmem_ready         <= 1'b1;
                dmem_rdata         <= memory_word;
                transaction_active <= 1'b0;
                load_count         <= load_count + 1;
                load_completed     <= 1'b1;

                $display(
                    "[DMEM-COMPLETE][P11C] addr=%08x data=%08x time=%0t",
                    transaction_addr,
                    memory_word,
                    $time
                );
            end
        end
    end

    /*
     * Assert external_irq only while the load is blocked.
     * Keep it high until the external trap has entered.
     */
    always @(negedge clk) begin
        if (rst) begin
            external_irq        <= 1'b0;
            external_irq_issued <= 1'b0;
        end
        else begin
            if (!external_irq_issued &&
                transaction_active &&
                dmem_req &&
                !dmem_ready) begin

                external_irq        <= 1'b1;
                external_irq_issued <= 1'b1;

                $display(
                    "[IRQ_ASSERT][P11C] external_irq asserted during data_wait time=%0t",
                    $time
                );
            end
            else if (external_irq &&
                     trap_taken &&
                     dut.csr_reg_i.csr_mem[4] === 32'h8000000b) begin

                external_irq <= 1'b0;

                $display(
                    "[IRQ_CLEAR][P11C] external_irq cleared after trap entry time=%0t",
                    $time
                );
            end
        end
    end

    /*
     * Integration monitors.
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst) begin
            if (external_irq && dut.data_wait)
                irq_wait_overlap_seen = 1'b1;

            if (dut.external_irq_deferred)
                external_deferred_seen = 1'b1;

            if (trap_taken &&
                dut.csr_reg_i.csr_mem[4] === 32'h8000000b &&
                external_irq_taken_count == 0) begin
                external_irq_taken_count =
                    external_irq_taken_count + 1;

                if (!load_completed)
                    trap_before_load_complete =
                        trap_before_load_complete + 1;

                $display(
                    "[IRQ_ACCEPT][P11C] external trap entry confirmed time=%0t",
                    $time
                );
            end

            if (dut.is_mret_MW)
                mret_seen_count = mret_seen_count + 1;
        end
    end

    /*
     * Main program:
     * 0x00–0x14: configure mtvec, mie.MEIE and mstatus.MIE.
     * 0x18:      x10 = 0x40.
     * 0x1c:      delayed LW x11,0(x10).
     * 0x20/0x24: post-interrupt completion markers.
     *
     * Handler at 0x40 reads mepc/mcause/mtval and executes MRET.
     */
    initial begin
        for (i = 0; i < NUM_INSTR; i = i + 1)
            instr_mem[i] = NOP;

        instr_mem[0]  = 32'h04000093; // addi  x1,x0,0x40
        instr_mem[1]  = 32'h30509073; // csrrw x0,mtvec,x1
        instr_mem[2]  = 32'h00100113; // addi  x2,x0,1
        instr_mem[3]  = 32'h00b11113; // slli  x2,x2,11 -> MEIE
        instr_mem[4]  = 32'h30411073; // csrrw x0,mie,x2
        instr_mem[5]  = 32'h00800193; // addi  x3,x0,8
        instr_mem[6]  = 32'h30019073; // csrrw x0,mstatus,x3
        instr_mem[7]  = 32'h04000513; // addi  x10,x0,0x40
        instr_mem[8]  = 32'h00052583; // lw    x11,0(x10)
        instr_mem[9]  = 32'h00c00613; // addi  x12,x0,12
        instr_mem[10] = 32'h00d00693; // addi  x13,x0,13

        instr_mem[16] = 32'h34102273; // csrrs x4,mepc,x0
        instr_mem[17] = 32'h342022f3; // csrrs x5,mcause,x0
        instr_mem[18] = 32'h34302373; // csrrs x6,mtval,x0
        instr_mem[19] = 32'h30200073; // mret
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

        pass_count  = 0;
        fail_count  = 0;
        timeout_count = 0;

        load_count              = 0;
        dmem_wait_cycles        = 0;
        external_irq_taken_count   = 0;
        mret_seen_count         = 0;
        trap_before_load_complete = 0;

        service_enable = 1'b0;
        monitor_enable = 1'b0;

        transaction_active = 1'b0;
        transaction_addr   = 32'b0;
        transaction_delay  = 0;

        external_irq_issued   = 1'b0;
        external_deferred_seen = 1'b0;
        irq_wait_overlap_seen = 1'b0;
        load_completed = 1'b0;

        memory_word = 32'h12345678;

        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst = 1'b0;

        service_enable = 1'b1;
        monitor_enable = 1'b1;

        while (
            (
                dut.reg_file_i.reg_mem[13] !== 32'h0000000d ||
                mret_seen_count < 1
            ) &&
            timeout_count < 400
        ) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        service_enable = 1'b0;

        repeat (2)
            @(negedge clk);

        check(
            external_irq_issued === 1'b1,
            "External interrupt was asserted during the delayed load"
        );

        check(
            irq_wait_overlap_seen === 1'b1,
            "external_irq and data_wait overlapped"
        );

        check(
            external_deferred_seen === 1'b1,
            "external_irq_deferred was observed"
        );

        check(
            dmem_wait_cycles >= 4,
            "Delayed data-memory response exercised backpressure"
        );

        check(
            load_count == 1,
            "Exactly one load transaction completed"
        );

        check(
            trap_before_load_complete == 0,
            "External interrupt was not accepted before load completion"
        );

        check(
            external_irq_taken_count == 1,
            "Exactly one deferred external interrupt was accepted"
        );

        check(
            mret_seen_count >= 1,
            "MRET was observed"
        );

        check(
            dut.reg_file_i.reg_mem[11] === 32'h12345678,
            "Delayed load committed the expected data into x11"
        );

        check(
            dut.reg_file_i.reg_mem[5] === 32'h8000000b,
            "Handler read machine external-interrupt mcause"
        );

        check(
            dut.reg_file_i.reg_mem[6] === 32'h00000000,
            "Handler read zero mtval"
        );

        check(
            dut.reg_file_i.reg_mem[12] === 32'h0000000c,
            "Execution resumed and wrote marker x12"
        );

        check(
            dut.reg_file_i.reg_mem[13] === 32'h0000000d,
            "Execution continued and wrote marker x13"
        );

        check(
            external_irq === 1'b0,
            "External interrupt source was cleared"
        );

        check(
            dut.external_irq_deferred === 1'b0,
            "Deferred external-interrupt state cleared after servicing"
        );

        check(
            illegal_inst_dbg === 1'b0,
            "No illegal instruction occurred"
        );

        $display("============================================================");
        $display("P11C EXTERNAL INTERRUPT DEFERRAL FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d LOADS=%0d WAIT_CYCLES=%0d IRQ_TAKEN=%0d MRET=%0d",
            pass_count,
            fail_count,
            load_count,
            dmem_wait_cycles,
            external_irq_taken_count,
            mret_seen_count
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display(
                "[PASS][P11C] PROCESSOR EXTERNAL INTERRUPT DEFERRAL PASSED"
            );
            $finish;
        end
        else begin
            $display(
                "[FAIL][P11C] PROCESSOR EXTERNAL INTERRUPT DEFERRAL FAILED"
            );
            $fatal(1);
        end
    end

    initial begin
        #50000;
        $display(
            "[FAIL][P11C] GLOBAL TIMEOUT pc=%08x inst=%08x dreq=%0b deferred=%0b",
            pc_debug,
            inst_debug,
            dmem_req,
            dut.external_irq_deferred
        );
        $fatal(1);
    end

endmodule
