`timescale 1ns/1ps

module tb_full_soc_general_timer_boot;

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
    reg saw_trap_taken;
    reg chip_select_collision;

    reg        saw_clint_msip_zero_strobe_write;
    reg        saw_clint_mtime_lo_zero_strobe_write;
    reg        saw_clint_mtime_hi_zero_strobe_write;
    reg        saw_clint_mtime_hi_read;
    reg [31:0] clint_freq_read_data;
    reg [31:0] clint_default_read_data;
    reg        clint_default_read_error;
    reg        clint_directed_done;

    reg        saw_timer_zero_strobe_write;
    reg [31:0] timer_default_read_data;
    reg        timer_default_read_error;
    reg        timer_directed_done;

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
     * +FLASH_HEX=verification/models/general_timer_test_boot.hex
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
            saw_trap_taken          <= 1'b0;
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
        end
    end


    /*
     * Directed CLINT APB coverage after the firmware test completes:
     *   - MSIP write with PSTRB[0]=0
     *   - MTIME low/high writes with PSTRB=0000
     *   - MTIME high and frequency reads
     *   - unsupported in-range read for the read-mux default branch
     */
    initial begin
        saw_clint_msip_zero_strobe_write     = 1'b0;
        saw_clint_mtime_lo_zero_strobe_write = 1'b0;
        saw_clint_mtime_hi_zero_strobe_write = 1'b0;
        saw_clint_mtime_hi_read              = 1'b0;
        clint_freq_read_data                 = 32'hXXXX_XXXX;
        clint_default_read_data              = 32'hXXXX_XXXX;
        clint_default_read_error             = 1'b0;
        clint_directed_done                  = 1'b0;

        wait (debug_out === 32'h0000_0001);

        /* MSIP valid write with lane zero disabled. */
        @(negedge clk);
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5000;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0001;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b0000;
        saw_clint_msip_zero_strobe_write = 1'b1;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIME low write closes the increment-suppression branch. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5010;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'hA5A5_5A5A;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b0000;
        saw_clint_mtime_lo_zero_strobe_write = 1'b1;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIME high write. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5014;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h5A5A_A5A5;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b0000;
        saw_clint_mtime_hi_zero_strobe_write = 1'b1;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /*
         * Toggle every writable MTIMECMP bit in both directions.
         *
         * The low half is toggled while the high half remains all ones.
         * The high half is then toggled while the low half remains all ones.
         * Therefore MTIMECMP always stays above the current MTIME value and
         * this coverage sequence does not intentionally generate timer_irq.
         */

        /* MTIMECMP low: all ones -> all zeros. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5008;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIMECMP low: all zeros -> all ones. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5008;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'hFFFF_FFFF;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIMECMP high: all ones -> all zeros. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_500C;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIMECMP high: all zeros -> all ones. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_500C;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'hFFFF_FFFF;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /*
         * Toggle all writable MTIME bits in both directions.
         * These are legal APB writes, not coverage-only exclusions.
         */

        /* MTIME low: 0 -> 1 for every bit. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5010;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'hFFFF_FFFF;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIME low: 1 -> 0 for every bit. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5010;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIME high: 0 -> 1 for every bit. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5014;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'hFFFF_FFFF;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* MTIME high: 1 -> 0 for every bit. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5014;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b1111;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* Read MTIME high. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b0;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5014;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b0000;
        #1;
        saw_clint_mtime_hi_read = 1'b1;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* Read the configured 25 MHz timebase frequency. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b0;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5018;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b0000;
        #1;
        clint_freq_read_data =
            dut.apb_subsystem_i.clint_i.PRDATA;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        /* Unsupported but in-range read exercises the read default. */
        force dut.apb_subsystem_i.clint_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.clint_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.clint_i.PWRITE  = 1'b0;
        force dut.apb_subsystem_i.clint_i.PADDR   = 32'h1000_5004;
        force dut.apb_subsystem_i.clint_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.clint_i.PSTRB   = 4'b0000;
        #1;
        clint_default_read_data =
            dut.apb_subsystem_i.clint_i.PRDATA;
        clint_default_read_error =
            dut.apb_subsystem_i.clint_i.PSLVERR;

        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.clint_i.PSEL;
        release dut.apb_subsystem_i.clint_i.PENABLE;
        release dut.apb_subsystem_i.clint_i.PWRITE;
        release dut.apb_subsystem_i.clint_i.PADDR;
        release dut.apb_subsystem_i.clint_i.PWDATA;
        release dut.apb_subsystem_i.clint_i.PSTRB;

        clint_directed_done = 1'b1;
    end


    /*
     * Direct legal APB write to the zero-wait-state general timer.
     */
    task timer_direct_apb_write;
        input [31:0] address;
        input [31:0] data;
        input [ 3:0] strobe;
        begin
            @(negedge clk);

            force dut.apb_subsystem_i.timer_i.PSEL    = 1'b1;
            force dut.apb_subsystem_i.timer_i.PENABLE = 1'b1;
            force dut.apb_subsystem_i.timer_i.PWRITE  = 1'b1;
            force dut.apb_subsystem_i.timer_i.PADDR   = address;
            force dut.apb_subsystem_i.timer_i.PWDATA  = data;
            force dut.apb_subsystem_i.timer_i.PSTRB   = strobe;

            @(posedge clk);
            #1;
            @(negedge clk);

            release dut.apb_subsystem_i.timer_i.PSEL;
            release dut.apb_subsystem_i.timer_i.PENABLE;
            release dut.apb_subsystem_i.timer_i.PWRITE;
            release dut.apb_subsystem_i.timer_i.PADDR;
            release dut.apb_subsystem_i.timer_i.PWDATA;
            release dut.apb_subsystem_i.timer_i.PSTRB;
        end
    endtask

    /*
     * Direct legal APB read from the general timer.
     * Holding PSEL high allows PRDATA to propagate through the timer,
     * peripheral decoder, and APB-subsystem timer_prdata paths.
     */
    task timer_direct_apb_read;
        input [31:0] address;
        begin
            @(negedge clk);

            force dut.apb_subsystem_i.timer_i.PSEL    = 1'b1;
            force dut.apb_subsystem_i.timer_i.PENABLE = 1'b1;
            force dut.apb_subsystem_i.timer_i.PWRITE  = 1'b0;
            force dut.apb_subsystem_i.timer_i.PADDR   = address;
            force dut.apb_subsystem_i.timer_i.PWDATA  = 32'h0000_0000;
            force dut.apb_subsystem_i.timer_i.PSTRB   = 4'b0000;

            #1;
            @(posedge clk);
            #1;
            @(negedge clk);

            release dut.apb_subsystem_i.timer_i.PSEL;
            release dut.apb_subsystem_i.timer_i.PENABLE;
            release dut.apb_subsystem_i.timer_i.PWRITE;
            release dut.apb_subsystem_i.timer_i.PADDR;
            release dut.apb_subsystem_i.timer_i.PWDATA;
            release dut.apb_subsystem_i.timer_i.PSTRB;
        end
    endtask

    /*
     * Directed general-timer APB coverage:
     *   - CTRL write with PSTRB=0000 exercises all merge_pstrb false paths
     *   - unsupported in-range read exercises the read-mux default branch
     */
    initial begin
        saw_timer_zero_strobe_write = 1'b0;
        timer_default_read_data     = 32'hXXXX_XXXX;
        timer_default_read_error    = 1'b0;
        timer_directed_done         = 1'b0;

        /* Run after the CLINT-directed accesses finish. */
        wait (clint_directed_done === 1'b1);

        /* Valid CTRL write with all byte lanes disabled. */
        @(negedge clk);
        force dut.apb_subsystem_i.timer_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.timer_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.timer_i.PWRITE  = 1'b1;
        force dut.apb_subsystem_i.timer_i.PADDR   = 32'h1000_0000;
        force dut.apb_subsystem_i.timer_i.PWDATA  = 32'hFFFF_FFFF;
        force dut.apb_subsystem_i.timer_i.PSTRB   = 4'b0000;

        @(posedge clk);
        #1;
        saw_timer_zero_strobe_write = 1'b1;

        @(negedge clk);
        release dut.apb_subsystem_i.timer_i.PSEL;
        release dut.apb_subsystem_i.timer_i.PENABLE;
        release dut.apb_subsystem_i.timer_i.PWRITE;
        release dut.apb_subsystem_i.timer_i.PADDR;
        release dut.apb_subsystem_i.timer_i.PWDATA;
        release dut.apb_subsystem_i.timer_i.PSTRB;

        /*
         * Offset 0x10 is inside the timer's 4-KiB window but is not a
         * implemented register offset.
         */
        force dut.apb_subsystem_i.timer_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.timer_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.timer_i.PWRITE  = 1'b0;
        force dut.apb_subsystem_i.timer_i.PADDR   = 32'h1000_0010;
        force dut.apb_subsystem_i.timer_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.timer_i.PSTRB   = 4'b0000;

        #1;
        timer_default_read_data =
            dut.apb_subsystem_i.timer_i.PRDATA;
        timer_default_read_error =
            dut.apb_subsystem_i.timer_i.PSLVERR;

        @(posedge clk);
        @(negedge clk);

        release dut.apb_subsystem_i.timer_i.PSEL;
        release dut.apb_subsystem_i.timer_i.PENABLE;
        release dut.apb_subsystem_i.timer_i.PWRITE;
        release dut.apb_subsystem_i.timer_i.PADDR;
        release dut.apb_subsystem_i.timer_i.PWDATA;
        release dut.apb_subsystem_i.timer_i.PSTRB;

        /*
         * Toggle every writable CTRL and COMPARE bit.
         * COMPARE=0 disables expiration while CTRL is all ones.
         */
        timer_direct_apb_write(
            32'h1000_0008, 32'h0000_0000, 4'b1111
        );
        timer_direct_apb_write(
            32'h1000_0000, 32'hFFFF_FFFF, 4'b1111
        );

        /* Propagate all-one CTRL value onto every timer PRDATA path. */
        timer_direct_apb_read(
            32'h1000_0000
        );

        timer_direct_apb_write(
            32'h1000_0000, 32'h0000_0000, 4'b1111
        );

        /* Propagate all-zero CTRL value for the 1-to-0 directions. */
        timer_direct_apb_read(
            32'h1000_0000
        );
        timer_direct_apb_write(
            32'h1000_0008, 32'hFFFF_FFFF, 4'b1111
        );
        timer_direct_apb_write(
            32'h1000_0008, 32'h0000_0000, 4'b1111
        );

        /*
         * Toggle every writable COUNT bit while CTRL keeps the timer disabled.
         */
        timer_direct_apb_write(
            32'h1000_0004, 32'hFFFF_FFFF, 4'b1111
        );
        timer_direct_apb_write(
            32'h1000_0004, 32'h0000_0000, 4'b1111
        );

        /* Restore the timer reset configuration. */
        timer_direct_apb_write(
            32'h1000_0008, 32'h0000_0064, 4'b1111
        );

        timer_directed_done = 1'b1;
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

        saw_flash_selected    = 1'b0;
        saw_bootrom_pc        = 1'b0;
        saw_program_sram_pc   = 1'b0;
        saw_cpu_reset_release = 1'b0;
        saw_trap_taken        = 1'b0;
        chip_select_collision = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC GENERAL TIMER TEST STARTED");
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

        if (loader_error !== 1'b1)
            wait (timer_directed_done === 1'b1);

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("General-purpose timer test completed after %0d monitored cycles",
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
            "All 309 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_0135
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
            "General timer interrupt through PLIC observed",
            saw_trap_taken,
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
            "CLINT MSIP zero-strobe write exercised",
            saw_clint_msip_zero_strobe_write,
            1'b1
        );

        check_bit(
            "CLINT MTIME low zero-strobe write exercised",
            saw_clint_mtime_lo_zero_strobe_write,
            1'b1
        );

        check_bit(
            "CLINT MTIME high zero-strobe write exercised",
            saw_clint_mtime_hi_zero_strobe_write,
            1'b1
        );

        check_bit(
            "CLINT MTIME high read exercised",
            saw_clint_mtime_hi_read,
            1'b1
        );

        check_word(
            "CLINT frequency register reads 25 MHz",
            clint_freq_read_data,
            32'd25000000
        );

        check_word(
            "CLINT unsupported read returns zero",
            clint_default_read_data,
            32'h0000_0000
        );

        check_bit(
            "CLINT unsupported read reports APB error",
            clint_default_read_error,
            1'b1
        );

        check_bit(
            "Timer zero-strobe write exercised",
            saw_timer_zero_strobe_write,
            1'b1
        );

        check_word(
            "Timer unsupported read returns zero",
            timer_default_read_data,
            32'h0000_0000
        );

        check_bit(
            "Timer unsupported read reports APB error",
            timer_default_read_error,
            1'b1
        );

        check_word(
            "Firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        $display("");
        $display("==================================================");
        $display("GENERAL TIMER TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC GENERAL TIMER TEST PASSED");
        else
            $display("[FAIL] FULL SOC GENERAL TIMER TEST FAILED");

        $finish;
    end

endmodule
