`timescale 1ns/1ps

module tb_p01_reset_fetch_backpressure;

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

    integer pass_count;
    integer fail_count;
    integer retire_count;
    integer timeout_count;

    reg monitor_enable;

    reg [31:0] retired_pc   [0:7];
    reg [31:0] retired_inst [0:7];
    reg        retired_rf_we[0:7];
    reg [4:0]  retired_rd   [0:7];
    reg [31:0] retired_data [0:7];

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

    task check;
        input condition;
        input [8*120-1:0] message;
        begin
            if (condition) begin
                pass_count = pass_count + 1;
                $display("[PASS][P01] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P01] %0s time=%0t pc=%08x inst=%08x imem_addr=%08x",
                    message,
                    $time,
                    pc_debug,
                    inst_debug,
                    imem_addr
                );
            end
        end
    endtask

    /*
     * Instruction responses are asserted before the positive edge and removed
     * after that edge. This matches the core's registered ready-pulse protocol.
     */
    task send_instruction;
        input [31:0] address;
        input [31:0] instruction;
        integer request_timeout;
        begin
            request_timeout = 0;

            while (!(imem_req && imem_addr == address) &&
                   request_timeout < 40) begin
                @(negedge clk);
                request_timeout = request_timeout + 1;
            end

            check(
                request_timeout < 40,
                "Expected instruction request was observed"
            );

            check(
                imem_addr === address,
                "Instruction request address matches expected PC"
            );

            imem_resp_addr = address;
            imem_rdata     = instruction;
            imem_error     = 1'b0;
            imem_ready     = 1'b1;

            @(posedge clk);
            #1;

            @(negedge clk);
            imem_ready     = 1'b0;
            imem_rdata     = NOP;
            imem_resp_addr = 32'b0;
        end
    endtask

    /*
     * Sample at the negative edge so all DUT nonblocking assignments from the
     * preceding positive edge have settled.
     *
     * valid_MW is internal architectural-valid state. It distinguishes a real
     * retired instruction from an injected NOP bubble.
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst && dut.valid_MW) begin
            if (retire_count < 8) begin
                retired_pc[retire_count]    = pc_debug;
                retired_inst[retire_count]  = inst_debug;
                retired_rf_we[retire_count] = rf_we;
                retired_rd[retire_count]    = rf_waddr;
                retired_data[retire_count]  = rf_wdata;

                $display(
                    "[RETIRE][P01] index=%0d pc=%08x inst=%08x rf_we=%0b rd=x%0d data=%08x time=%0t",
                    retire_count,
                    pc_debug,
                    inst_debug,
                    rf_we,
                    rf_waddr,
                    rf_wdata,
                    $time
                );

                retire_count = retire_count + 1;
            end
        end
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

        pass_count    = 0;
        fail_count    = 0;
        retire_count  = 0;
        timeout_count = 0;
        monitor_enable = 1'b0;

        /*
         * Do not check outputs at the very first active clock edge because
         * reset-driven nonblocking assignments settle after that edge.
         */
        repeat (5) begin
            @(posedge clk);
            #1;

            if ($time > 6000) begin
                check(rf_we === 1'b0,
                      "No register write during reset");

                check(mem_we === 1'b0,
                      "No memory write during reset");

                check(mem_re === 1'b0,
                      "No memory read during reset");

                check(trap_taken === 1'b0,
                      "No trap taken during reset");
            end
        end

        check(
            imem_addr === 32'h00000000,
            "Reset fetch address is 0x00000000"
        );

        @(negedge clk);
        rst = 1'b0;

        monitor_enable = 1'b1;

        /*
         * Initial fetch backpressure.
         */
        repeat (8) begin
            @(negedge clk);

            check(
                imem_addr === 32'h00000000,
                "PC remains at reset vector during initial backpressure"
            );

            check(
                imem_req === 1'b1,
                "Instruction request remains asserted during backpressure"
            );
        end

        /*
         * Return a valid ready pulse carrying the wrong response address.
         * fetch_valid must remain false and PC must remain at zero.
         */
        imem_resp_addr = 32'h00000040;
        imem_rdata     = 32'h00100093;
        imem_error     = 1'b0;
        imem_ready     = 1'b1;

        @(posedge clk);
        #1;

        check(
            imem_addr === 32'h00000000,
            "Wrong-address instruction response does not advance PC"
        );

        @(negedge clk);
        imem_ready     = 1'b0;
        imem_resp_addr = 32'b0;
        imem_rdata     = NOP;

        /*
         * Sequential program:
         *
         * 0x00000000  addi x1,x0,1
         * 0x00000004  addi x2,x0,2
         * 0x00000008  addi x3,x0,3
         * 0x0000000C  addi x4,x0,4
         */
        send_instruction(32'h00000000, 32'h00100093);
        send_instruction(32'h00000004, 32'h00200113);
        send_instruction(32'h00000008, 32'h00300193);
        send_instruction(32'h0000000C, 32'h00400213);

        /*
         * Wait until all four real instructions have reached MW.
         */
        timeout_count = 0;

        while (retire_count < 4 && timeout_count < 50) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        check(
            retire_count == 4,
            "Exactly four instructions retired"
        );

        if (retire_count >= 4) begin
            check(
                retired_pc[0] == 32'h00000000 &&
                retired_inst[0] == 32'h00100093,
                "Retire 0 has correct PC and instruction"
            );

            check(
                retired_rf_we[0] &&
                retired_rd[0] == 5'd1 &&
                retired_data[0] == 32'd1,
                "ADDI x1,x0,1 writes x1=1"
            );

            check(
                retired_pc[1] == 32'h00000004 &&
                retired_inst[1] == 32'h00200113,
                "Retire 1 has correct PC and instruction"
            );

            check(
                retired_rf_we[1] &&
                retired_rd[1] == 5'd2 &&
                retired_data[1] == 32'd2,
                "ADDI x2,x0,2 writes x2=2"
            );

            check(
                retired_pc[2] == 32'h00000008 &&
                retired_inst[2] == 32'h00300193,
                "Retire 2 has correct PC and instruction"
            );

            check(
                retired_rf_we[2] &&
                retired_rd[2] == 5'd3 &&
                retired_data[2] == 32'd3,
                "ADDI x3,x0,3 writes x3=3"
            );

            check(
                retired_pc[3] == 32'h0000000C &&
                retired_inst[3] == 32'h00400213,
                "Retire 3 has correct PC and instruction"
            );

            check(
                retired_rf_we[3] &&
                retired_rd[3] == 5'd4 &&
                retired_data[3] == 32'd4,
                "ADDI x4,x0,4 writes x4=4"
            );
        end

        check(
            imem_addr === 32'h00000010,
            "Fetch PC advances to 0x00000010 after four instructions"
        );

        check(
            dmem_req === 1'b0,
            "No data-memory transaction occurred"
        );

        check(
            trap_taken === 1'b0,
            "No unexpected trap occurred"
        );

        check(
            illegal_inst_dbg === 1'b0,
            "No illegal instruction was detected"
        );

        $display("============================================================");
        $display("P01 RESET/FETCH/BACKPRESSURE FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d",
            pass_count,
            fail_count,
            retire_count
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display(
                "[PASS][P01] PROCESSOR RESET/FETCH/BACKPRESSURE PASSED"
            );
            $finish;
        end
        else begin
            $display(
                "[FAIL][P01] PROCESSOR RESET/FETCH/BACKPRESSURE FAILED"
            );
            $fatal(1);
        end
    end

    initial begin
        #10000;
        $display("[FAIL][P01] GLOBAL TIMEOUT");
        $fatal(1);
    end

endmodule
