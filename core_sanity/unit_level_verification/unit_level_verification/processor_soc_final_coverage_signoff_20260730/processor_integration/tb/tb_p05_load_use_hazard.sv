`timescale 1ns/1ps

module tb_p05_load_use_hazard;

    localparam integer NUM_INSTR = 6;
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
    integer retire_count;
    integer timeout_count;

    integer store_count;
    integer load_count;
    integer dmem_wait_cycles;

    reg service_enable;
    reg monitor_enable;

    reg        transaction_active;
    reg        transaction_wr;
    reg [31:0] transaction_addr;
    reg [31:0] transaction_wdata;
    reg [2:0]  transaction_mode;
    integer    transaction_delay;

    reg [31:0] memory_word;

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
                $display("[PASS][P05] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P05] %0s time=%0t pc=%08x inst=%08x dreq=%0b dwr=%0b daddr=%08x",
                    message,
                    $time,
                    pc_debug,
                    inst_debug,
                    dmem_req,
                    dmem_wr,
                    dmem_addr
                );
            end
        end
    endtask

    /*
     * Tagged zero-wait instruction responder.
     * Instruction fetching naturally stops while dmem_req is asserted because
     * processor_soc suppresses imem_req during a data-memory transaction.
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
            imem_resp_addr <= imem_addr;
            imem_rdata     <= instr_mem[imem_addr >> 2];
            imem_error     <= 1'b0;

            $display(
                "[FETCH][P05] pc=%08x inst=%08x time=%0t",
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
     * Data-memory model.
     *
     * Every transaction is deliberately delayed for three cycles. During that
     * delay the processor must keep request/address/control/data stable.
     */
    always @(negedge clk) begin
        if (rst) begin
            dmem_ready         <= 1'b0;
            dmem_rdata         <= 32'b0;
            dmem_error         <= 1'b0;
            transaction_active <= 1'b0;
            transaction_delay  <= 0;
        end
        else begin
            dmem_ready <= 1'b0;
            dmem_error <= 1'b0;

            if (!transaction_active && dmem_req) begin
                transaction_active <= 1'b1;
                transaction_wr     <= dmem_wr;
                transaction_addr   <= dmem_addr;
                transaction_wdata  <= dmem_wdata;
                transaction_mode   <= dmem_acc_mode;
                transaction_delay  <= 3;

                $display(
                    "[DMEM-BEGIN][P05] wr=%0b addr=%08x mode=%03b wdata=%08x time=%0t",
                    dmem_wr,
                    dmem_addr,
                    dmem_acc_mode,
                    dmem_wdata,
                    $time
                );
            end
            else if (transaction_active && transaction_delay > 0) begin
                transaction_delay <= transaction_delay - 1;
                dmem_wait_cycles  <= dmem_wait_cycles + 1;

                check(
                    dmem_req === 1'b1,
                    "Data-memory request remains asserted during backpressure"
                );

                check(
                    dmem_wr === transaction_wr,
                    "Data-memory direction remains stable during backpressure"
                );

                check(
                    dmem_addr === transaction_addr,
                    "Data-memory address remains stable during backpressure"
                );

                check(
                    dmem_acc_mode === transaction_mode,
                    "Data-memory access mode remains stable during backpressure"
                );

                if (transaction_wr) begin
                    check(
                        dmem_wdata === transaction_wdata,
                        "Store write data remains stable during backpressure"
                    );
                end
            end
            else if (transaction_active) begin
                dmem_ready <= 1'b1;

                if (transaction_wr) begin
                    memory_word <= transaction_wdata;
                    store_count <= store_count + 1;

                    $display(
                        "[DMEM-COMPLETE][P05] STORE addr=%08x data=%08x time=%0t",
                        transaction_addr,
                        transaction_wdata,
                        $time
                    );
                end
                else begin
                    dmem_rdata <= memory_word;
                    load_count <= load_count + 1;

                    $display(
                        "[DMEM-COMPLETE][P05] LOAD addr=%08x data=%08x time=%0t",
                        transaction_addr,
                        memory_word,
                        $time
                    );
                end

                transaction_active <= 1'b0;
            end
        end
    end

    /*
     * Architectural completion monitor.
     *
     * Register-writing instructions are observed directly through the
     * write-back interface. The store is counted by the data-memory model
     * when its ready handshake completes.
     */
    always @(negedge clk) begin
        #1;
        if (monitor_enable && !rst && rf_we) begin
            $display(
                "[WRITEBACK][P05] index=%0d pc=%08x inst=%08x rd=x%0d data=%08x time=%0t",
                retire_count,
                pc_debug,
                inst_debug,
                rf_waddr,
                rf_wdata,
                $time
            );

            case (retire_count)
                0: begin
                    check(
                        pc_debug == 32'h00000000,
                        "ADDI base instruction completes at PC 0x0"
                    );

                    check(
                        rf_waddr == 5'd1 &&
                        rf_wdata == 32'h00000040,
                        "ADDI initializes x1 with address 0x40"
                    );
                end

                1: begin
                    check(
                        pc_debug == 32'h00000004,
                        "ADDI data instruction completes at PC 0x4"
                    );

                    check(
                        rf_waddr == 5'd2 &&
                        rf_wdata == 32'h00000055,
                        "ADDI initializes x2 with 0x55"
                    );
                end

                2: begin
                    check(
                        pc_debug == 32'h0000000c,
                        "LW completes at PC 0xC"
                    );

                    check(
                        rf_waddr == 5'd3 &&
                        rf_wdata == 32'h00000055,
                        "LW writes stored value 0x55 into x3"
                    );
                end

                3: begin
                    check(
                        pc_debug == 32'h00000010,
                        "Immediate load-use ADD completes at PC 0x10"
                    );

                    check(
                        rf_waddr == 5'd4 &&
                        rf_wdata == 32'h000000aa,
                        "Immediate consumer receives loaded x3 value"
                    );
                end

                4: begin
                    check(
                        pc_debug == 32'h00000014,
                        "Final ADD completes at PC 0x14"
                    );

                    check(
                        rf_waddr == 5'd5 &&
                        rf_wdata == 32'h000000ab,
                        "Dependency chain after load-use produces x5=0xAB"
                    );
                end

                default: begin
                    fail_count = fail_count + 1;

                    $display(
                        "[FAIL][P05] Unexpected register write pc=%08x inst=%08x rd=x%0d data=%08x",
                        pc_debug,
                        inst_debug,
                        rf_waddr,
                        rf_wdata
                    );
                end
            endcase

            retire_count = retire_count + 1;
        end
    end

    initial begin
        /*
         * 0x00: addi x1,x0,64
         * 0x04: addi x2,x0,0x55
         * 0x08: sw   x2,0(x1)
         * 0x0c: lw   x3,0(x1)
         * 0x10: add  x4,x3,x2   // immediate load-use dependency
         * 0x14: addi x5,x4,1
         */
        instr_mem[0] = 32'h04000093;
        instr_mem[1] = 32'h05500113;
        instr_mem[2] = 32'h0020a023;
        instr_mem[3] = 32'h0000a183;
        instr_mem[4] = 32'h00218233; // add  x4,x3,x2 = 0xAA
        instr_mem[5] = 32'h00120293; // addi x5,x4,1  = 0xAB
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

        pass_count      = 0;
        fail_count      = 0;
        retire_count    = 0;
        timeout_count   = 0;
        store_count     = 0;
        load_count      = 0;
        dmem_wait_cycles = 0;

        service_enable  = 1'b0;
        monitor_enable  = 1'b0;

        transaction_active = 1'b0;
        transaction_delay  = 0;
        transaction_wr     = 1'b0;
        transaction_addr   = 32'b0;
        transaction_wdata  = 32'b0;
        transaction_mode   = 3'b0;

        memory_word = 32'b0;

        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst = 1'b0;

        service_enable = 1'b1;
        monitor_enable = 1'b1;

        timeout_count = 0;

        while ((retire_count < 5 || store_count < 1) &&
               timeout_count < 250) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        service_enable = 1'b0;

        check(
            retire_count == 5,
            "All five register-writing instructions completed"
        );

        check(
            retire_count + store_count == NUM_INSTR,
            "All six architectural instructions completed"
        );

        check(
            store_count == 1,
            "Exactly one store transaction completed"
        );

        check(
            load_count == 1,
            "Exactly one load transaction completed"
        );

        check(
            memory_word == 32'h00000055,
            "Memory contains the expected stored word"
        );

        check(
            dmem_wait_cycles >= 6,
            "Data-memory backpressure was exercised"
        );

        check(
            trap_taken === 1'b0,
            "No unexpected trap occurred"
        );

        check(
            illegal_inst_dbg === 1'b0,
            "All load/store program instructions decoded as legal"
        );

        $display("============================================================");
        $display("P05 LOAD-USE HAZARD FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d STORES=%0d LOADS=%0d WAIT_CYCLES=%0d",
            pass_count,
            fail_count,
            retire_count,
            store_count,
            load_count,
            dmem_wait_cycles
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display(
                "[PASS][P05] PROCESSOR LOAD-USE HAZARD PASSED"
            );
            $finish;
        end
        else begin
            $display(
                "[FAIL][P05] PROCESSOR LOAD-USE HAZARD FAILED"
            );
            $fatal(1);
        end
    end

    initial begin
        #30000;
        $display(
            "[FAIL][P05] GLOBAL TIMEOUT pc=%08x inst=%08x retires=%0d dreq=%0b",
            pc_debug,
            inst_debug,
            retire_count,
            dmem_req
        );
        $fatal(1);
    end

endmodule
