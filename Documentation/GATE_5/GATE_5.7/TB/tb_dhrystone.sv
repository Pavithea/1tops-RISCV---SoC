
`timescale 1ns/1ps

module tb_dhrystone;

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
    

    // ====================================================
    // DHRYSTONE CONFIGURATION
    // ====================================================

    localparam integer MEMORY_WORDS = 65536;
    localparam integer SIG_WORDS = 24;

    localparam logic [31:0] SIG_BASE =
        32'h00020000;

    localparam logic [31:0] SIG_END =
        32'h0002005c;

    localparam logic [31:0] START_ADDR =
        32'h00020100;

    localparam logic [31:0] STOP_ADDR =
        32'h00020104;

    localparam logic [31:0] START_MAGIC =
        32'h53544152;

    localparam logic [31:0] STOP_MAGIC =
        32'h53544f50;

    localparam logic [31:0] COMPLETE_MAGIC =
        32'h600d600d;

    logic [31:0] expected [0:SIG_WORDS-1];

    logic [31:0] bss_start;
    logic [31:0] bss_end;
    logic [31:0] bss_next;

    integer image_words;
    integer iterations;
    integer i;
    integer fd;

    integer signature_count = 0;
    integer signature_index;
    integer bss_count = 0;

    longint unsigned cycle = 0;
    longint unsigned max_cycles;

    longint unsigned start_cycle = 0;
    longint unsigned stop_cycle = 0;

    longint unsigned ar_count = 0;
    longint unsigned r_count  = 0;
    longint unsigned aw_count = 0;
    longint unsigned w_count  = 0;
    longint unsigned b_count  = 0;

    longint unsigned mw_count = 0;
    longint unsigned mw_start = 0;
    longint unsigned mw_stop  = 0;

    bit started = 0;
    bit stopped = 0;

    bit aw_seen = 0;
    bit w_seen = 0;
    bit completion_response = 0;

    logic [31:0] saved_awaddr;
    logic [31:0] saved_wdata;
    logic [3:0] saved_wstrb;

    string hex_file;
    string signature_file;

    // ====================================================
    // MEMORY INITIALIZATION
    // ====================================================

    initial begin

        if (!$value$plusargs("HEX=%s", hex_file))
            $fatal(1, "HEX argument missing");

        if (!$value$plusargs("EXPECTED=%s",
                            signature_file))
            $fatal(1, "EXPECTED argument missing");

        if (!$value$plusargs("WORDS=%d", image_words))
            $fatal(1, "WORDS argument missing");

        if (!$value$plusargs("ITERATIONS=%d",
                            iterations))
            $fatal(1, "ITERATIONS argument missing");

        if (!$value$plusargs("BSS_START=%h", bss_start))
            $fatal(1, "BSS_START argument missing");

        if (!$value$plusargs("BSS_END=%h", bss_end))
            $fatal(1, "BSS_END argument missing");

        if (!$value$plusargs("MAX_CYCLES=%d",
                            max_cycles))
            max_cycles = 50000000;

        if (image_words <= 0 ||
            image_words > MEMORY_WORDS)
            $fatal(1, "Invalid program image size");

        if (bss_start >= bss_end ||
            bss_end > SIG_BASE ||
            bss_start[1:0] != 0 ||
            bss_end[1:0] != 0 ||
            image_words * 4 > bss_start)
            $fatal(1, "Invalid BSS boundaries");

        fd = $fopen(hex_file, "r");

        if (!fd)
            $fatal(1, "Cannot open program HEX");

        $fclose(fd);

        fd = $fopen(signature_file, "r");

        if (!fd)
            $fatal(1, "Cannot open expected signature");

        $fclose(fd);

        // Initialize RAM to a nonzero sentinel.

        for (i = 0; i < MEMORY_WORDS; i = i + 1)
            u_memory.mem[i] = 32'ha5a5a5a5;

        $readmemh(hex_file, u_memory.mem,
                  0, image_words-1);

        $readmemh(signature_file, expected);

        if (expected[0] !== iterations)
            $fatal(1, "Iteration mismatch");

        if (expected[23] !== COMPLETE_MAGIC)
            $fatal(1, "Invalid expected signature");

        if (u_memory.mem[0] !== 32'h00040117)
            $fatal(1, "Invalid startup instruction");

        // Confirm that BSS is not already zero.

        for (i = bss_start >> 2;
             i < (bss_end >> 2);
             i = i + 1) begin

            if (u_memory.mem[i] !== 32'ha5a5a5a5)
                $fatal(1, "BSS sentinel mismatch");

        end

        bss_next = bss_start;

        $display("========================================");
        $display("DHRYSTONE 2.1 RTL BENCHMARK");
        $display("========================================");
        $display("Iterations    = %0d", iterations);
        $display("Program words = %0d", image_words);
        $display("Clock         = 50 MHz");
        $display("Memory        = 256 KiB AXI RAM");
        $display("BSS range     = %h to %h",
                 bss_start, bss_end);

        repeat (5) @(negedge clk);

        if (imem_addr !== 32'h00000000)
            $fatal(1, "Reset PC mismatch");

        rst = 0;

        $display("Reset released");

    end

    // ====================================================
    // OPTIONAL WAVEFORMS
    // ====================================================

    initial begin

        if ($test$plusargs("WAVES")) begin

            $dumpfile("dhrystone.vcd");

            $dumpvars(1, tb_dhrystone);
            $dumpvars(1, dut);
            $dumpvars(1, axi_master);

        end

    end

    // ====================================================
    // RUNTIME MONITOR AND SIGNATURE SCOREBOARD
    // ====================================================

    always @(posedge clk) begin

        if (!rst) begin

            cycle = cycle + 1;

            if (cycle > max_cycles)
                $fatal(1,
                    "TIMEOUT cycle=%0d PC=%h INST=%h",
                    cycle, pc_debug, inst_debug);

            // Periodic progress notification.

            if (cycle % 1000000 == 0)
                $display(
                    "[PROGRESS] cycle=%0d PC=%h started=%0d stopped=%0d",
                    cycle, pc_debug, started, stopped);

            if (trap_taken || illegal_inst_dbg)
                $fatal(1,
                    "Unexpected trap PC=%h INST=%h",
                    pc_debug, inst_debug);

            if (imem_ready && imem_error)
                $fatal(1, "Instruction memory error");

            if (dmem_ready && dmem_error)
                $fatal(1, "Data memory error");

            if (dut.valid_MW && !dut.data_wait)
                mw_count = mw_count + 1;

            // AXI read channel

            if (arvalid && arready) begin

                ar_count = ar_count + 1;

                if (araddr >= 32'h00040000)
                    $fatal(1, "Out-of-range read");

            end

            if (rvalid && rready) begin

                r_count = r_count + 1;

                if (rresp !== 2'b00)
                    $fatal(1, "AXI read error");

            end

            // AXI write address channel

            if (awvalid && awready) begin

                if (aw_seen)
                    $fatal(1, "Overlapping AW");

                saved_awaddr = awaddr;

                if (saved_awaddr >= 32'h00040000)
                    $fatal(1, "Out-of-range write");

                aw_seen = 1;

                aw_count = aw_count + 1;

            end

            // AXI write data channel

            if (wvalid && wready) begin

                if (w_seen)
                    $fatal(1, "Overlapping W");

                saved_wdata = wdata;
                saved_wstrb = wstrb;

                w_seen = 1;

                w_count = w_count + 1;

            end

            // Completed AXI write transactions

            if (bvalid && bready) begin

                b_count = b_count + 1;

                if (!aw_seen || !w_seen)
                    $fatal(1, "B without AW/W");

                if (bresp !== 2'b00)
                    $fatal(1, "AXI write error");

                // Verify every startup BSS clear.
                // Startup clears consecutive words.

                if (bss_next < bss_end) begin

                    if (saved_awaddr !== bss_next ||
                        saved_wdata !== 32'h00000000 ||
                        saved_wstrb !== 4'hf)
                        $fatal(1,
                            "Incorrect BSS clear addr=%h expected=%h",
                            saved_awaddr, bss_next);

                    if (u_memory.mem[bss_next >> 2]
                            !== 32'h00000000)
                        $fatal(1, "BSS write did not commit");

                    bss_next = bss_next + 4;

                    bss_count = bss_count + 1;

                    if (bss_next == bss_end)
                        $display(
                            "[PASS] BSS cleared: %0d words cycle=%0d",
                            bss_count, cycle);

                end

                // ========================================
                // BENCHMARK START MARKER
                // ========================================

                if (saved_awaddr == START_ADDR) begin

                    if (started || stopped)
                        $fatal(1, "Duplicate START");

                    if (saved_wdata !== START_MAGIC ||
                        saved_wstrb !== 4'hf)
                        $fatal(1, "Invalid START marker");

                    if (bss_next != bss_end)
                        $fatal(1, "BSS not fully initialized");

                    if (u_memory.mem[START_ADDR >> 2]
                            !== START_MAGIC)
                        $fatal(1, "START not committed");

                    started = 1;

                    start_cycle = cycle;
                    mw_start = mw_count;

                    $display(
                        "[BENCH_START] cycle=%0d",
                        start_cycle);

                end

                // ========================================
                // BENCHMARK STOP MARKER
                // ========================================

                if (saved_awaddr == STOP_ADDR) begin

                    if (!started || stopped)
                        $fatal(1, "Invalid STOP order");

                    if (saved_wdata !== STOP_MAGIC ||
                        saved_wstrb !== 4'hf)
                        $fatal(1, "Invalid STOP marker");

                    if (u_memory.mem[STOP_ADDR >> 2]
                            !== STOP_MAGIC)
                        $fatal(1, "STOP not committed");

                    stopped = 1;

                    stop_cycle = cycle;
                    mw_stop = mw_count;

                    $display(
                        "[BENCH_STOP] cycle=%0d",
                        stop_cycle);

                end

                // ========================================
                // FINAL BENCHMARK SIGNATURE CHECKS
                // ========================================

                if (saved_awaddr >= SIG_BASE &&
                    saved_awaddr <= SIG_END) begin

                    if (saved_awaddr == SIG_END &&
                        saved_wdata == 32'hbad00001)
                        $fatal(1, "Benchmark heap exhausted");

                    if (!started || !stopped)
                        $fatal(1,
                            "Signature before benchmark stop");

                    if (saved_awaddr[1:0] != 0)
                        $fatal(1, "Unaligned signature");

                    signature_index =
                        (saved_awaddr - SIG_BASE) >> 2;

                    if (signature_index != signature_count)
                        $fatal(1,
                            "Unexpected signature order");

                    if (saved_wstrb !== 4'hf)
                        $fatal(1, "Invalid signature strobe");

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
                        cycle);

                    signature_count =
                        signature_count + 1;

                    if (saved_awaddr == SIG_END)
                        completion_response = 1;

                end

                aw_seen = 0;
                w_seen = 0;

            end

            // ============================================
            // FINAL PROCESSOR-SIDE COMPLETION
            // ============================================

            if (completion_response &&
                dut.valid_MW &&
                !dut.data_wait &&
                dmem_req &&
                dmem_wr &&
                dmem_ready &&
                dmem_addr == SIG_END) begin

                if (signature_count != SIG_WORDS)
                    $fatal(1, "Incomplete signature");

                if (!started || !stopped ||
                    stop_cycle <= start_cycle)
                    $fatal(1, "Invalid timing markers");

                if (bss_next != bss_end)
                    $fatal(1, "Incomplete BSS initialization");

                if (aw_seen || w_seen ||
                    aw_count != w_count ||
                    aw_count != b_count)
                    $fatal(1, "AXI write counts mismatch");

                if (ar_count != r_count)
                    $fatal(1, "AXI read counts mismatch");

                @(negedge clk);

                // Independently verify final RAM signature.

                for (i = 0; i < SIG_WORDS; i = i + 1)
                    if (u_memory.mem[
                            (SIG_BASE >> 2) + i]
                            !== expected[i])
                        $fatal(1,
                            "Final memory mismatch index=%0d",
                            i);

                $display("");
                $display("========================================");
                $display("DHRYSTONE FINAL RESULTS");
                $display("========================================");

                $display("Iterations             = %0d",
                         iterations);

                $display("Signature checks       = %0d/24",
                         signature_count);

                $display("BSS words cleared      = %0d",
                         bss_count);

                $display("Start cycle            = %0d",
                         start_cycle);

                $display("Stop cycle             = %0d",
                         stop_cycle);

                $display("Benchmark cycles       = %0d",
                         stop_cycle - start_cycle);

                $display("Total cycles           = %0d",
                         cycle);

                $display("Benchmark MW count     = %0d",
                         mw_stop - mw_start);

                $display("Total MW count         = %0d",
                         mw_count);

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

                $display("Benchmark correctness  = PASS");

                $display("TEST PASSED");

                $finish;

            end

        end

    end

endmodule

