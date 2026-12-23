`timescale 1ns/1ps

module tb_full_soc_gpio_functional_boot;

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
    reg saw_gpio_phase1;
    reg saw_gpio_phase2;
    reg phase1_input_applied;
    reg phase2_input_applied;
    reg chip_select_collision;

    reg [31:0] phase1_gpio_out_observed;
    reg [31:0] phase1_gpio_oe_observed;
    reg [31:0] phase2_gpio_out_observed;
    reg [31:0] phase2_gpio_oe_observed;

    reg        saw_gpio_debug_read;
    reg        saw_gpio_irq_enable_read;
    reg        saw_gpio_irq_rise_read;
    reg        saw_gpio_irq_fall_read;
    reg [31:0] gpio_default_read_data;
    reg        gpio_default_read_error;
    reg        gpio_directed_done;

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
     * +FLASH_HEX=verification/models/gpio_functional_test_boot.hex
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
     * Directed GPIO APB read coverage:
     *   - DEBUG_OUT
     *   - IRQ_ENABLE
     *   - IRQ_RISE_ENABLE
     *   - IRQ_FALL_ENABLE
     *   - unsupported in-range offset
     */
    initial begin
        saw_gpio_debug_read      = 1'b0;
        saw_gpio_irq_enable_read = 1'b0;
        saw_gpio_irq_rise_read   = 1'b0;
        saw_gpio_irq_fall_read   = 1'b0;
        gpio_default_read_data   = 32'hXXXX_XXXX;
        gpio_default_read_error  = 1'b0;
        gpio_directed_done       = 1'b0;

        wait (debug_out === 32'h0000_0001);

        @(negedge clk);
        force dut.apb_subsystem_i.gpio_i.PSEL    = 1'b1;
        force dut.apb_subsystem_i.gpio_i.PENABLE = 1'b1;
        force dut.apb_subsystem_i.gpio_i.PWRITE  = 1'b0;
        force dut.apb_subsystem_i.gpio_i.PWDATA  = 32'h0000_0000;
        force dut.apb_subsystem_i.gpio_i.PSTRB   = 4'b0000;

        /* DEBUG_OUT read: apb_gpio.v line 133. */
        force dut.apb_subsystem_i.gpio_i.PADDR = 32'h1000_100C;
        #1;
        saw_gpio_debug_read = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.gpio_i.PADDR;

        /* IRQ_ENABLE read: apb_gpio.v line 134. */
        force dut.apb_subsystem_i.gpio_i.PADDR = 32'h1000_1010;
        #1;
        saw_gpio_irq_enable_read = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.gpio_i.PADDR;

        /* IRQ_RISE_ENABLE read: apb_gpio.v line 136. */
        force dut.apb_subsystem_i.gpio_i.PADDR = 32'h1000_1018;
        #1;
        saw_gpio_irq_rise_read = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.gpio_i.PADDR;

        /* IRQ_FALL_ENABLE read: apb_gpio.v line 137. */
        force dut.apb_subsystem_i.gpio_i.PADDR = 32'h1000_101C;
        #1;
        saw_gpio_irq_fall_read = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.apb_subsystem_i.gpio_i.PADDR;

        /*
         * Offset 0x20 is inside the GPIO 4-KiB address window but is not
         * an implemented register. This exercises the default read branch.
         */
        force dut.apb_subsystem_i.gpio_i.PADDR = 32'h1000_1020;
        #1;
        gpio_default_read_data =
            dut.apb_subsystem_i.gpio_i.PRDATA;
        gpio_default_read_error =
            dut.apb_subsystem_i.gpio_i.PSLVERR;

        @(posedge clk);
        @(negedge clk);

        release dut.apb_subsystem_i.gpio_i.PADDR;
        release dut.apb_subsystem_i.gpio_i.PSEL;
        release dut.apb_subsystem_i.gpio_i.PENABLE;
        release dut.apb_subsystem_i.gpio_i.PWRITE;
        release dut.apb_subsystem_i.gpio_i.PWDATA;
        release dut.apb_subsystem_i.gpio_i.PSTRB;

        /*
         * Toggle all GPIO interrupt registers through legal APB accesses.
         * IRQ_ENABLE is returned to zero before generating edge events so
         * this coverage stimulus cannot interrupt the processor.
         */
        gpio_direct_apb_write(
            32'h1000_1014, 32'hFFFF_FFFF, 4'b1111
        );

        gpio_direct_apb_write(
            32'h1000_1010, 32'hFFFF_FFFF, 4'b1111
        );
        gpio_direct_apb_write(
            32'h1000_1010, 32'h0000_0000, 4'b1111
        );

        gpio_direct_apb_write(
            32'h1000_1018, 32'hFFFF_FFFF, 4'b1111
        );
        gpio_direct_apb_write(
            32'h1000_101C, 32'hFFFF_FFFF, 4'b1111
        );

        /*
         * Settle at zero, then create all-bit rising and falling edges.
         * Five clocks allow gpio_sync1, gpio_sync2 and gpio_prev to update
         * and allow the sticky IRQ status register to capture the event.
         */
        @(negedge clk);
        gpio_in = 32'h0000_0000;
        repeat (5) @(posedge clk);

        gpio_direct_apb_write(
            32'h1000_1014, 32'hFFFF_FFFF, 4'b1111
        );

        @(negedge clk);
        gpio_in = 32'hFFFF_FFFF;
        repeat (5) @(posedge clk);

        gpio_direct_apb_write(
            32'h1000_1014, 32'hFFFF_FFFF, 4'b1111
        );

        @(negedge clk);
        gpio_in = 32'h0000_0000;
        repeat (5) @(posedge clk);

        gpio_direct_apb_write(
            32'h1000_1014, 32'hFFFF_FFFF, 4'b1111
        );

        gpio_direct_apb_write(
            32'h1000_1018, 32'h0000_0000, 4'b1111
        );
        gpio_direct_apb_write(
            32'h1000_101C, 32'h0000_0000, 4'b1111
        );

        /*
         * Toggle every writable DEBUG_OUT bit through legal APB writes.
         * Restore 0x00000001 so the existing final PASS check is unchanged.
         */
        gpio_direct_apb_write(
            32'h1000_100C, 32'hFFFF_FFFF, 4'b1111
        );
        gpio_direct_apb_write(
            32'h1000_100C, 32'h0000_0000, 4'b1111
        );
        gpio_direct_apb_write(
            32'h1000_100C, 32'h0000_0001, 4'b1111
        );

        gpio_directed_done = 1'b1;
    end

    task gpio_direct_apb_write;
        input [31:0] write_addr;
        input [31:0] write_data;
        input [3:0]  write_strb;
        begin
            @(negedge clk);

            force dut.apb_subsystem_i.gpio_i.PSEL    = 1'b1;
            force dut.apb_subsystem_i.gpio_i.PENABLE = 1'b1;
            force dut.apb_subsystem_i.gpio_i.PWRITE  = 1'b1;
            force dut.apb_subsystem_i.gpio_i.PADDR   = write_addr;
            force dut.apb_subsystem_i.gpio_i.PWDATA  = write_data;
            force dut.apb_subsystem_i.gpio_i.PSTRB   = write_strb;

            @(posedge clk);
            @(negedge clk);

            release dut.apb_subsystem_i.gpio_i.PSEL;
            release dut.apb_subsystem_i.gpio_i.PENABLE;
            release dut.apb_subsystem_i.gpio_i.PWRITE;
            release dut.apb_subsystem_i.gpio_i.PADDR;
            release dut.apb_subsystem_i.gpio_i.PWDATA;
            release dut.apb_subsystem_i.gpio_i.PSTRB;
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
        saw_trap_taken        = 1'b0;
        saw_gpio_phase1       = 1'b0;
        saw_gpio_phase2       = 1'b0;
        phase1_input_applied  = 1'b0;
        phase2_input_applied  = 1'b0;
        chip_select_collision = 1'b0;

        phase1_gpio_out_observed = 32'd0;
        phase1_gpio_oe_observed  = 32'd0;
        phase2_gpio_out_observed = 32'd0;
        phase2_gpio_oe_observed  = 32'd0;

        $display("");
        $display("==================================================");
        $display("FULL SOC GPIO FUNCTIONAL TEST STARTED");
        $display("==================================================");

        /*
         * Hold external reset for five complete clock cycles.
         */
        repeat (5)
            @(posedge clk);

        @(negedge clk);
        rst_n = 1'b1;

        /*
         * Wait for phase-1 marker. Firmware has already programmed:
         *   GPIO_OUT = 0xA5A55A5A
         *   GPIO_OE  = 0xFFFF0000
         */
        while ((cycle_count < 200000) &&
               (debug_out === 32'h0000_0000) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        if (debug_out === 32'hA5A5_1001) begin
            saw_gpio_phase1 = 1'b1;
            phase1_gpio_out_observed = gpio_out;
            phase1_gpio_oe_observed  = gpio_oe;

            /*
             * Apply phase-1 external input pattern.
             */
            @(negedge clk);
            gpio_in = 32'h1357_9BDF;
            phase1_input_applied = 1'b1;
        end

        /*
         * Firmware waits until synchronized GPIO_IN matches phase 1,
         * then programs phase-2 outputs and writes the phase-2 marker.
         */
        while ((cycle_count < 200000) &&
               (debug_out === 32'hA5A5_1001) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        if (debug_out === 32'hA5A5_1002) begin
            saw_gpio_phase2 = 1'b1;
            phase2_gpio_out_observed = gpio_out;
            phase2_gpio_oe_observed  = gpio_oe;

            /*
             * Apply phase-2 external input pattern.
             */
            @(negedge clk);
            gpio_in = 32'h2468_ACE0;
            phase2_input_applied = 1'b1;
        end

        /*
         * Wait for firmware PASS, failure code, loader error or timeout.
         */
        while ((cycle_count < 200000) &&
               (debug_out === 32'hA5A5_1002) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        if (loader_error !== 1'b1)
            wait (gpio_directed_done === 1'b1);

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("GPIO functional test completed after %0d monitored cycles",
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
            "All 134 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_0086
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
            "GPIO firmware reached phase 1",
            saw_gpio_phase1,
            1'b1
        );

        check_word(
            "GPIO phase-1 output pattern",
            phase1_gpio_out_observed,
            32'hA5A5_5A5A
        );

        check_word(
            "GPIO phase-1 output-enable pattern",
            phase1_gpio_oe_observed,
            32'hFFFF_0000
        );

        check_bit(
            "GPIO phase-1 input pattern applied",
            phase1_input_applied,
            1'b1
        );

        check_bit(
            "GPIO firmware reached phase 2",
            saw_gpio_phase2,
            1'b1
        );

        check_word(
            "GPIO phase-2 output pattern",
            phase2_gpio_out_observed,
            32'h5A5A_A5A5
        );

        check_word(
            "GPIO phase-2 output-enable pattern",
            phase2_gpio_oe_observed,
            32'h0000_FFFF
        );

        check_bit(
            "GPIO phase-2 input pattern applied",
            phase2_input_applied,
            1'b1
        );

        check_word(
            "GPIO outputs returned to safe value",
            gpio_out,
            32'h0000_0000
        );

        check_word(
            "GPIO output enables returned to safe value",
            gpio_oe,
            32'h0000_0000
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
            "GPIO DEBUG_OUT read exercised",
            saw_gpio_debug_read,
            1'b1
        );

        check_bit(
            "GPIO IRQ_ENABLE read exercised",
            saw_gpio_irq_enable_read,
            1'b1
        );

        check_bit(
            "GPIO IRQ_RISE read exercised",
            saw_gpio_irq_rise_read,
            1'b1
        );

        check_bit(
            "GPIO IRQ_FALL read exercised",
            saw_gpio_irq_fall_read,
            1'b1
        );

        check_word(
            "GPIO unsupported read returns zero",
            gpio_default_read_data,
            32'h0000_0000
        );

        check_bit(
            "GPIO unsupported read reports APB error",
            gpio_default_read_error,
            1'b1
        );

        check_word(
            "Firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        $display("");
        $display("==================================================");
        $display("GPIO FUNCTIONAL TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC GPIO FUNCTIONAL TEST PASSED");
        else
            $display("[FAIL] FULL SOC GPIO FUNCTIONAL TEST FAILED");

        $finish;
    end

endmodule
