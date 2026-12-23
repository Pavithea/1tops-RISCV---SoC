`timescale 1ns/1ps

module tb_p02_alu_writeback;

    localparam integer NUM_TESTS = 31;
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

    reg [31:0] instr_mem      [0:NUM_TESTS-1];
    reg [31:0] expected_pc  [0:NUM_TESTS-1];
    reg [4:0]  expected_rd  [0:NUM_TESTS-1];
    reg [31:0] expected_data[0:NUM_TESTS-1];

    integer pass_count;
    integer fail_count;
    integer retire_count;
    integer send_index;
    integer timeout_count;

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
        input [8*140-1:0] message;
        begin
            if (condition) begin
                pass_count = pass_count + 1;
                $display("[PASS][P02] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P02] %0s time=%0t pc=%08x inst=%08x rd=x%0d data=%08x",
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

    task automatic send_instruction;
        input [31:0] address;
        input [31:0] instruction;
        integer request_timeout;
        begin
            request_timeout = 0;

            while (!(imem_req && imem_addr == address) &&
                   request_timeout < 50) begin
                @(negedge clk);
                request_timeout = request_timeout + 1;
            end

            if (request_timeout >= 50) begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P02] Timeout waiting for instruction request address=%08x actual=%08x",
                    address,
                    imem_addr
                );
            end
            else begin
                imem_resp_addr = address;
                imem_rdata     = instruction;
                imem_error     = 1'b0;
                imem_ready     = 1'b1;

                @(posedge clk);
                #1;

                @(negedge clk);
                imem_ready     = 1'b0;
                imem_resp_addr = 32'b0;
                imem_rdata     = NOP;
            end
        end
    endtask

    /*
     * Architectural retirement monitor.
     *
     * valid_MW identifies a real instruction in the final pipeline stage.
     * Sampling at negedge allows DUT nonblocking assignments to settle.
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst && dut.valid_MW) begin
            if (retire_count < NUM_TESTS) begin
                $display(
                    "[RETIRE][P02] index=%0d pc=%08x inst=%08x rf_we=%0b rd=x%0d data=%08x",
                    retire_count,
                    pc_debug,
                    inst_debug,
                    rf_we,
                    rf_waddr,
                    rf_wdata
                );

                check(
                    pc_debug === expected_pc[retire_count],
                    "Retired PC matches expected instr_mem address"
                );

                check(
                    inst_debug === instr_mem[retire_count],
                    "Retired instruction matches expected instruction"
                );

                check(
                    rf_we === 1'b1,
                    "ALU instruction asserts register write enable"
                );

                check(
                    rf_waddr === expected_rd[retire_count],
                    "Write-back destination register is correct"
                );

                check(
                    rf_wdata === expected_data[retire_count],
                    "Write-back result is correct"
                );

                retire_count = retire_count + 1;
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P02] Unexpected extra retirement pc=%08x inst=%08x",
                    pc_debug,
                    inst_debug
                );
            end
        end
    end

    initial begin
        /*
         * Program and expected architectural results.
         */

        instr_mem[0]       = 32'h00a00093; // addi x1,x0,10
        expected_rd[0]   = 5'd1;
        expected_data[0] = 32'd10;

        instr_mem[1]       = 32'h00300113; // addi x2,x0,3
        expected_rd[1]   = 5'd2;
        expected_data[1] = 32'd3;

        instr_mem[2]       = 32'h002081b3; // add x3,x1,x2
        expected_rd[2]   = 5'd3;
        expected_data[2] = 32'd13;

        instr_mem[3]       = 32'h40208233; // sub x4,x1,x2
        expected_rd[3]   = 5'd4;
        expected_data[3] = 32'd7;

        instr_mem[4]       = 32'h002112b3; // sll x5,x2,x2
        expected_rd[4]   = 5'd5;
        expected_data[4] = 32'd24;

        instr_mem[5]       = 32'h00112333; // slt x6,x2,x1
        expected_rd[5]   = 5'd6;
        expected_data[5] = 32'd1;

        instr_mem[6]       = 32'h001133b3; // sltu x7,x2,x1
        expected_rd[6]   = 5'd7;
        expected_data[6] = 32'd1;

        instr_mem[7]       = 32'h0020c433; // xor x8,x1,x2
        expected_rd[7]   = 5'd8;
        expected_data[7] = 32'd9;

        instr_mem[8]       = 32'h0020d4b3; // srl x9,x1,x2
        expected_rd[8]   = 5'd9;
        expected_data[8] = 32'd1;

        instr_mem[9]       = 32'hff000593; // addi x11,x0,-16
        expected_rd[9]   = 5'd11;
        expected_data[9] = 32'hfffffff0;

        instr_mem[10]       = 32'h4025d533; // sra x10,x11,x2
        expected_rd[10]   = 5'd10;
        expected_data[10] = 32'hfffffffe;

        instr_mem[11]       = 32'h0020e633; // or x12,x1,x2
        expected_rd[11]   = 5'd12;
        expected_data[11] = 32'd11;

        instr_mem[12]       = 32'h0020f6b3; // and x13,x1,x2
        expected_rd[12]   = 5'd13;
        expected_data[12] = 32'd2;

        instr_mem[13]       = 32'hffb08713; // addi x14,x1,-5
        expected_rd[13]   = 5'd14;
        expected_data[13] = 32'd5;

        instr_mem[14]       = 32'h00412793; // slti x15,x2,4
        expected_rd[14]   = 5'd15;
        expected_data[14] = 32'd1;

        instr_mem[15]       = 32'h00413813; // sltiu x16,x2,4
        expected_rd[15]   = 5'd16;
        expected_data[15] = 32'd1;

        instr_mem[16]       = 32'h00f0c893; // xori x17,x1,15
        expected_rd[16]   = 5'd17;
        expected_data[16] = 32'd5;

        instr_mem[17]       = 32'h00816913; // ori x18,x2,8
        expected_rd[17]   = 5'd18;
        expected_data[17] = 32'd11;

        instr_mem[18]       = 32'h0060f993; // andi x19,x1,6
        expected_rd[18]   = 5'd19;
        expected_data[18] = 32'd2;

        instr_mem[19]       = 32'h00211a13; // slli x20,x2,2
        expected_rd[19]   = 5'd20;
        expected_data[19] = 32'd12;

        instr_mem[20]       = 32'h0010da93; // srli x21,x1,1
        expected_rd[20]   = 5'd21;
        expected_data[20] = 32'd5;

        instr_mem[21]       = 32'h4025db13; // srai x22,x11,2
        expected_rd[21]   = 5'd22;
        expected_data[21] = 32'hfffffffc;

        instr_mem[22]       = 32'h12345bb7; // lui x23,0x12345
        expected_rd[22]   = 5'd23;
        expected_data[22] = 32'h12345000;

        instr_mem[23]       = 32'h01800c13; // addi x24,x0,24
        expected_rd[23]   = 5'd24;
        expected_data[23] = 32'd24;

        instr_mem[24]       = 32'h01900c93; // addi x25,x0,25
        expected_rd[24]   = 5'd25;
        expected_data[24] = 32'd25;

        instr_mem[25]       = 32'h01a00d13; // addi x26,x0,26
        expected_rd[25]   = 5'd26;
        expected_data[25] = 32'd26;

        instr_mem[26]       = 32'h01b00d93; // addi x27,x0,27
        expected_rd[26]   = 5'd27;
        expected_data[26] = 32'd27;

        instr_mem[27]       = 32'h01c00e13; // addi x28,x0,28
        expected_rd[27]   = 5'd28;
        expected_data[27] = 32'd28;

        instr_mem[28]       = 32'h01d00e93; // addi x29,x0,29
        expected_rd[28]   = 5'd29;
        expected_data[28] = 32'd29;

        instr_mem[29]       = 32'h01e00f13; // addi x30,x0,30
        expected_rd[29]   = 5'd30;
        expected_data[29] = 32'd30;

        instr_mem[30]       = 32'h01f00f93; // addi x31,x0,31
        expected_rd[30]   = 5'd31;
        expected_data[30] = 32'd31;

        for (send_index = 0; send_index < NUM_TESTS; send_index = send_index + 1)
            expected_pc[send_index] = send_index * 4;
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
        monitor_enable = 1'b0;

        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst = 1'b0;

        monitor_enable = 1'b1;

        for (send_index = 0;
             send_index < NUM_TESTS;
             send_index = send_index + 1) begin

            send_instruction(
                expected_pc[send_index],
                instr_mem[send_index]
            );
        end

        timeout_count = 0;

        while (retire_count < NUM_TESTS &&
               timeout_count < 140) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        /*
         * Allow the final x31 writeback to be sampled by the posedge
         * functional-coverage covergroup before simulation finishes.
         */
        @(posedge clk);
        #1;

        check(
            retire_count == NUM_TESTS,
            "All expected ALU instructions retired"
        );

        check(
            imem_addr === NUM_TESTS * 4,
            "Fetch PC advanced beyond complete ALU instr_mem"
        );

        check(
            dmem_req === 1'b0,
            "ALU instr_mem generated no data-memory request"
        );

        check(
            mem_we === 1'b0 && mem_re === 1'b0,
            "ALU instr_mem generated no memory side effects"
        );

        check(
            trap_taken === 1'b0,
            "ALU instr_mem generated no unexpected trap"
        );

        check(
            illegal_inst_dbg === 1'b0,
            "All tested ALU instructions decoded as legal"
        );

        $display("============================================================");
        $display("P02 ALU/WRITE-BACK FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d EXPECTED=%0d",
            pass_count,
            fail_count,
            retire_count,
            NUM_TESTS
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display("[PASS][P02] PROCESSOR ALU/WRITE-BACK PASSED");
            $finish;
        end
        else begin
            $display("[FAIL][P02] PROCESSOR ALU/WRITE-BACK FAILED");
            $fatal(1);
        end
    end

    initial begin
        #20000;
        $display(
            "[FAIL][P02] GLOBAL TIMEOUT pc=%08x inst=%08x retires=%0d",
            pc_debug,
            inst_debug,
            retire_count
        );
        $fatal(1);
    end

endmodule
