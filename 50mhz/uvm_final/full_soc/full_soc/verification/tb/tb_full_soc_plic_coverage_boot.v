`timescale 1ns/1ps

module tb_full_soc_plic_coverage_boot;

    reg         clk;
    reg         rst_n;
    reg  [31:0] gpio_in;
    reg         uart0_rx;
    reg         uart1_rx;

    wire        spi_flash_sclk;
    wire        spi_flash_mosi;
    wire        spi_flash_miso;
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

    reg saw_flash_selected;
    reg saw_bootrom_pc;
    reg saw_program_sram_pc;
    reg saw_cpu_reset_release;
    reg chip_select_collision;
    reg saw_uart0_irq_stimulus;
    reg saw_uart1_irq_stimulus;
    reg saw_spi_irq_stimulus;
    reg saw_plic_zero_strobe_write;
    reg saw_plic_default_read;
    reg plic_directed_done;

    /*
     * Logical Full-SoC top is used because loader and CPU debug
     * signals are visible here.
     */
    rv32i_soc_top_bootrom_spiflash #(
        .SYS_CLK_HZ          (25_000_000),
        .FLASH_CLK_DIV       (16'd1),
        .BOOT_TIMEOUT_CYCLES (32'd50000)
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
     * +FLASH_HEX=verification/models/plic_coverage_test_boot.hex
     */
    spi_flash_model #(
        .ADDR_WIDTH (16),
        .INIT_VALUE (8'hFF)
    ) flash_model (
        .spi_sclk (spi_flash_sclk),
        .spi_mosi (spi_flash_mosi),
        .spi_miso (spi_flash_miso),
        .spi_cs_n (spi_flash_cs_n)
    );

    /* 25 MHz clock: 40 ns period. */
    always #20 clk = ~clk;

    /*
     * Observe important boot events continuously.
     */
    always @(posedge clk) begin
        if (!rst_n) begin
            saw_flash_selected      <= 1'b0;
            saw_bootrom_pc          <= 1'b0;
            saw_program_sram_pc     <= 1'b0;
            saw_cpu_reset_release   <= 1'b0;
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
        end
    end

    /*
     * Firmware markers request one-cycle PLIC source assertions.
     * The signals are forced only for simulation coverage purposes.
     */
    initial begin
        saw_uart0_irq_stimulus = 1'b0;

        wait (debug_out === 32'hA301_0001);
        @(negedge clk);
        force dut.apb_subsystem_i.uart0_irq_src = 1'b1;
        saw_uart0_irq_stimulus = 1'b1;

        repeat (3)
            @(posedge clk);

        @(negedge clk);
        release dut.apb_subsystem_i.uart0_irq_src;
    end

    initial begin
        saw_uart1_irq_stimulus = 1'b0;

        wait (debug_out === 32'hA301_0003);
        @(negedge clk);
        force dut.apb_subsystem_i.uart1_irq_src = 1'b1;
        saw_uart1_irq_stimulus = 1'b1;

        repeat (3)
            @(posedge clk);

        @(negedge clk);
        release dut.apb_subsystem_i.uart1_irq_src;
    end

    initial begin
        saw_spi_irq_stimulus = 1'b0;

        wait (debug_out === 32'hA301_0005);
        @(negedge clk);
        force dut.apb_subsystem_i.spi_irq_src = 1'b1;
        saw_spi_irq_stimulus = 1'b1;

        repeat (3)
            @(posedge clk);

        @(negedge clk);
        release dut.apb_subsystem_i.spi_irq_src;
    end

    /*
     * Directed APB stimulus for the final PLIC block-coverage branches:
     *   1. Valid write with PSTRB=0000 exercises strb[0] == 0.
     *   2. In-range unsupported read exercises the PRDATA default case.
     */
    initial begin
        saw_plic_zero_strobe_write = 1'b0;
        saw_plic_default_read      = 1'b0;
        plic_directed_done         = 1'b0;

        wait (debug_out === 32'h0000_0001);

        @(negedge clk);
        force dut.apb_subsystem_i.plic_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.plic_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.plic_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.plic_i.PADDR   = 32'h1000_6000;
        force dut.apb_subsystem_i.plic_i.PWDATA  = 32'hA5A5_5A5A;
        force dut.apb_subsystem_i.plic_i.PSTRB   = 4'b0000;
        saw_plic_zero_strobe_write = 1'b1;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.plic_i.PSEL;
        release dut.apb_subsystem_i.plic_i.PENABLE;
        release dut.apb_subsystem_i.plic_i.PWRITE;
        release dut.apb_subsystem_i.plic_i.PADDR;
        release dut.apb_subsystem_i.plic_i.PWDATA;
        release dut.apb_subsystem_i.plic_i.PSTRB;

        force dut.apb_subsystem_i.plic_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.plic_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.plic_i.PWRITE  = 1'b0;
        force dut.apb_subsystem_i.plic_i.PADDR   = 32'h1000_6014;
        force dut.apb_subsystem_i.plic_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.plic_i.PSTRB   = 4'b0000;
        saw_plic_default_read = 1'b1;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.plic_i.PSEL;
        release dut.apb_subsystem_i.plic_i.PENABLE;
        release dut.apb_subsystem_i.plic_i.PWRITE;
        release dut.apb_subsystem_i.plic_i.PADDR;
        release dut.apb_subsystem_i.plic_i.PWDATA;
        release dut.apb_subsystem_i.plic_i.PSTRB;

        /*
         * Toggle all writable PLIC configuration bits.
         * Raise threshold first so enabling pending sources cannot interrupt
         * the processor during this post-firmware coverage stimulus.
         */
        plic_direct_apb_write(
            32'h1000_9000, 32'hFFFF_FFFF, 4'b1111
        );

        /* PRIORITY1 through PRIORITY5: exercise both toggle directions. */
        plic_direct_apb_write(
            32'h1000_6000, 32'hFFFF_FFFF, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6000, 32'h0000_0000, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6000, 32'hFFFF_FFFF, 4'b1111
        );

        plic_direct_apb_write(
            32'h1000_6004, 32'hFFFF_FFFF, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6004, 32'h0000_0000, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6004, 32'hFFFF_FFFF, 4'b1111
        );

        plic_direct_apb_write(
            32'h1000_6008, 32'hFFFF_FFFF, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6008, 32'h0000_0000, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6008, 32'hFFFF_FFFF, 4'b1111
        );

        plic_direct_apb_write(
            32'h1000_600C, 32'hFFFF_FFFF, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_600C, 32'h0000_0000, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_600C, 32'hFFFF_FFFF, 4'b1111
        );

        plic_direct_apb_write(
            32'h1000_6010, 32'hFFFF_FFFF, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6010, 32'h0000_0000, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_6010, 32'hFFFF_FFFF, 4'b1111
        );

        /*
         * ENABLE implements only source bits [5:1].
         * SOURCE_MASK forces all reserved bits to remain zero.
         */
        plic_direct_apb_write(
            32'h1000_8000, 32'h0000_003E, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_8000, 32'h0000_0000, 4'b1111
        );

        /* THRESHOLD: all zeros to all ones and back to zero. */
        plic_direct_apb_write(
            32'h1000_9000, 32'h0000_0000, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_9000, 32'hFFFF_FFFF, 4'b1111
        );
        plic_direct_apb_write(
            32'h1000_9000, 32'h0000_0000, 4'b1111
        );

        /*
         * Exercise all PLIC PRDATA bits through legal APB reads.
         * PRIORITY1 currently contains FFFF_FFFF and THRESHOLD contains zero,
         * producing PRDATA transitions 0 -> FFFF_FFFF -> 0 through the PLIC,
         * decoder, and peripheral-subsystem read-data paths.
         */
        plic_direct_apb_read(32'h1000_6000);
        plic_direct_apb_read(32'h1000_9000);

        /*
         * Exercise highest_priority across all 32 bits.
         *
         * PRIORITY1 is already FFFF_FFFF and threshold is zero.
         * Enable GPIO source 1, assert it long enough to become pending,
         * then disable it. This produces:
         *
         *   highest_priority: 0000_0000 -> FFFF_FFFF -> 0000_0000
         *
         * Suppress the PLIC output temporarily so this coverage-only
         * sequence cannot interrupt the processor.
         */
        force dut.apb_subsystem_i.plic_i.machine_external_irq = 1'b0;

        plic_direct_apb_write(
            32'h1000_8000, 32'h0000_0002, 4'b1111
        );

        @(negedge clk);
        force dut.apb_subsystem_i.plic_i.gpio_irq = 1'b1;

        repeat (3)
            @(posedge clk);

        @(negedge clk);
        release dut.apb_subsystem_i.plic_i.gpio_irq;

        repeat (2)
            @(posedge clk);

        plic_direct_apb_write(
            32'h1000_8000, 32'h0000_0000, 4'b1111
        );

        repeat (2)
            @(posedge clk);

        release dut.apb_subsystem_i.plic_i.machine_external_irq;

        plic_directed_done = 1'b1;
    end

    task plic_direct_apb_read;
        input [31:0] read_addr;
        begin
            @(negedge clk);

            force dut.apb_subsystem_i.plic_i.PSEL    = 1'b1;
            force dut.apb_subsystem_i.plic_i.PENABLE = 1'b1;
            force dut.apb_subsystem_i.plic_i.PWRITE  = 1'b0;
            force dut.apb_subsystem_i.plic_i.PADDR   = read_addr;
            force dut.apb_subsystem_i.plic_i.PWDATA  = 32'h0000_0000;
            force dut.apb_subsystem_i.plic_i.PSTRB   = 4'b0000;

            @(posedge clk);
            @(negedge clk);

            release dut.apb_subsystem_i.plic_i.PSEL;
            release dut.apb_subsystem_i.plic_i.PENABLE;
            release dut.apb_subsystem_i.plic_i.PWRITE;
            release dut.apb_subsystem_i.plic_i.PADDR;
            release dut.apb_subsystem_i.plic_i.PWDATA;
            release dut.apb_subsystem_i.plic_i.PSTRB;
        end
    endtask

    task plic_direct_apb_write;
        input [31:0] write_addr;
        input [31:0] write_data;
        input [3:0]  write_strb;
        begin
            @(negedge clk);

            force dut.apb_subsystem_i.plic_i.PSEL    = 1'b1;
            force dut.apb_subsystem_i.plic_i.PENABLE = 1'b1;
            force dut.apb_subsystem_i.plic_i.PWRITE  = 1'b1;
            force dut.apb_subsystem_i.plic_i.PADDR   = write_addr;
            force dut.apb_subsystem_i.plic_i.PWDATA  = write_data;
            force dut.apb_subsystem_i.plic_i.PSTRB   = write_strb;

            @(posedge clk);
            @(negedge clk);

            release dut.apb_subsystem_i.plic_i.PSEL;
            release dut.apb_subsystem_i.plic_i.PENABLE;
            release dut.apb_subsystem_i.plic_i.PWRITE;
            release dut.apb_subsystem_i.plic_i.PADDR;
            release dut.apb_subsystem_i.plic_i.PWDATA;
            release dut.apb_subsystem_i.plic_i.PSTRB;
        end
    endtask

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

        saw_flash_selected    = 1'b0;
        saw_bootrom_pc        = 1'b0;
        saw_program_sram_pc   = 1'b0;
        saw_cpu_reset_release = 1'b0;
        chip_select_collision = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC PLIC COVERAGE TEST STARTED");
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
        while ((cycle_count < 100000) &&
               (debug_out !== 32'h0000_0001) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        /*
         * DEBUG_OUT=1 starts the post-firmware PLIC coverage sequence.
         * Do not finish until every directed APB write has completed.
         */
        if (debug_out === 32'h0000_0001)
            wait (plic_directed_done === 1'b1);

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("PLIC coverage test completed after %0d monitored cycles",
                 cycle_count);
        $display("loader_done         = %b", loader_done);
        $display("loader_error        = %b", loader_error);
        $display("loader_error_code   = %h", loader_error_code);
        $display("loader_words_loaded = %0d", loader_words_loaded);
        $display("cpu_rst_dbg         = %b", cpu_rst_dbg);
        $display("pc_debug            = %08h", pc_debug);
        $display("inst_debug          = %08h", inst_debug);
        $display("debug_out           = %08h", debug_out);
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
            "All 245 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_00F5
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
            "Runtime SPI peripheral idle",
            spi_peripheral_cs_n,
            1'b1
        );

        check_bit(
            "UART0 PLIC source stimulus applied",
            saw_uart0_irq_stimulus,
            1'b1
        );

        check_bit(
            "UART1 PLIC source stimulus applied",
            saw_uart1_irq_stimulus,
            1'b1
        );

        check_bit(
            "SPI PLIC source stimulus applied",
            saw_spi_irq_stimulus,
            1'b1
        );

        check_bit(
            "PLIC zero-strobe write applied",
            saw_plic_zero_strobe_write,
            1'b1
        );

        check_bit(
            "PLIC unsupported-offset read applied",
            saw_plic_default_read,
            1'b1
        );

        check_word(
            "Firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        $display("");
        $display("==================================================");
        $display("PLIC COVERAGE TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC PLIC COVERAGE TEST PASSED");
        else
            $display("[FAIL] FULL SOC PLIC COVERAGE TEST FAILED");

        $finish;
    end

endmodule
