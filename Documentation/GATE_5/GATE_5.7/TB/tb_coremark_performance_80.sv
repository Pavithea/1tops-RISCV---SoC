
`timescale 1ns/1ps

module tb_coremark;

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
    

    // ====================================================
    // COREMARK CONFIGURATION
    // ====================================================

    localparam logic [31:0] START_ADDR   = 32'h00020100;
    localparam logic [31:0] STOP_ADDR    = 32'h00020104;
    localparam logic [31:0] TICKS_ADDR   = 32'h00020108;
    localparam logic [31:0] CONSOLE_ADDR = 32'h0002010c;
    localparam logic [31:0] DONE_ADDR    = 32'h00020110;

    localparam logic [31:0] START_MAGIC = 32'h53544152;
    localparam logic [31:0] STOP_MAGIC  = 32'h53544f50;
    localparam logic [31:0] DONE_MAGIC  = 32'h600d600d;

    localparam logic [31:0] GUARD_1 = 32'h00000d64;
    localparam logic [31:0] TRAP_1  = 32'h00000d68;
    localparam logic [31:0] GUARD_2 = 32'h00001060;
    localparam logic [31:0] TRAP_2  = 32'h00001064;

    localparam logic [31:0] TEXT_END = 32'h00002b60;

    string hex_file;
    string console_file;

    integer image_words;
    integer i;
    integer console_fd;
    integer bss_count = 0;
    integer console_count = 0;

    logic [31:0] bss_start;
    logic [31:0] bss_end;
    logic [31:0] bss_next;

    longint unsigned cycle = 0;
    longint unsigned max_cycles = 50000000;

    longint unsigned start_cycle = 0;
    longint unsigned stop_cycle = 0;
    longint unsigned elapsed = 0;

    longint unsigned ar_count = 0;
    longint unsigned r_count  = 0;
    longint unsigned aw_count = 0;
    longint unsigned w_count  = 0;
    longint unsigned b_count  = 0;

    longint unsigned mw_count = 0;
    longint unsigned mw_start = 0;
    longint unsigned mw_stop = 0;

    // EXTENDED_PROGRESS_MONITOR

    longint unsigned previous_mw_count = 0;

    longint unsigned list_call_count = 0;

    longint unsigned previous_list_calls = 0;

    logic [31:0] last_mw_pc = 32'h00000000;

    logic [31:0] last_mw_inst = 32'h00000000;


    bit started = 0;
    bit stopped = 0;
    bit done_response = 0;

    bit aw_seen = 0;
    bit w_seen = 0;

    logic [31:0] saved_addr;
    logic [31:0] saved_data;
    logic [3:0] saved_strb;

    function automatic bit forbidden_pc(
        input logic [31:0] pc
    );

        return pc == GUARD_1 ||
               pc == TRAP_1  ||
               pc == GUARD_2 ||
               pc == TRAP_2;

    endfunction

    // ====================================================
    // INITIALIZATION
    // ====================================================

    initial begin

        if (!$value$plusargs("HEX=%s", hex_file))
            $fatal(1, "Missing HEX");

        if (!$value$plusargs("CONSOLE=%s", console_file))
            $fatal(1, "Missing console output path");

        if (!$value$plusargs("WORDS=%d", image_words))
            $fatal(1, "Missing program size");

        if (!$value$plusargs("BSS_START=%h", bss_start))
            $fatal(1, "Missing BSS start");

        if (!$value$plusargs("BSS_END=%h", bss_end))
            $fatal(1, "Missing BSS end");

        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles))
            max_cycles = 50000000;

        if (image_words <= 0 ||
            image_words * 4 > bss_start ||
            bss_start >= bss_end ||
            bss_end > 32'h00020000 ||
            bss_start[1:0] != 0 ||
            bss_end[1:0] != 0)
            $fatal(1, "Invalid memory layout");

        console_fd = $fopen(console_file, "w");

        if (!console_fd)
            $fatal(1, "Cannot open console file");

        for (i = 0; i < 65536; i = i + 1)
            u_memory.mem[i] = 32'ha5a5a5a5;

        $readmemh(hex_file, u_memory.mem,
                  0, image_words - 1);

        if (u_memory.mem[0] !== 32'h00040117)
            $fatal(1, "Invalid startup instruction");

        if (u_memory.mem[GUARD_1 >> 2] !== 32'h00002023 ||
            u_memory.mem[GUARD_2 >> 2] !== 32'h00002783 ||
            u_memory.mem[TRAP_1 >> 2]  !== 32'h00100073 ||
            u_memory.mem[TRAP_2 >> 2]  !== 32'h00100073)
            $fatal(1, "Compiler trap image mismatch");

        bss_next = bss_start;

        $display("========================================");
        $display("COREMARK PERFORMANCE MODE");
        $display("Iterations = 80");
        $display("Clock      = 50 MHz");
        $display("========================================");

        repeat (5) @(negedge clk);

        if (imem_addr !== 32'h00000000)
            $fatal(1, "Reset PC mismatch");

        rst = 0;

    end

    // ====================================================
    // RUNTIME MONITOR
    // ====================================================

    always @(posedge clk) begin

        if (!rst) begin

            cycle = cycle + 1;

            if (cycle > max_cycles)
                $fatal(1,
                    "TIMEOUT cycle=%0d last_PC=%h last_INST=%h MW=%0d list_calls=%0d",
                    cycle,
                    last_mw_pc,
                    last_mw_inst,
                    mw_count,
                    list_call_count
                );

            if (cycle % 1000000 == 0) begin

                $display(
                    "[PROGRESS] cycle=%0d MW=%0d delta_MW=%0d list_calls=%0d delta_calls=%0d last_PC=%h last_INST=%h started=%0d stopped=%0d",
                    cycle,
                    mw_count,
                    mw_count - previous_mw_count,
                    list_call_count,
                    list_call_count - previous_list_calls,
                    last_mw_pc,
                    last_mw_inst,
                    started,
                    stopped
                );

                previous_mw_count = mw_count;

                previous_list_calls = list_call_count;

            end

            // Detect valid instructions in the forbidden
            // compiler-generated error paths.

            if (dut.valid_MW &&
                forbidden_pc(dut.pc_out_MW))
                $fatal(1,
                    "Forbidden compiler error path PC=%h",
                    dut.pc_out_MW);

            // Do not mistake speculative instruction
            // fetches for executed instructions.

            if (trap_taken || illegal_inst_dbg)
                $fatal(1, "Unexpected processor exception");

            if (dmem_req && dmem_addr == 32'h00000000)
                $fatal(1, "Invalid data access at address zero");

            if (imem_ready && imem_error)
                $fatal(1, "Instruction memory error");

            if (dmem_ready && dmem_error)
                $fatal(1, "Data memory error");

            if (dut.valid_MW && !dut.data_wait) begin

                mw_count = mw_count + 1;

                last_mw_pc = dut.pc_out_MW;

                last_mw_inst = dut.inst_MW;

                if (started && !stopped &&
                    dut.pc_out_MW == 32'h00000da8) begin

                    list_call_count =
                        list_call_count + 1;

                    $display(
                        "[LIST_ENTRY] count=%0d cycle=%0d",
                        list_call_count, cycle
                    );

                end

            end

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

            // AXI write channels

            if (awvalid && awready) begin

                if (aw_seen)
                    $fatal(1, "Overlapping AW");

                saved_addr = awaddr;

                if (saved_addr < TEXT_END)
                    $fatal(1,
                        "Attempt to overwrite machine code");

                if (saved_addr >= 32'h00040000)
                    $fatal(1, "Out-of-range write");

                if (saved_addr == TICKS_ADDR)
                    $fatal(1, "CPU wrote read-only timer result");

                aw_seen = 1;

                aw_count = aw_count + 1;

            end

            if (wvalid && wready) begin

                if (w_seen)
                    $fatal(1, "Overlapping W");

                saved_data = wdata;
                saved_strb = wstrb;

                w_seen = 1;

                w_count = w_count + 1;

            end

            if (bvalid && bready) begin

                b_count = b_count + 1;

                if (!aw_seen || !w_seen)
                    $fatal(1, "B without AW/W");

                if (bresp !== 2'b00)
                    $fatal(1, "AXI write error");

                // Verify startup BSS initialization.

                if (bss_next < bss_end) begin

                    if (saved_addr !== bss_next ||
                        saved_data !== 0 ||
                        saved_strb !== 4'hf)
                        $fatal(1,
                            "Incorrect BSS initialization");

                    if (u_memory.mem[bss_next >> 2] !== 0)
                        $fatal(1, "BSS write not committed");

                    bss_next = bss_next + 4;

                    bss_count = bss_count + 1;

                    if (bss_next == bss_end)
                        $display(
                            "[PASS] BSS words cleared=%0d",
                            bss_count);

                end

                // Start benchmark timer.

                if (saved_addr == START_ADDR) begin

                    if (started || stopped ||
                        bss_next != bss_end ||
                        saved_data !== START_MAGIC ||
                        saved_strb !== 4'hf)
                        $fatal(1, "Invalid START marker");

                    started = 1;

                    start_cycle = cycle;

                    mw_start = mw_count;

                    $display(
                        "[BENCH_START] cycle=%0d",
                        start_cycle);

                end

                // Stop benchmark timer.

                if (saved_addr == STOP_ADDR) begin

                    if (!started || stopped ||
                        saved_data !== STOP_MAGIC ||
                        saved_strb !== 4'hf)
                        $fatal(1, "Invalid STOP marker");

                    stopped = 1;

                    stop_cycle = cycle;
                    mw_stop = mw_count;

                    elapsed = stop_cycle - start_cycle;

                    if (elapsed == 0 ||
                        elapsed > 64'h00000000ffffffff)
                        $fatal(1, "Timer result overflow");

                    // Supply the measured cycle count to
                    // CoreMark's get_time() implementation.

                    u_memory.mem[TICKS_ADDR >> 2] =
                        elapsed[31:0];

                    $display(
                        "[BENCH_STOP] cycle=%0d",
                        stop_cycle);

                    $display(
                        "[TIMER] Measured ticks=%0d",
                        elapsed);

                end

                // Capture actual benchmark console output.

                if (saved_addr == CONSOLE_ADDR) begin

                    if (saved_strb !== 4'hf ||
                        saved_data[31:8] !== 0)
                        $fatal(1, "Invalid console character");

                    $fwrite(console_fd, "%c",
                            saved_data[7:0]);

                    console_count = console_count + 1;

                end

                // Completion marker from startup assembly.

                if (saved_addr == DONE_ADDR) begin

                    if (saved_data !== DONE_MAGIC)
                        $fatal(1,
                            "Platform error code=%h",
                            saved_data);

                    if (saved_strb !== 4'hf ||
                        !started || !stopped ||
                        console_count == 0)
                        $fatal(1, "Invalid completion marker");

                    done_response = 1;

                end

                aw_seen = 0;
                w_seen = 0;

            end

            // Wait for processor-side completion.

            if (done_response &&
                dut.valid_MW &&
                !dut.data_wait &&
                dmem_req &&
                dmem_wr &&
                dmem_ready &&
                dmem_addr == DONE_ADDR) begin

                if (ar_count != r_count ||
                    aw_count != w_count ||
                    aw_count != b_count ||
                    aw_seen || w_seen)
                    $fatal(1, "Unmatched AXI transactions");

                if (bss_next != bss_end)
                    $fatal(1, "Incomplete BSS initialization");

                @(negedge clk);

                $fclose(console_fd);

                $display("");
                $display("========================================");
                $display("COREMARK RTL EXECUTION RESULTS");
                $display("========================================");

                $display("Start cycle = %0d", start_cycle);
                $display("Stop cycle = %0d", stop_cycle);
                $display("Benchmark cycles = %0d", elapsed);
                $display("Total cycles = %0d", cycle);

                $display("Benchmark MW count = %0d",
                         mw_stop - mw_start);

                $display("BSS words cleared = %0d",
                         bss_count);

                $display("AXI AR = %0d", ar_count);
                $display("AXI R  = %0d", r_count);
                $display("AXI AW = %0d", aw_count);
                $display("AXI W  = %0d", w_count);
                $display("AXI B  = %0d", b_count);

                $display("Console characters = %0d",
                         console_count);

                $display(
                    "Linked-list function entries = %0d",
                    list_call_count
                );

                $display("Forbidden paths executed = 0");
                $display("Runtime trap monitor = PASS");

                $display("RTL EXECUTION PASSED");

                $finish;

            end

        end

    end

endmodule

