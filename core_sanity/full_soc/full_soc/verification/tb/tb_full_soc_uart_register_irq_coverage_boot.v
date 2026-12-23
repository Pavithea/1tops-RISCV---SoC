`timescale 1ns/1ps

module tb_full_soc_uart_register_irq_coverage_boot;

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
     * +FLASH_HEX=verification/models/uart_mode_coverage_test_boot.hex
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


    /*
     * Exercise the UART wrapper error-response expression:
     *
     *   PSEL && PENABLE && wrapper_access_error
     *
     * Offset 0x20 is inside each UART address region but is not an
     * implemented UART register offset.
     */
    task exercise_uart_wrapper_error_access;
        input integer uart_number;
        begin
            @(negedge clk);

            if (uart_number == 0) begin
                /*
                 * APB setup phase.
                 */
                force dut.apb_subsystem_i.uart_i0.PSEL =
                    1'b1;
                force dut.apb_subsystem_i.uart_i0.PENABLE =
                    1'b0;
                force dut.apb_subsystem_i.uart_i0.PWRITE =
                    1'b0;
                force dut.apb_subsystem_i.uart_i0.PADDR =
                    32'h1000_3020;
                force dut.apb_subsystem_i.uart_i0.PSTRB =
                    4'b1111;

                @(posedge clk);
                #1;

                /*
                 * APB access phase.
                 */
                @(negedge clk);
                force dut.apb_subsystem_i.uart_i0.PENABLE =
                    1'b1;

                @(posedge clk);
                #1;

                check_bit(
                    "UART0 invalid-offset access PREADY",
                    dut.apb_subsystem_i.uart_i0.PREADY,
                    1'b1
                );

                check_bit(
                    "UART0 invalid-offset access PSLVERR",
                    dut.apb_subsystem_i.uart_i0.PSLVERR,
                    1'b1
                );

                @(negedge clk);
                release dut.apb_subsystem_i.uart_i0.PSEL;
                release dut.apb_subsystem_i.uart_i0.PENABLE;
                release dut.apb_subsystem_i.uart_i0.PWRITE;
                release dut.apb_subsystem_i.uart_i0.PADDR;
                release dut.apb_subsystem_i.uart_i0.PSTRB;
            end
            else begin
                /*
                 * APB setup phase.
                 */
                force dut.apb_subsystem_i.uart_i1.PSEL =
                    1'b1;
                force dut.apb_subsystem_i.uart_i1.PENABLE =
                    1'b0;
                force dut.apb_subsystem_i.uart_i1.PWRITE =
                    1'b0;
                force dut.apb_subsystem_i.uart_i1.PADDR =
                    32'h1000_4020;
                force dut.apb_subsystem_i.uart_i1.PSTRB =
                    4'b1111;

                @(posedge clk);
                #1;

                /*
                 * APB access phase.
                 */
                @(negedge clk);
                force dut.apb_subsystem_i.uart_i1.PENABLE =
                    1'b1;

                @(posedge clk);
                #1;

                check_bit(
                    "UART1 invalid-offset access PREADY",
                    dut.apb_subsystem_i.uart_i1.PREADY,
                    1'b1
                );

                check_bit(
                    "UART1 invalid-offset access PSLVERR",
                    dut.apb_subsystem_i.uart_i1.PSLVERR,
                    1'b1
                );

                @(negedge clk);
                release dut.apb_subsystem_i.uart_i1.PSEL;
                release dut.apb_subsystem_i.uart_i1.PENABLE;
                release dut.apb_subsystem_i.uart_i1.PWRITE;
                release dut.apb_subsystem_i.uart_i1.PADDR;
                release dut.apb_subsystem_i.uart_i1.PSTRB;
            end
        end
    endtask

    /*
     * Direct legal APB write to either UART wrapper.
     */
    task uart_direct_apb_write;
        input integer uart_number;
        input [31:0] address;
        input [31:0] data;
        begin
            @(negedge clk);

            if (uart_number == 0) begin
                force dut.apb_subsystem_i.uart_i0.PSEL    = 1'b1;
                force dut.apb_subsystem_i.uart_i0.PENABLE = 1'b0;
                force dut.apb_subsystem_i.uart_i0.PWRITE  = 1'b1;
                force dut.apb_subsystem_i.uart_i0.PADDR   = address;
                force dut.apb_subsystem_i.uart_i0.PWDATA  = data;
                force dut.apb_subsystem_i.uart_i0.PSTRB   = 4'b1111;

                @(posedge clk);
                #1;

                @(negedge clk);
                force dut.apb_subsystem_i.uart_i0.PENABLE = 1'b1;

                @(posedge clk);
                #1;

                @(negedge clk);
                release dut.apb_subsystem_i.uart_i0.PSEL;
                release dut.apb_subsystem_i.uart_i0.PENABLE;
                release dut.apb_subsystem_i.uart_i0.PWRITE;
                release dut.apb_subsystem_i.uart_i0.PADDR;
                release dut.apb_subsystem_i.uart_i0.PWDATA;
                release dut.apb_subsystem_i.uart_i0.PSTRB;
            end
            else begin
                force dut.apb_subsystem_i.uart_i1.PSEL    = 1'b1;
                force dut.apb_subsystem_i.uart_i1.PENABLE = 1'b0;
                force dut.apb_subsystem_i.uart_i1.PWRITE  = 1'b1;
                force dut.apb_subsystem_i.uart_i1.PADDR   = address;
                force dut.apb_subsystem_i.uart_i1.PWDATA  = data;
                force dut.apb_subsystem_i.uart_i1.PSTRB   = 4'b1111;

                @(posedge clk);
                #1;

                @(negedge clk);
                force dut.apb_subsystem_i.uart_i1.PENABLE = 1'b1;

                @(posedge clk);
                #1;

                @(negedge clk);
                release dut.apb_subsystem_i.uart_i1.PSEL;
                release dut.apb_subsystem_i.uart_i1.PENABLE;
                release dut.apb_subsystem_i.uart_i1.PWRITE;
                release dut.apb_subsystem_i.uart_i1.PADDR;
                release dut.apb_subsystem_i.uart_i1.PWDATA;
                release dut.apb_subsystem_i.uart_i1.PSTRB;
            end

            @(posedge clk);
            #1;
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
        $display("FULL SOC UART REGISTER IRQ COVERAGE TEST STARTED");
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
        while ((cycle_count < 400000) &&
               (debug_out === 32'h0000_0000) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);


        /*
         * Cover and verify the APB wrapper-error response for both UARTs.
         */
        exercise_uart_wrapper_error_access(0);
        exercise_uart_wrapper_error_access(1);

        /*
         * Exercise both complete UART divisor paths:
         *
         *   divisor_reg -> core divisor -> baud divisor/eff_divisor
         *
         * First write FFFF so every divisor bit becomes one. Then select
         * 8001 and allow div_cnt to count through 0x8000 and return to zero,
         * covering both directions of all div_cnt bits. Finally restore the
         * normal divisor value of one.
         */

        /* UART0: DLAB=1, divisor FFFF, then divisor 8001. */
        uart_direct_apb_write(0, 32'h1000_300C, 32'h0000_0083);
        uart_direct_apb_write(0, 32'h1000_3000, 32'h0000_00FF);
        uart_direct_apb_write(0, 32'h1000_3004, 32'h0000_00FF);
        uart_direct_apb_write(0, 32'h1000_3000, 32'h0000_0001);
        uart_direct_apb_write(0, 32'h1000_3004, 32'h0000_0080);
        uart_direct_apb_write(0, 32'h1000_300C, 32'h0000_0003);

        /* UART1: DLAB=1, divisor FFFF, then divisor 8001. */
        uart_direct_apb_write(1, 32'h1000_400C, 32'h0000_0083);
        uart_direct_apb_write(1, 32'h1000_4000, 32'h0000_00FF);
        uart_direct_apb_write(1, 32'h1000_4004, 32'h0000_00FF);
        uart_direct_apb_write(1, 32'h1000_4000, 32'h0000_0001);
        uart_direct_apb_write(1, 32'h1000_4004, 32'h0000_0080);
        uart_direct_apb_write(1, 32'h1000_400C, 32'h0000_0003);

        /*
         * With divisor 0x8001, div_cnt reaches 0x8000 and then clears.
         * Both UART baud counters operate concurrently.
         */
        repeat (32775)
            @(posedge clk);

        /* Drive all divisor bits low and restore divisor=1 on UART0. */
        uart_direct_apb_write(0, 32'h1000_300C, 32'h0000_0083);
        uart_direct_apb_write(0, 32'h1000_3000, 32'h0000_0000);
        uart_direct_apb_write(0, 32'h1000_3004, 32'h0000_0000);
        uart_direct_apb_write(0, 32'h1000_3000, 32'h0000_0001);
        uart_direct_apb_write(0, 32'h1000_300C, 32'h0000_0003);

        /* Drive all divisor bits low and restore divisor=1 on UART1. */
        uart_direct_apb_write(1, 32'h1000_400C, 32'h0000_0083);
        uart_direct_apb_write(1, 32'h1000_4000, 32'h0000_0000);
        uart_direct_apb_write(1, 32'h1000_4004, 32'h0000_0000);
        uart_direct_apb_write(1, 32'h1000_4000, 32'h0000_0001);
        uart_direct_apb_write(1, 32'h1000_400C, 32'h0000_0003);

        /*
         * Toggle every Scratch Register bit in both directions.
         * SCR offset is 0x1C.
         */
        uart_direct_apb_write(0, 32'h1000_301C, 32'h0000_00FF);
        uart_direct_apb_write(0, 32'h1000_301C, 32'h0000_0000);

        uart_direct_apb_write(1, 32'h1000_401C, 32'h0000_00FF);
        uart_direct_apb_write(1, 32'h1000_401C, 32'h0000_0000);


        /*
         * UART EXTRA REGISTER TOGGLE COVERAGE
         *
         * LCR[6] BREAK:
         *   Exercise break_ctrl through APB -> UART core -> TX engine.
         *
         * MCR[3:0]:
         *   Toggle DTR#, RTS#, OUT1#, OUT2# while loopback is disabled.
         *
         * MCR[4]:
         *   Toggle loopback independently.
         *
         * FCR[0]:
         *   Toggle FIFO enable so fifo_enable and IIR FIFO indication
         *   bits exercise both directions.
         */

        /* UART0 BREAK on, then off. */
        uart_direct_apb_write(0, 32'h1000_300C, 32'h0000_0043);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(0, 32'h1000_300C, 32'h0000_0003);
        repeat (4) @(posedge clk);

        /* UART1 BREAK on, then off. */
        uart_direct_apb_write(1, 32'h1000_400C, 32'h0000_0043);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(1, 32'h1000_400C, 32'h0000_0003);
        repeat (4) @(posedge clk);

        /*
         * UART0 modem outputs:
         * LOOP=0 and DTR/RTS/OUT1/OUT2=1 drives active-low outputs low.
         * Then restore them high.
         */
        uart_direct_apb_write(0, 32'h1000_3010, 32'h0000_000F);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(0, 32'h1000_3010, 32'h0000_0000);
        repeat (4) @(posedge clk);

        /* UART0 loopback on, then off. */
        uart_direct_apb_write(0, 32'h1000_3010, 32'h0000_0010);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(0, 32'h1000_3010, 32'h0000_0000);
        repeat (4) @(posedge clk);

        /* UART1 modem outputs. */
        uart_direct_apb_write(1, 32'h1000_4010, 32'h0000_000F);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(1, 32'h1000_4010, 32'h0000_0000);
        repeat (4) @(posedge clk);

        /* UART1 loopback on, then off. */
        uart_direct_apb_write(1, 32'h1000_4010, 32'h0000_0010);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(1, 32'h1000_4010, 32'h0000_0000);
        repeat (4) @(posedge clk);

        /* UART0 FIFO enable on, then off. */
        uart_direct_apb_write(0, 32'h1000_3008, 32'h0000_0001);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(0, 32'h1000_3008, 32'h0000_0000);
        repeat (4) @(posedge clk);

        /* UART1 FIFO enable on, then off. */
        uart_direct_apb_write(1, 32'h1000_4008, 32'h0000_0001);
        repeat (4) @(posedge clk);
        uart_direct_apb_write(1, 32'h1000_4008, 32'h0000_0000);
        repeat (4) @(posedge clk);


        /*
         * UART REAL TX TOGGLE COVERAGE
         *
         * Keep loopback disabled and transmit a real byte on each UART.
         * This exercises the complete TX chain:
         *
         * THR -> TX FIFO -> TX engine -> uart_txd -> wrapper -> SoC uart_tx
         *
         * 0x55 guarantees alternating data bits and therefore both
         * low and high serial-line activity.
         */

        /* UART0: 8N1, loopback disabled, divisor already restored to 1. */
        uart_direct_apb_write(0, 32'h1000_3010, 32'h0000_0000);
        uart_direct_apb_write(0, 32'h1000_300C, 32'h0000_0003);
        uart_direct_apb_write(0, 32'h1000_3000, 32'h0000_0055);

        /* UART1: same real transmission. */
        uart_direct_apb_write(1, 32'h1000_4010, 32'h0000_0000);
        uart_direct_apb_write(1, 32'h1000_400C, 32'h0000_0003);
        uart_direct_apb_write(1, 32'h1000_4000, 32'h0000_0055);

        /*
         * Allow both complete 8N1 frames to finish and return TX high.
         */
        repeat (1000) @(posedge clk);

        /*
         * UART RX FIFO READ POINTER TOGGLE COVERAGE
         *
         * FIFO depth is 16, therefore rd_ptr is four bits wide.
         *
         * For each UART:
         *   1. Reset RX FIFO so rd_ptr starts at 0.
         *   2. Inject 9 bytes into the RX FIFO.
         *   3. Perform 9 valid FIFO reads.
         *
         * rd_ptr therefore advances:
         *
         *   0 -> 1 -> ... -> 9
         *
         * This produces:
         *   rd_ptr[2] : 0->1 at count 4, 1->0 at count 8
         *   rd_ptr[3] : 0->1 at count 8
         *
         * Finally reset the RX FIFO again:
         *
         *   9 -> 0
         *
         * which produces rd_ptr[3] 1->0.
         */

        /* Put both RX FIFOs into a known empty/pointer-zero state. */
        uart_direct_apb_write(0, 32'h1000_3008, 32'h0000_0002);
        uart_direct_apb_write(1, 32'h1000_4008, 32'h0000_0002);

        repeat (2) @(posedge clk);

        /*
         * Inject nine bytes into both RX FIFOs through the real FIFO
         * write interface. FIFO storage contents are irrelevant here;
         * only valid write/read pointer movement is being exercised.
         */
        @(negedge clk);

        force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.rx_fifo_wr_en =
            1'b1;
        force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.rx_fifo_wr_data =
            8'hA5;

        force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.rx_fifo_wr_en =
            1'b1;
        force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.rx_fifo_wr_data =
            8'h5A;

        repeat (9) @(posedge clk);

        @(negedge clk);

        release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.rx_fifo_wr_en;
        release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.rx_fifo_wr_data;

        release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.rx_fifo_wr_en;
        release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.rx_fifo_wr_data;

        /*
         * Pop all nine entries from each FIFO.
         * Because the FIFOs are non-empty, every asserted rx_rd_en causes
         * a real do_read and advances rd_ptr.
         */
        force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.rx_rd_en =
            1'b1;
        force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.rx_rd_en =
            1'b1;

        repeat (9) @(posedge clk);

        @(negedge clk);

        release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.rx_rd_en;
        release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.rx_rd_en;

        /*
         * rd_ptr is now 9 (4'b1001). Flush both RX FIFOs to return the
         * pointer to zero and obtain the final bit[3] 1->0 transition.
         */
        uart_direct_apb_write(0, 32'h1000_3008, 32'h0000_0002);
        uart_direct_apb_write(1, 32'h1000_4008, 32'h0000_0002);

        repeat (4) @(posedge clk);

        $display("");
        $display("UART register IRQ coverage test completed after %0d monitored cycles",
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
            "All 235 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_00EB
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

        check_word(
            "Firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        $display("");
        $display("==================================================");
        $display("UART REGISTER IRQ COVERAGE TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC UART REGISTER IRQ COVERAGE TEST PASSED");
        else
            $display("[FAIL] FULL SOC UART REGISTER IRQ COVERAGE TEST FAILED");

        $finish;
    end

endmodule
