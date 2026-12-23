`timescale 1ns/1ps

module tb_p08_exceptions_mtval;

    localparam integer NUM_TESTS = 8;
    localparam integer EXPECTED_RETIRES = 6;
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
    integer jal_count;
    integer jalr_count;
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
                $display("[PASS][P08] %0s", message);
            end
            else begin
                fail_count = fail_count + 1;
                $display(
                    "[FAIL][P08] %0s time=%0t pc=%08x inst=%08x rd=x%0d data=%08x",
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
                "[FETCH][P08] pc=%08x inst=%08x time=%0t",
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
     * JAL/JALR architectural retirement scoreboard.
     *
     * Expected retired-PC sequence:
     *   0x00, 0x04, 0x0c, 0x10, 0x18, 0x1c
     *
     * PC 0x08 is flushed by JAL.
     * PC 0x14 is flushed by JALR.
     */
    always @(negedge clk) begin
        if (monitor_enable && !rst && dut.valid_MW) begin
            if (retire_count < EXPECTED_RETIRES) begin
                $display(
                    "[RETIRE][P08] index=%0d pc=%08x inst=%08x rf_we=%0b rd=x%0d data=%08x time=%0t",
                    retire_count,
                    pc_debug,
                    inst_debug,
                    rf_we,
                    rf_waddr,
                    rf_wdata,
                    $time
                );

                check(
                    pc_debug === expected_pc[retire_count],
                    "Retired PC matches expected JAL/JALR flow"
                );

                check(
                    inst_debug === instr_mem[expected_pc[retire_count] >> 2],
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
                        "Write-back or link-register value is correct"
                    );
                end

                if (inst_debug[6:0] == 7'b1101111)
                    jal_count = jal_count + 1;

                if (inst_debug[6:0] == 7'b1100111)
                    jalr_count = jalr_count + 1;

                if (pc_debug == 32'h00000008 ||
                    pc_debug == 32'h00000014 ||
                    (rf_we && rf_waddr == 5'd2 &&
                     rf_wdata == 32'd99) ||
                    (rf_we && rf_waddr == 5'd4 &&
                     rf_wdata == 32'd99)) begin

                    wrong_path_write_count = wrong_path_write_count + 1;
                    fail_count = fail_count + 1;

                    $display(
                        "[FAIL][P08] Wrong-path instruction committed pc=%08x rd=x%0d data=%08x",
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
                    "[FAIL][P08] Unexpected extra retirement pc=%08x inst=%08x",
                    pc_debug,
                    inst_debug
                );
            end
        end
    end

    initial begin
        /*
         * 0x00: addi x3,x0,0x19
         * 0x04: jal  x5,+8       -> target 0x0c, link x5=0x08
         * 0x08: addi x2,x0,99    -> wrong path; must be flushed
         * 0x0c: addi x7,x5,1     -> x7=9
         * 0x10: jalr x6,0(x3)    -> x3=0x19, target becomes 0x18
         *                           because JALR clears bit 0;
         *                           link x6=0x14
         * 0x14: addi x4,x0,99    -> wrong path; must be flushed
         * 0x18: addi x8,x6,1     -> x8=0x15
         * 0x1c: add  x9,x5,x6    -> x9=0x1c
         */

        instr_mem[0] = 32'h01900193; // addi x3,x0,25
        instr_mem[1] = 32'h008002ef; // jal  x5,+8
        instr_mem[2] = 32'h06300113; // wrong-path addi x2,x0,99
        instr_mem[3] = 32'h00128393; // addi x7,x5,1
        instr_mem[4] = 32'h00018367; // jalr x6,0(x3)
        instr_mem[5] = 32'h06300213; // wrong-path addi x4,x0,99
        instr_mem[6] = 32'h00130413; // addi x8,x6,1
        instr_mem[7] = 32'h006284b3; // add x9,x5,x6

        expected_pc[0]    = 32'h00000000;
        expected_rf_we[0] = 1'b1;
        expected_rd[0]    = 5'd3;
        expected_data[0]  = 32'h00000019;

        expected_pc[1]    = 32'h00000004;
        expected_rf_we[1] = 1'b1;
        expected_rd[1]    = 5'd5;
        expected_data[1]  = 32'h00000008;

        expected_pc[2]    = 32'h0000000c;
        expected_rf_we[2] = 1'b1;
        expected_rd[2]    = 5'd7;
        expected_data[2]  = 32'h00000009;

        expected_pc[3]    = 32'h00000010;
        expected_rf_we[3] = 1'b1;
        expected_rd[3]    = 5'd6;
        expected_data[3]  = 32'h00000014;

        expected_pc[4]    = 32'h00000018;
        expected_rf_we[4] = 1'b1;
        expected_rd[4]    = 5'd8;
        expected_data[4]  = 32'h00000015;

        expected_pc[5]    = 32'h0000001c;
        expected_rf_we[5] = 1'b1;
        expected_rd[5]    = 5'd9;
        expected_data[5]  = 32'h0000001c;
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
        jal_count              = 0;
        jalr_count             = 0;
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
            "All expected JAL/JALR-flow instructions retired"
        );

        check(
            jal_count == 1,
            "Exactly one JAL instruction retired"
        );

        check(
            jalr_count == 1,
            "Exactly one JALR instruction retired"
        );

        check(
            wrong_path_write_count == 0,
            "Both wrong-path instructions were flushed"
        );

        check(
            imem_addr === 32'h00000020,
            "Fetch PC reached address 0x20 after JAL/JALR program"
        );

        check(
            dmem_req === 1'b0,
            "JAL/JALR program generated no data-memory request"
        );

        check(
            mem_we === 1'b0 && mem_re === 1'b0,
            "JAL/JALR program generated no memory side effect"
        );

        check(
            trap_taken === 1'b0,
            "JAL/JALR program generated no unexpected trap"
        );

        check(
            illegal_inst_dbg === 1'b0,
            "JAL and JALR decoded as legal instructions"
        );

        $display("============================================================");
        $display("P08 EXCEPTIONS AND MTVAL FINAL RESULT");
        $display(
            "PASS=%0d FAIL=%0d RETIRES=%0d EXPECTED=%0d",
            pass_count,
            fail_count,
            retire_count,
            EXPECTED_RETIRES
        );
        $display("============================================================");

        if (fail_count == 0) begin
            $display("[PASS][P08] PROCESSOR EXCEPTIONS AND MTVAL PASSED");
            $finish;
        end
        else begin
            $display("[FAIL][P08] PROCESSOR EXCEPTIONS AND MTVAL FAILED");
            $fatal(1);
        end
    end

    initial begin
        #20000;
        $display(
            "[FAIL][P08] GLOBAL TIMEOUT pc=%08x inst=%08x retires=%0d",
            pc_debug,
            inst_debug,
            retire_count
        );
        $fatal(1);
    end

endmodule
