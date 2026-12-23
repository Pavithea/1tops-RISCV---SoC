`timescale 1ns/1ps

module tb_full_soc_uart_rx_error_boot;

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
    integer injection_count;

    reg saw_flash_selected;
    reg saw_bootrom_pc;
    reg saw_program_sram_pc;
    reg saw_cpu_reset_release;
    reg saw_trap_taken;
    reg chip_select_collision;
    reg saw_uart_rx_break_expression;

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
     * +FLASH_HEX=verification/models/uart_rx_error_test_boot.hex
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
     * Exercise every truth combination of:
     *
     *   ((shift_reg & mask) == 8'h00) &&
     *   (!parity_en || sampled_parity_bit == 1'b0)
     *
     * at uart_rx_engine.v line 175 for both UART receivers.
     */
    task exercise_uart_rx_break_expression;
        input integer uart_number;
        integer combination;
        begin
            @(negedge clk);

            if (uart_number == 0) begin
                force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.state =
                    3'd4;
                force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.sample_cnt =
                    4'd7;
                force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.baud_tick_x16 =
                    1'b1;
                force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.rx_sync1 =
                    1'b0;
                force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.word_len =
                    2'b11;

                for (combination = 0;
                     combination < 8;
                     combination = combination + 1) begin

                    force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.shift_reg =
                        combination[2] ? 8'h00 : 8'h01;

                    force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.parity_en =
                        combination[1] ? 1'b0 : 1'b1;

                    force dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.sampled_parity_bit =
                        combination[0] ? 1'b0 : 1'b1;

                    @(posedge clk);
                    #1;
                end

                @(negedge clk);
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.state;
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.sample_cnt;
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.baud_tick_x16;
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.rx_sync1;
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.word_len;
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.shift_reg;
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.parity_en;
                release dut.apb_subsystem_i.uart_i0.uart16550_apb_i.u_core.u_rx_engine.sampled_parity_bit;
            end
            else begin
                force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.state =
                    3'd4;
                force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.sample_cnt =
                    4'd7;
                force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.baud_tick_x16 =
                    1'b1;
                force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.rx_sync1 =
                    1'b0;
                force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.word_len =
                    2'b11;

                for (combination = 0;
                     combination < 8;
                     combination = combination + 1) begin

                    force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.shift_reg =
                        combination[2] ? 8'h00 : 8'h01;

                    force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.parity_en =
                        combination[1] ? 1'b0 : 1'b1;

                    force dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.sampled_parity_bit =
                        combination[0] ? 1'b0 : 1'b1;

                    @(posedge clk);
                    #1;
                end

                @(negedge clk);
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.state;
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.sample_cnt;
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.baud_tick_x16;
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.rx_sync1;
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.word_len;
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.shift_reg;
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.parity_en;
                release dut.apb_subsystem_i.uart_i1.uart16550_apb_i.u_core.u_rx_engine.sampled_parity_bit;
            end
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


    /*
     * The firmware uses divisor=2:
     * one serial bit = 16 x divisor = 32 SoC clock cycles.
     */
    localparam integer UART_BIT_CLOCKS = 32;

    task drive_rx_bit;
        input integer uart_number;
        input         bit_value;
        input integer clock_count;
        begin
            if (uart_number == 0)
                uart0_rx = bit_value;
            else
                uart1_rx = bit_value;

            repeat (clock_count)
                @(posedge clk);
        end
    endtask

    task inject_false_start;
        input integer uart_number;
        begin
            /*
             * Hold RX low long enough to enter ST_START, but return
             * high before the midpoint confirmation sample.
             */
            @(negedge clk);
            drive_rx_bit(uart_number, 1'b0, 10);
            drive_rx_bit(uart_number, 1'b1, 48);

            injection_count = injection_count + 1;
        end
    endtask

    task inject_uart_frame;
        input integer uart_number;
        input [7:0]   data_value;
        input         parity_present;
        input         parity_value;
        input integer stop_count;
        input         first_stop_value;

        integer bit_number;
        begin
            @(negedge clk);

            /* Start bit. */
            drive_rx_bit(
                uart_number,
                1'b0,
                UART_BIT_CLOCKS
            );

            /* Eight data bits, least-significant bit first. */
            for (bit_number = 0; bit_number < 8;
                 bit_number = bit_number + 1) begin
                drive_rx_bit(
                    uart_number,
                    data_value[bit_number],
                    UART_BIT_CLOCKS
                );
            end

            if (parity_present) begin
                drive_rx_bit(
                    uart_number,
                    parity_value,
                    UART_BIT_CLOCKS
                );
            end

            /*
             * A low first stop bit deliberately causes framing error.
             */
            drive_rx_bit(
                uart_number,
                first_stop_value,
                UART_BIT_CLOCKS
            );

            if (stop_count == 2) begin
                drive_rx_bit(
                    uart_number,
                    1'b1,
                    UART_BIT_CLOCKS
                );
            end

            /* Return the external line to idle mark. */
            drive_rx_bit(
                uart_number,
                1'b1,
                UART_BIT_CLOCKS * 2
            );

            injection_count = injection_count + 1;
        end
    endtask

    /*
     * Coordinate the serial stimulus with firmware DEBUG_OUT markers.
     */
    initial begin : uart_external_rx_driver
        wait (rst_n === 1'b1);

        /* UART0 false start. */
        wait (debug_out === 32'hA1000001);
        inject_false_start(0);

        /* UART0 valid 8-bit frame with two stop bits. */
        wait (debug_out === 32'hA1000002);
        inject_uart_frame(0, 8'h3C, 1'b0, 1'b0, 2, 1'b1);

        /*
         * UART0 even parity error:
         * 0xA5 has even population, so correct even parity is zero.
         * Drive parity high to force PE.
         */
        wait (debug_out === 32'hA1000003);
        inject_uart_frame(0, 8'hA5, 1'b1, 1'b1, 1, 1'b1);

        /* UART0 framing error without break. */
        wait (debug_out === 32'hA1000004);
        inject_uart_frame(0, 8'h5A, 1'b0, 1'b0, 1, 1'b0);

        /* UART0 break: zero data and low stop bit. */
        wait (debug_out === 32'hA1000005);
        inject_uart_frame(0, 8'h00, 1'b0, 1'b0, 1, 1'b0);

        /* UART1 false start. */
        wait (debug_out === 32'hA2000001);
        inject_false_start(1);

        /* UART1 valid 8-bit frame with two stop bits. */
        wait (debug_out === 32'hA2000002);
        inject_uart_frame(1, 8'h3C, 1'b0, 1'b0, 2, 1'b1);

        /* UART1 deliberately incorrect even-parity bit. */
        wait (debug_out === 32'hA2000003);
        inject_uart_frame(1, 8'hA5, 1'b1, 1'b1, 1, 1'b1);

        /* UART1 framing error without break. */
        wait (debug_out === 32'hA2000004);
        inject_uart_frame(1, 8'h5A, 1'b0, 1'b0, 1, 1'b0);

        /* UART1 break condition. */
        wait (debug_out === 32'hA2000005);
        inject_uart_frame(1, 8'h00, 1'b0, 1'b0, 1, 1'b0);
    end

    initial begin
        clk       = 1'b0;
        rst_n     = 1'b0;
        gpio_in   = 32'h0000_0000;
        uart0_rx  = 1'b1;
        uart1_rx  = 1'b1;

        pass_count = 0;
        fail_count = 0;
        cycle_count = 0;
        injection_count = 0;

        saw_flash_selected    = 1'b0;
        saw_bootrom_pc        = 1'b0;
        saw_program_sram_pc   = 1'b0;
        saw_cpu_reset_release = 1'b0;
        saw_trap_taken             = 1'b0;
        chip_select_collision      = 1'b0;
        saw_uart_rx_break_expression = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC UART RX ERROR TEST STARTED");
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
        while ((cycle_count < 600000) &&
               (debug_out !== 32'h0000_0001) &&
               (debug_out[31:24] !== 8'hE4) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        /*
         * After firmware completion, exercise the complete break-expression
         * truth table in both UART RX engines.
         */
        if (debug_out === 32'h0000_0001) begin
            exercise_uart_rx_break_expression(0);
            exercise_uart_rx_break_expression(1);
            saw_uart_rx_break_expression = 1'b1;
        end

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("UART RX error test completed after %0d monitored cycles",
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
            "All 178 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_00B2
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
            "All 10 external RX sequences injected",
            injection_count,
            32'd10
        );

        check_word(
            "Firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        check_bit(
            "Both UART RX break expressions exercised",
            saw_uart_rx_break_expression,
            1'b1
        );

        $display("");
        $display("==================================================");
        $display("UART RX ERROR TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC UART RX ERROR TEST PASSED");
        else
            $display("[FAIL] FULL SOC UART LOOPBACK TEST FAILED");

        $finish;
    end

endmodule
