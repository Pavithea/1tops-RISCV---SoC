
`timescale 1ns/1ps

module tb_smoke;

    // =============================================
    // 1. Clock and reset
    // =============================================

    logic clk = 0;
    logic rst = 1;

    // 50 MHz clock: 20 ns period
    always #10 clk = ~clk;

    // =============================================
    // 2. Instruction memory interface
    // =============================================

    wire        imem_req;
    wire [31:0] imem_addr;
    wire        imem_ready;
    wire [31:0] imem_rdata;
    wire [31:0] imem_resp_addr;
    wire        imem_error;

    // =============================================
    // 3. Data memory interface
    // =============================================

    wire        dmem_req;
    wire        dmem_wr;
    wire [31:0] dmem_addr;
    wire [2:0]  dmem_acc_mode;
    wire [31:0] dmem_wdata;
    wire        dmem_ready;
    wire [31:0] dmem_rdata;
    wire        dmem_error;

    // =============================================
    // 4. AXI4-Lite interface
    // =============================================

    wire [31:0] awaddr;
    wire        awvalid;
    wire        awready;

    wire [31:0] wdata;
    wire [3:0]  wstrb;
    wire        wvalid;
    wire        wready;

    wire [1:0]  bresp;
    wire        bvalid;
    wire        bready;

    wire [31:0] araddr;
    wire        arvalid;
    wire        arready;

    wire [31:0] rdata;
    wire [1:0]  rresp;
    wire        rvalid;
    wire        rready;

    // =============================================
    // 5. Processor debug signals
    // =============================================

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

    // =============================================
    // 6. Final processor RTL
    // =============================================

    processor_soc dut (

        .clk             (clk),
        .rst             (rst),

        .timer_irq       (1'b0),
        .software_irq    (1'b0),
        .external_irq    (1'b0),

        .imem_req        (imem_req),
        .imem_addr       (imem_addr),
        .imem_ready      (imem_ready),
        .imem_rdata      (imem_rdata),
        .imem_resp_addr  (imem_resp_addr),
        .imem_error      (imem_error),

        .dmem_req        (dmem_req),
        .dmem_wr         (dmem_wr),
        .dmem_addr       (dmem_addr),
        .dmem_acc_mode   (dmem_acc_mode),
        .dmem_wdata      (dmem_wdata),
        .dmem_ready      (dmem_ready),
        .dmem_rdata      (dmem_rdata),
        .dmem_error      (dmem_error),

        .pc_debug        (pc_debug),
        .inst_debug      (inst_debug),

        .rf_we           (rf_we),
        .rf_waddr        (rf_waddr),
        .rf_wdata        (rf_wdata),

        .mem_we          (mem_we),
        .mem_re          (mem_re),
        .mem_addr        (mem_addr),
        .mem_wdata       (mem_wdata),
        .mem_rdata       (mem_rdata),

        .br_taken_dbg    (br_taken_dbg),
        .trap_taken      (trap_taken),
        .epc_debug       (epc_debug),
        .timer_irq_dbg   (timer_irq_dbg),
        .illegal_inst_dbg(illegal_inst_dbg)
    );

    // =============================================
    // 7. Final AXI master wrapper
    // =============================================

    rv32i_axi_master_wrapper #(
        .IMEM_BASE(32'h00000000),
        .DMEM_BASE(32'h00000000)
    ) axi_master (

        .clk             (clk),
        .rst             (rst),

        .imem_req        (imem_req),
        .imem_addr       (imem_addr),
        .imem_ready      (imem_ready),
        .imem_rdata      (imem_rdata),
        .imem_resp_addr  (imem_resp_addr),
        .imem_error      (imem_error),

        .dmem_req        (dmem_req),
        .dmem_wr         (dmem_wr),
        .dmem_addr       (dmem_addr),
        .dmem_acc_mode   (dmem_acc_mode),
        .dmem_wdata      (dmem_wdata),
        .dmem_ready      (dmem_ready),
        .dmem_rdata      (dmem_rdata),
        .dmem_error      (dmem_error),

        .M_AXI_AWADDR    (awaddr),
        .M_AXI_AWVALID   (awvalid),
        .M_AXI_AWREADY   (awready),

        .M_AXI_WDATA     (wdata),
        .M_AXI_WSTRB     (wstrb),
        .M_AXI_WVALID    (wvalid),
        .M_AXI_WREADY    (wready),

        .M_AXI_BRESP     (bresp),
        .M_AXI_BVALID    (bvalid),
        .M_AXI_BREADY    (bready),

        .M_AXI_ARADDR    (araddr),
        .M_AXI_ARVALID   (arvalid),
        .M_AXI_ARREADY   (arready),

        .M_AXI_RDATA     (rdata),
        .M_AXI_RRESP     (rresp),
        .M_AXI_RVALID    (rvalid),
        .M_AXI_RREADY    (rready)
    );

    // =============================================
    // 8. Our random AXI memory model
    // =============================================

    axi_random_memory u_memory (

        .clk     (clk),
        .rst     (rst),

        .awaddr  (awaddr),
        .awvalid (awvalid),
        .awready (awready),

        .wdata   (wdata),
        .wstrb   (wstrb),
        .wvalid  (wvalid),
        .wready  (wready),

        .bresp   (bresp),
        .bvalid  (bvalid),
        .bready  (bready),

        .araddr  (araddr),
        .arvalid (arvalid),
        .arready (arready),

        .rdata   (rdata),
        .rresp   (rresp),
        .rvalid  (rvalid),
        .rready  (rready)
    );

    // =============================================
    

    // ====================================================
    // 9. Smoke-test configuration
    // ====================================================

    localparam integer MEM_WORDS = 65536;

    localparam logic [31:0] SIG_BASE =
        32'h00020000;

    localparam logic [31:0] SIG_END =
        32'h0002003c;

    localparam logic [31:0] BSS_ADDR =
        32'h0000026c;

    localparam logic [31:0] COMPLETE_MAGIC =
        32'h600d600d;

    localparam integer MAX_CYCLES = 100000;

    logic [31:0] expected [0:15];

    string hex_file;

    integer image_fd;
    integer i;
    integer cycle = 0;

    integer completed_instructions = 0;

    integer ar_count = 0;
    integer r_count  = 0;

    integer aw_count = 0;
    integer w_count  = 0;
    integer b_count  = 0;

    integer signature_count = 0;

    integer signature_index;

    bit aw_seen = 0;
    bit w_seen = 0;

    bit bss_cleared = 0;
    bit completion_response = 0;

    logic [31:0] saved_awaddr;
    logic [31:0] saved_wdata;
    logic [3:0]  saved_wstrb;

    // ====================================================
    // 10. Memory initialization
    // ====================================================

    initial begin

        if (!$value$plusargs("HEX=%s", hex_file))
            $fatal(1, "HEX plusarg is required");

        image_fd = $fopen(hex_file, "r");

        if (image_fd == 0)
            $fatal(1, "Cannot open HEX file");

        $fclose(image_fd);

        // Deliberately use nonzero memory contents.
        // This prevents BSS clearing from passing trivially.

        for (i = 0; i < MEM_WORDS; i = i + 1)
            u_memory.mem[i] = 32'ha5a5a5a5;

        // Load exactly 155 initialized program words.

        $readmemh(hex_file, u_memory.mem, 0, 154);

        // Verify the first startup instruction.

        if (u_memory.mem[0] !== 32'h00040117)
            $fatal(1, "Incorrect initial instruction");

        // BSS must still contain the nonzero sentinel.

        if (u_memory.mem[BSS_ADDR >> 2]
                !== 32'ha5a5a5a5)
            $fatal(1, "BSS preinitialization failed");

        // Expected signature results

        expected[0]  = 32'h0000001c;
        expected[1]  = 32'h00000012;
        expected[2]  = 32'h00000005;
        expected[3]  = 32'h00000017;
        expected[4]  = 32'h00000012;
        expected[5]  = 32'h0000005c;
        expected[6]  = 32'h00000073;
        expected[7]  = 32'h00000004;
        expected[8]  = 32'h00000003;
        expected[9]  = 32'hfffffffc;
        expected[10] = 32'hfffffffd;
        expected[11] = 32'h00000000;
        expected[12] = 32'h0000001c;
        expected[13] = 32'h13579bdf;
        expected[14] = 32'h11223344;
        expected[15] = COMPLETE_MAGIC;

        $display("========================================");
        $display("RV32I BARE-METAL C SMOKE TEST");
        $display("========================================");
        $display("HEX file: %s", hex_file);
        $display("Loaded program words: 155");
        $display("Memory capacity: 256 KiB");
        $display("Clock frequency: 50 MHz");
        $display("Signature base: %h", SIG_BASE);
        $display("BSS initial value: %h",
                 u_memory.mem[BSS_ADDR >> 2]);

        // Active-high synchronous reset.
        // Release reset on the falling edge.

        repeat (5) @(negedge clk);

        if (imem_addr !== 32'h00000000)
            $fatal(1, "Incorrect reset PC: %h",
                   imem_addr);

        rst = 0;

        $display("Reset released");

    end

    // ====================================================
    // 11. Optional waveform generation
    // ====================================================

    initial begin

        if ($test$plusargs("WAVES")) begin

            $dumpfile("smoke_test.vcd");

            $dumpvars(1, tb_smoke);
            $dumpvars(1, dut);
            $dumpvars(1, axi_master);

        end

    end

    // ====================================================
    // 12. Runtime verification
    // ====================================================

    always @(posedge clk) begin

        if (!rst) begin

            cycle = cycle + 1;

            // Prevent an infinite simulation.

            if (cycle > MAX_CYCLES)
                $fatal(1,
                       "TIMEOUT cycle=%0d PC=%h INST=%h",
                       cycle, pc_debug, inst_debug);

            // Detect unexpected exceptions.

            if (trap_taken || illegal_inst_dbg)
                $fatal(1,
                       "Unexpected trap PC=%h INST=%h",
                       pc_debug, inst_debug);

            if (imem_ready && imem_error)
                $fatal(1, "Instruction memory error");

            if (dmem_ready && dmem_error)
                $fatal(1, "Data memory error");

            // Count valid MW completions.
            // This follows the Task 5.6 monitoring convention.

            if (dut.valid_MW && !dut.data_wait)
                completed_instructions =
                    completed_instructions + 1;

            // AXI read-channel counters

            if (arvalid && arready)
                ar_count = ar_count + 1;

            if (rvalid && rready) begin

                r_count = r_count + 1;

                if (rresp !== 2'b00)
                    $fatal(1, "AXI read response error");

            end

            // Capture write address handshake

            if (awvalid && awready) begin

                if (aw_seen)
                    $fatal(1,
                           "Unexpected overlapping AW");

                saved_awaddr = awaddr;

                aw_seen = 1;

                aw_count = aw_count + 1;

            end

            // Capture write data handshake

            if (wvalid && wready) begin

                if (w_seen)
                    $fatal(1,
                           "Unexpected overlapping W");

                saved_wdata = wdata;
                saved_wstrb = wstrb;

                w_seen = 1;

                w_count = w_count + 1;

            end

            // Verify completed AXI write transactions

            if (bvalid && bready) begin

                b_count = b_count + 1;

                if (!aw_seen || !w_seen)
                    $fatal(1,
                           "B response without AW/W");

                if (bresp !== 2'b00)
                    $fatal(1,
                           "AXI write response error");

                // Confirm actual BSS clearing.

                if (saved_awaddr == BSS_ADDR &&
                    saved_wstrb == 4'hf &&
                    saved_wdata == 32'h00000000) begin

                    if (u_memory.mem[BSS_ADDR >> 2]
                            !== 32'h00000000)
                        $fatal(1,
                               "BSS clear did not commit");

                    bss_cleared = 1;

                    $display(
                        "[PASS] BSS cleared at cycle %0d",
                        cycle);

                end

                // Verify every signature write.

                if (saved_awaddr >= SIG_BASE &&
                    saved_awaddr <= SIG_END) begin

                    signature_index =
                        (saved_awaddr - SIG_BASE) >> 2;

                    if (saved_awaddr[1:0] != 2'b00)
                        $fatal(1,
                               "Unaligned signature address");

                    if (signature_index != signature_count)
                        $fatal(1,
                               "Unexpected signature order");

                    if (saved_wstrb !== 4'hf)
                        $fatal(1,
                               "Incorrect signature strobe");

                    if (saved_wdata
                            !== expected[signature_index])
                        $fatal(1,
                               "SIGNATURE FAIL index=%0d expected=%h actual=%h",
                               signature_index,
                               expected[signature_index],
                               saved_wdata);

                    if (u_memory.mem[saved_awaddr >> 2]
                            !== expected[signature_index])
                        $fatal(1,
                               "Signature memory mismatch");

                    $display(
                        "[PASS] SIGNATURE[%0d] addr=%h data=%h cycle=%0d",
                        signature_index,
                        saved_awaddr,
                        saved_wdata,
                        cycle
                    );

                    signature_count =
                        signature_count + 1;

                    if (saved_awaddr == SIG_END)
                        completion_response = 1;

                end

                aw_seen = 0;
                w_seen = 0;

            end

            // ============================================
            // 13. Completion detection
            // ============================================

            // Wait until the final store has completed
            // its AXI response and the processor samples
            // the data-memory ready signal.

            if (completion_response &&
                dut.valid_MW &&
                !dut.data_wait &&
                dmem_req &&
                dmem_wr &&
                dmem_ready &&
                dmem_addr == SIG_END) begin

                if (signature_count != 16)
                    $fatal(1,
                           "Incomplete signature");

                if (!bss_cleared)
                    $fatal(1,
                           "BSS clear was not observed");

                if (aw_count != w_count ||
                    aw_count != b_count)
                    $fatal(1,
                           "AXI write counts mismatch");

                if (ar_count != r_count)
                    $fatal(1,
                           "AXI read counts mismatch");

                @(negedge clk);

                // Independently check final memory.

                for (i = 0; i < 16; i = i + 1) begin

                    if (u_memory.mem[
                            (SIG_BASE >> 2) + i]
                            !== expected[i])
                        $fatal(1,
                               "Final memory mismatch index=%0d",
                               i);

                end

                $display("");
                $display("========================================");
                $display("SMOKE TEST FINAL RESULTS");
                $display("========================================");

                $display("Signature checks       = %0d/16",
                         signature_count);

                $display("Total cycles           = %0d",
                         cycle);

                $display("MW completions         = %0d",
                         completed_instructions);

                $display("Simulated execution ns = %0d",
                         cycle * 20);

                $display("AXI AR handshakes      = %0d",
                         ar_count);

                $display("AXI R handshakes       = %0d",
                         r_count);

                $display("AXI AW handshakes      = %0d",
                         aw_count);

                $display("AXI W handshakes       = %0d",
                         w_count);

                $display("AXI B handshakes       = %0d",
                         b_count);

                $display("BSS initialization     = PASS");
                $display("Software arithmetic    = PASS");
                $display("Stack/function test    = PASS");
                $display("Initialized data       = PASS");
                $display("Final signature        = PASS");

                $display("TEST PASSED");

                $finish;

            end

        end

    end

endmodule

