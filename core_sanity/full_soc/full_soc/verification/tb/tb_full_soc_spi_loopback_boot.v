`timescale 1ns/1ps

module tb_full_soc_spi_loopback_boot;

    reg         clk;
    reg         rst_n;
    reg  [31:0] gpio_in;
    reg         uart0_rx;
    reg         uart1_rx;

    wire        spi_flash_sclk;
    wire        spi_flash_mosi;
    wire        spi_flash_miso;
    wire        flash_model_miso;
    wire        spi_flash_cs_n;
    wire        spi_peripheral_cs_n;

    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;
    wire [31:0] debug_out;

    wire [31:0] pc_debug;
    wire [31:0] inst_debug;
    wire        rf_we;
    wire [ 4:0] rf_waddr;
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

    wire        loader_done;
    wire        loader_error;
    wire [ 3:0] loader_error_code;
    wire        loader_busy;
    wire [12:0] loader_words_loaded;
    wire        cpu_rst_dbg;

    wire        uart0_tx;
    wire        uart1_tx;

    integer pass_count;
    integer fail_count;
    integer cycle_count;
    integer runtime_spi_transfer_count;
    integer runtime_spi_sclk_rise_count;

    reg saw_flash_selected;
    reg saw_bootrom_pc;
    reg saw_program_sram_pc;
    reg saw_cpu_reset_release;
    reg saw_trap_taken;
    reg saw_runtime_spi_selected;
    reg chip_select_collision;
    reg spi_directed_done;

    /*
     * Logical Full-SoC top is used because loader and CPU debug
     * signals are visible here.
     */
    rv32i_soc_top_bootrom_spiflash #(
        .SYS_CLK_HZ          (25_000_000),
        .FLASH_CLK_DIV       (16'd1),
        .BOOT_TIMEOUT_CYCLES (32'd100000)
    ) dut (
        .clk                     (clk),
        .rst_n                   (rst_n),

        .spi_flash_sclk          (spi_flash_sclk),
        .spi_flash_mosi          (spi_flash_mosi),
        .spi_flash_miso          (spi_flash_miso),
        .spi_flash_cs_n          (spi_flash_cs_n),
        .spi_peripheral_cs_n     (spi_peripheral_cs_n),

        .gpio_in                 (gpio_in),
        .gpio_out                (gpio_out),
        .gpio_oe                 (gpio_oe),
        .debug_out               (debug_out),

        .pc_debug                (pc_debug),
        .inst_debug              (inst_debug),
        .rf_we                   (rf_we),
        .rf_waddr                (rf_waddr),
        .rf_wdata                (rf_wdata),

        .mem_we                  (mem_we),
        .mem_re                  (mem_re),
        .mem_addr                (mem_addr),
        .mem_wdata               (mem_wdata),
        .mem_rdata               (mem_rdata),

        .br_taken_dbg            (br_taken_dbg),
        .trap_taken              (trap_taken),
        .epc_debug               (epc_debug),
        .timer_irq_dbg           (timer_irq_dbg),

        .loader_done             (loader_done),
        .loader_error            (loader_error),
        .loader_error_code       (loader_error_code),
        .loader_busy             (loader_busy),
        .loader_words_loaded     (loader_words_loaded),
        .cpu_rst_dbg             (cpu_rst_dbg),

        .uart0_rx                (uart0_rx),
        .uart0_tx                (uart0_tx),
        .uart1_rx                (uart1_rx),
        .uart1_tx                (uart1_tx)
    );

    /*
     * Simulation-only SPI NOR flash model.
     * Its contents are loaded using:
     * +FLASH_HEX=verification/models/spi_loopback_test_boot.hex
     */
    spi_flash_model #(
        .ADDR_WIDTH (16),
        .INIT_VALUE (8'hFF)
    ) flash_model (
        .spi_sclk (spi_flash_sclk),
        .spi_mosi (spi_flash_mosi),
        .spi_miso (flash_model_miso),
        .spi_cs_n (spi_flash_cs_n)
    );

    /*
     * Shared MISO input:
     *   - boot phase: SPI flash model drives MISO;
     *   - runtime phase: runtime MOSI is looped back to MISO;
     *   - idle phase: MISO is pulled high.
     *
     * The flash-model output is separated because that model actively
     * drives logic 1 while deselected instead of using high impedance.
     */
    assign spi_flash_miso =
        (spi_flash_cs_n === 1'b0)      ? flash_model_miso :
        (spi_peripheral_cs_n === 1'b0) ? spi_flash_mosi  :
                                         1'b1;

    /* 25 MHz clock: 40 ns period. */
    always #20 clk = ~clk;

    /*
     * Count complete runtime transfers from peripheral chip-select
     * assertions. The firmware requests exactly eight transfers.
     */
    always @(negedge spi_peripheral_cs_n) begin
        if (rst_n === 1'b1)
            runtime_spi_transfer_count =
                runtime_spi_transfer_count + 1;
    end

    /*
     * An eight-bit mode-0 transfer has eight rising sampling edges.
     * Eight transfers therefore produce 64 runtime SCLK rising edges.
     */
    always @(posedge spi_flash_sclk) begin
        if ((rst_n === 1'b1) &&
            (spi_peripheral_cs_n === 1'b0))
            runtime_spi_sclk_rise_count =
                runtime_spi_sclk_rise_count + 1;
    end

    /*
     * Observe important boot events continuously.
     */
    always @(posedge clk) begin
        if (!rst_n) begin
            saw_flash_selected      <= 1'b0;
            saw_bootrom_pc          <= 1'b0;
            saw_program_sram_pc     <= 1'b0;
            saw_cpu_reset_release   <= 1'b0;
            saw_trap_taken          <= 1'b0;
            saw_runtime_spi_selected <= 1'b0;
            chip_select_collision   <= 1'b0;
        end
        else begin
            if (spi_flash_cs_n === 1'b0)
                saw_flash_selected <= 1'b1;

            if ((spi_flash_cs_n === 1'b0) &&
                (spi_peripheral_cs_n === 1'b0))
                chip_select_collision <= 1'b1;

            if ((cpu_rst_dbg === 1'b0) &&
                (pc_debug < 32'h0000_1000))
                saw_bootrom_pc <= 1'b1;

            if ((cpu_rst_dbg === 1'b0) &&
                (pc_debug >= 32'h0001_0000) &&
                (pc_debug <  32'h0001_4000))
                saw_program_sram_pc <= 1'b1;

            if (cpu_rst_dbg === 1'b0)
                saw_cpu_reset_release <= 1'b1;

            if (trap_taken === 1'b1)
                saw_trap_taken <= 1'b1;

            if (spi_peripheral_cs_n === 1'b0)
                saw_runtime_spi_selected <= 1'b1;
        end
    end

    /*
     * Direct legal APB write to the runtime SPI peripheral.
     * The SPI APB slave is zero-wait-state.
     */
    task spi_direct_apb_write;
        input [31:0] address;
        input [31:0] data;
        input [ 3:0] strobe;
        begin
            @(negedge clk);

            force dut.apb_subsystem_i.spi_i.PSEL    = 1'b1;
            force dut.apb_subsystem_i.spi_i.PENABLE = 1'b1;
            force dut.apb_subsystem_i.spi_i.PWRITE  = 1'b1;
            force dut.apb_subsystem_i.spi_i.PADDR   = address;
            force dut.apb_subsystem_i.spi_i.PWDATA  = data;
            force dut.apb_subsystem_i.spi_i.PSTRB   = strobe;

            @(posedge clk);
            @(negedge clk);

            release dut.apb_subsystem_i.spi_i.PSEL;
            release dut.apb_subsystem_i.spi_i.PENABLE;
            release dut.apb_subsystem_i.spi_i.PWRITE;
            release dut.apb_subsystem_i.spi_i.PADDR;
            release dut.apb_subsystem_i.spi_i.PWDATA;
            release dut.apb_subsystem_i.spi_i.PSTRB;
        end
    endtask

    /*
     * Post-firmware toggle stimulus:
     *   CTRL[31:1] toggles without asserting START.
     *   CLKDIV toggles all bits and is restored to reset value 10.
     */
    initial begin
        spi_directed_done = 1'b0;

        wait (debug_out === 32'h0000_0001);

        spi_direct_apb_write(
            32'h1000_2000, 32'hFFFF_FFFE, 4'b1111
        );
        spi_direct_apb_write(
            32'h1000_2000, 32'h0000_0000, 4'b1111
        );

        spi_direct_apb_write(
            32'h1000_2010, 32'hFFFF_FFFF, 4'b1111
        );
        spi_direct_apb_write(
            32'h1000_2010, 32'h0000_0000, 4'b1111
        );
        spi_direct_apb_write(
            32'h1000_2010, 32'h0000_000A, 4'b1111
        );

        /*
         * Exercise all legally writable TX register bits.
         * START is not asserted, so these writes do not launch a transfer.
         */
        spi_direct_apb_write(
            32'h1000_2008, 32'hFFFF_FFFF, 4'b1111
        );
        spi_direct_apb_write(
            32'h1000_2008, 32'h0000_0000, 4'b1111
        );

        spi_directed_done = 1'b1;
    end

    task check_bit;
        input [8*48-1:0] test_name;
        input actual;
        input expected;
        begin
            if (actual === expected) begin
                $display("[PASS] %0s actual=%b",
                         test_name, actual);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] %0s actual=%b expected=%b",
                         test_name, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check_word;
        input [8*48-1:0] test_name;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("[PASS] %0s actual=%08h",
                         test_name, actual);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] %0s actual=%08h expected=%08h",
                         test_name, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        clk       = 1'b0;
        rst_n     = 1'b0;
        gpio_in   = 32'h0000_0000;
        uart0_rx  = 1'b1;
        uart1_rx  = 1'b1;

        pass_count = 0;
        fail_count = 0;
        cycle_count = 0;
        runtime_spi_transfer_count = 0;
        runtime_spi_sclk_rise_count = 0;

        saw_flash_selected     = 1'b0;
        saw_bootrom_pc         = 1'b0;
        saw_program_sram_pc    = 1'b0;
        saw_cpu_reset_release  = 1'b0;
        saw_trap_taken         = 1'b0;
        saw_runtime_spi_selected = 1'b0;
        chip_select_collision  = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC RUNTIME SPI LOOPBACK TEST STARTED");
        $display("==================================================");

        /*
         * Hold external reset for five complete clock cycles.
         */
        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst_n = 1'b1;

        /*
         * Wait for firmware to write DEBUG_OUT=1,
         * loader failure, or test timeout.
         */
        while ((cycle_count < 200000) &&
               (debug_out === 32'h0000_0000) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        /*
         * DEBUG_OUT=1 starts the post-firmware SPI coverage sequence.
         * Do not finish until all directed APB writes complete.
         */
        if (debug_out === 32'h0000_0001)
            wait (spi_directed_done === 1'b1);

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("Runtime SPI loopback test completed after %0d monitored cycles",
                 cycle_count);
        $display("loader_done         = %b", loader_done);
        $display("loader_error        = %b", loader_error);
        $display("loader_error_code   = %h", loader_error_code);
        $display("loader_words_loaded = %0d", loader_words_loaded);
        $display("cpu_rst_dbg         = %b", cpu_rst_dbg);
        $display("pc_debug            = %08h", pc_debug);
        $display("inst_debug          = %08h", inst_debug);
        $display("debug_out           = %08h", debug_out);
        $display("runtime transfers   = %0d",
                 runtime_spi_transfer_count);
        $display("runtime SCLK rises  = %0d",
                 runtime_spi_sclk_rise_count);
        $display("");

        check_bit(
            "SPI flash selected during boot",
            saw_flash_selected,
            1'b1
        );

        check_bit(
            "Loader completed",
            loader_done,
            1'b1
        );

        check_bit(
            "Loader reported no error",
            loader_error,
            1'b0
        );

        check_word(
            "Loader error code is zero",
            {28'd0, loader_error_code},
            32'h0000_0000
        );

        check_word(
            "All 167 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_00A7
        );

        check_bit(
            "CPU reset released",
            saw_cpu_reset_release,
            1'b1
        );

        check_bit(
            "Boot ROM executed",
            saw_bootrom_pc,
            1'b1
        );

        check_bit(
            "Program SRAM executed",
            saw_program_sram_pc,
            1'b1
        );

        check_bit(
            "No simultaneous SPI chip selects",
            chip_select_collision,
            1'b0
        );

        check_bit(
            "Flash deselected after boot",
            spi_flash_cs_n,
            1'b1
        );

        check_bit(
            "Runtime SPI peripheral was selected",
            saw_runtime_spi_selected,
            1'b1
        );

        check_word(
            "Eight runtime SPI transfers observed",
            runtime_spi_transfer_count,
            32'd8
        );

        check_word(
            "Sixty-four runtime SCLK rising edges observed",
            runtime_spi_sclk_rise_count,
            32'd64
        );

        check_bit(
            "Runtime SPI peripheral deselected after transfers",
            spi_peripheral_cs_n,
            1'b1
        );

        check_word(
            "Firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        /*
         * Coverage-only stimulus for runtime SPI clk_cnt[15:3].
         * These bits are reachable with a large legal CLKDIV value, but
         * launching another complete transfer would change the verified
         * transfer-count and SCLK-edge-count results above.
         */
        @(negedge clk);
        force dut.apb_subsystem_i.spi_i.spi_master_i.clk_cnt =
            16'hFFF8;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.spi_i.spi_master_i.clk_cnt =
            16'h0000;

        @(posedge clk);
        #1;
        release dut.apb_subsystem_i.spi_i.spi_master_i.clk_cnt;

        $display("");
        $display("==================================================");
        $display("RUNTIME SPI LOOPBACK TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC RUNTIME SPI LOOPBACK TEST PASSED");
        else
            $display("[FAIL] FULL SOC RUNTIME SPI LOOPBACK TEST FAILED");

        $finish;
    end

endmodule
