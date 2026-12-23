`timescale 1ns/1ps

module tb_p03_forwarding_dependencies;

    localparam integer NUM_TESTS = 14;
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
    reg [4:0]  expected_rd  [0:NUM_TESTS-1];
    reg [31:0] expected_data[0:NUM_TESTS-1];

    integer pass_count;
    integer fail_count;
    integer retire_count;
    integer timeout_count;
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
                $display("[PASS][P03] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P03] %0s time=%0t pc=%08x inst=%08x rd=x%0d data=%08x",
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
                "[FETCH][P03] pc=%08x inst=%08x time=%0t",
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
     * Retirement scoreboard.
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst && dut.valid_MW) begin
            if (retire_count < NUM_TESTS) begin
                $display(
                    "[RETIRE][P03] index=%0d pc=%08x inst=%08x rf_we=%0b rd=x%0d data=%08x time=%0t",
                    retire_count,
                    pc_debug,
                    inst_debug,
                    rf_we,
                    rf_waddr,
                    rf_wdata,
                    $time
                );

                check(
                    pc_debug === retire_count * 4,
                    "Retired PC matches expected sequential address"
                );

                check(
                    inst_debug === instr_mem[retire_count],
                    "Retired instruction matches expected instruction"
                );

                check(
                    rf_we === 1'b1,
                    "Forwarding test instruction asserts register write"
                );

                check(
                    rf_waddr === expected_rd[retire_count],
                    "Forwarded instruction destination register is correct"
                );

                check(
                    rf_wdata === expected_data[retire_count],
                    "Forwarded operand result is correct"
                );

                retire_count = retire_count + 1;
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P03] Unexpected extra retirement pc=%08x inst=%08x",
                    pc_debug,
                    inst_debug
                );
            end
        end
    end

    initial begin
        /*
         * Back-to-back dependency chain.
         */

        instr_mem[0]     = 32'h00500093; // addi x1,x0,5
        expected_rd[0]   = 5'd1;
        expected_data[0] = 32'd5;

        instr_mem[1]     = 32'h00700113; // addi x2,x0,7
        expected_rd[1]   = 5'd2;
        expected_data[1] = 32'd7;

        instr_mem[2]     = 32'h002081b3; // add x3,x1,x2
        expected_rd[2]   = 5'd3;
        expected_data[2] = 32'd12;

        instr_mem[3]     = 32'h00318233; // add x4,x3,x3
        expected_rd[3]   = 5'd4;
        expected_data[3] = 32'd24;

        instr_mem[4]     = 32'h403202b3; // sub x5,x4,x3
        expected_rd[4]   = 5'd5;
        expected_data[4] = 32'd12;

        instr_mem[5]     = 32'h00428333; // add x6,x5,x4
        expected_rd[5]   = 5'd6;
        expected_data[5] = 32'd36;

        instr_mem[6]     = 32'h00130393; // addi x7,x6,1
        expected_rd[6]   = 5'd7;
        expected_data[6] = 32'd37;

        instr_mem[7]     = 32'h00139433; // sll x8,x7,x1
        expected_rd[7]   = 5'd8;
        expected_data[7] = 32'd1184;

        instr_mem[8]     = 32'h007444b3; // xor x9,x8,x7
        expected_rd[8]   = 5'd9;
        expected_data[8] = 32'd1157;

        instr_mem[9]     = 32'h0084e533; // or x10,x9,x8
        expected_rd[9]   = 5'd10;
        expected_data[9] = 32'd1189;

        instr_mem[10]     = 32'h007575b3; // and x11,x10,x7
        expected_rd[10]   = 5'd11;
        expected_data[10] = 32'd37;

        instr_mem[11]     = 32'h00a58633; // add x12,x11,x10
        expected_rd[11]   = 5'd12;
        expected_data[11] = 32'd1226;

        instr_mem[12]     = 32'h40b606b3; // sub x13,x12,x11
        expected_rd[12]   = 5'd13;
        expected_data[12] = 32'd1189;

        instr_mem[13]     = 32'h00d68733; // add x14,x13,x13
        expected_rd[13]   = 5'd14;
        expected_data[13] = 32'd2378;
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
        timeout_count  = 0;
        service_enable = 1'b0;
        monitor_enable = 1'b0;

        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst = 1'b0;

        service_enable = 1'b1;
        monitor_enable = 1'b1;

        timeout_count = 0;

        while (retire_count < NUM_TESTS &&
               timeout_count < 120) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        service_enable = 1'b0;

        check(
            retire_count == NUM_TESTS,
            "All back-to-back dependency instructions retired"
        );

        check(
            imem_addr === NUM_TESTS * 4,
            "Fetch PC reached the end of the forwarding program"
        );

        check(
            dmem_req === 1'b0,
            "Forwarding program generated no data-memory request"
        );

        check(
            mem_we === 1'b0 && mem_re === 1'b0,
            "Forwarding program generated no memory side effect"
        );

        check(
            trap_taken === 1'b0,
            "Forwarding program generated no unexpected trap"
        );

        check(
            illegal_inst_dbg === 1'b0,
            "All forwarding instructions decoded as legal"
        );

        $display("============================================================");
        $display("P03 FORWARDING DEPENDENCIES FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d EXPECTED=%0d",
            pass_count,
            fail_count,
            retire_count,
            NUM_TESTS
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display("[PASS][P03] PROCESSOR FORWARDING DEPENDENCIES PASSED");
            $finish;
        end
        else begin
            $display("[FAIL][P03] PROCESSOR FORWARDING DEPENDENCIES FAILED");
            $fatal(1);
        end
    end

    initial begin
        #20000;
        $display(
            "[FAIL][P03] GLOBAL TIMEOUT pc=%08x inst=%08x retires=%0d",
            pc_debug,
            inst_debug,
            retire_count
        );
        $fatal(1);
    end

endmodule
