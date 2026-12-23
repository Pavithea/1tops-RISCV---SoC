`timescale 1ns/1ps

module tb_full_soc_sram_bank_coverage_boot;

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

    reg saw_program_zero_strobe_write;
    reg saw_program_read_backpressure;
    reg saw_program_write_backpressure;
    reg saw_data_read_backpressure;
    reg saw_data_write_backpressure;
    reg sram_directed_done;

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
     * +FLASH_HEX=verification/models/sram_bank_coverage_test_boot.hex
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
     * Perform a legal full-word AXI write directly at either SRAM slave.
     *
     * sram_number:
     *   0 = Program SRAM
     *   1 = Data SRAM
     */
    task sram_direct_word_write;
        input integer sram_number;
        input [31:0] address;
        input [31:0] data;
        begin
            if (sram_number == 0) begin
                wait (dut.program_sram_i.state === 3'd0);

                @(negedge clk);
                force dut.program_sram_i.S_AXI_AWADDR  = address;
                force dut.program_sram_i.S_AXI_AWVALID = 1'b1;
                force dut.program_sram_i.S_AXI_WDATA   = data;
                force dut.program_sram_i.S_AXI_WSTRB   = 4'b1111;
                force dut.program_sram_i.S_AXI_WVALID  = 1'b1;
                force dut.program_sram_i.S_AXI_BREADY  = 1'b1;

                @(posedge clk);
                @(negedge clk);

                release dut.program_sram_i.S_AXI_AWADDR;
                release dut.program_sram_i.S_AXI_AWVALID;
                release dut.program_sram_i.S_AXI_WDATA;
                release dut.program_sram_i.S_AXI_WSTRB;
                release dut.program_sram_i.S_AXI_WVALID;

                wait (dut.program_sram_i.S_AXI_BVALID === 1'b1);
                @(posedge clk);
                @(negedge clk);

                release dut.program_sram_i.S_AXI_BREADY;
                wait (dut.program_sram_i.state === 3'd0);
            end
            else begin
                wait (dut.data_sram_i.state === 3'd0);

                @(negedge clk);
                force dut.data_sram_i.S_AXI_AWADDR  = address;
                force dut.data_sram_i.S_AXI_AWVALID = 1'b1;
                force dut.data_sram_i.S_AXI_WDATA   = data;
                force dut.data_sram_i.S_AXI_WSTRB   = 4'b1111;
                force dut.data_sram_i.S_AXI_WVALID  = 1'b1;
                force dut.data_sram_i.S_AXI_BREADY  = 1'b1;

                @(posedge clk);
                @(negedge clk);

                release dut.data_sram_i.S_AXI_AWADDR;
                release dut.data_sram_i.S_AXI_AWVALID;
                release dut.data_sram_i.S_AXI_WDATA;
                release dut.data_sram_i.S_AXI_WSTRB;
                release dut.data_sram_i.S_AXI_WVALID;

                wait (dut.data_sram_i.S_AXI_BVALID === 1'b1);
                @(posedge clk);
                @(negedge clk);

                release dut.data_sram_i.S_AXI_BREADY;
                wait (dut.data_sram_i.state === 3'd0);
            end
        end
    endtask

    /*
     * Read the selected SRAM word so that the corresponding macro O output
     * and collar output become visible to toggle coverage.
     */
    task sram_direct_word_read;
        input integer sram_number;
        input [31:0] address;
        begin
            if (sram_number == 0) begin
                wait (dut.program_sram_i.state === 3'd0);

                @(negedge clk);
                force dut.program_sram_i.S_AXI_ARADDR  = address;
                force dut.program_sram_i.S_AXI_ARVALID = 1'b1;
                force dut.program_sram_i.S_AXI_RREADY  = 1'b1;

                @(posedge clk);
                @(negedge clk);

                release dut.program_sram_i.S_AXI_ARADDR;
                release dut.program_sram_i.S_AXI_ARVALID;

                wait (dut.program_sram_i.S_AXI_RVALID === 1'b1);
                @(posedge clk);
                @(negedge clk);

                release dut.program_sram_i.S_AXI_RREADY;
                wait (dut.program_sram_i.state === 3'd0);
            end
            else begin
                wait (dut.data_sram_i.state === 3'd0);

                @(negedge clk);
                force dut.data_sram_i.S_AXI_ARADDR  = address;
                force dut.data_sram_i.S_AXI_ARVALID = 1'b1;
                force dut.data_sram_i.S_AXI_RREADY  = 1'b1;

                @(posedge clk);
                @(negedge clk);

                release dut.data_sram_i.S_AXI_ARADDR;
                release dut.data_sram_i.S_AXI_ARVALID;

                wait (dut.data_sram_i.S_AXI_RVALID === 1'b1);
                @(posedge clk);
                @(negedge clk);

                release dut.data_sram_i.S_AXI_RREADY;
                wait (dut.data_sram_i.state === 3'd0);
            end
        end
    endtask

    /*
     * Toggle all 32 functional data bits at one physical SRAM bank output:
     *   initial/zero -> all ones -> all zeros.
     */
    task exercise_sram_bank_data_toggle;
        input integer sram_number;
        input [31:0] address;
        begin
            sram_direct_word_write(
                sram_number, address, 32'hFFFF_FFFF
            );
            sram_direct_word_read(
                sram_number, address
            );

            sram_direct_word_write(
                sram_number, address, 32'h0000_0000
            );
            sram_direct_word_read(
                sram_number, address
            );

            /*
             * SRAM macro outputs may previously contain X. The first
             * X-to-one observation is not scored as a legal toggle.
             * Drive ones again after the known-zero observation so every
             * functional bit receives a guaranteed 0-to-1 transition.
             */
            sram_direct_word_write(
                sram_number, address, 32'hFFFF_FFFF
            );
            sram_direct_word_read(
                sram_number, address
            );
        end
    endtask

    /*
     * Directed SRAM-slave coverage after firmware completion:
     *   - Program SRAM zero-strobe write exercises all four false WSTRB paths.
     *   - Program/Data SRAM read-response backpressure.
     *   - Program/Data SRAM write-response backpressure.
     */
    initial begin
        saw_program_zero_strobe_write = 1'b0;
        saw_program_read_backpressure = 1'b0;
        saw_program_write_backpressure = 1'b0;
        saw_data_read_backpressure = 1'b0;
        saw_data_write_backpressure = 1'b0;
        sram_directed_done = 1'b0;

        wait (debug_out === 32'h0000_0001);

        /*
         * Stop CPU instruction traffic while directly exercising Program
         * SRAM. Otherwise instruction fetches can overwrite the macro O
         * value between the controlled zero and one observations.
         */
        @(negedge clk);
        force dut.imem_req = 1'b0;

        wait (dut.axi_master_i.state === 3'd0);
        wait (dut.program_sram_i.state === 3'd0);

        /*
         * Program SRAM zero-strobe write.
         * WSTRB=0000 preserves the existing instruction word.
         */
        wait (dut.program_sram_i.state === 3'd0);
        @(negedge clk);

        force dut.program_sram_i.S_AXI_AWADDR  = 32'h0001_3000;
        force dut.program_sram_i.S_AXI_AWVALID = 1'b1;
        force dut.program_sram_i.S_AXI_WDATA   = 32'hA5A5_5A5A;
        force dut.program_sram_i.S_AXI_WSTRB   = 4'b0000;
        force dut.program_sram_i.S_AXI_WVALID  = 1'b1;
        force dut.program_sram_i.S_AXI_BREADY  = 1'b0;

        @(posedge clk);
        @(negedge clk);

        release dut.program_sram_i.S_AXI_AWADDR;
        release dut.program_sram_i.S_AXI_AWVALID;
        release dut.program_sram_i.S_AXI_WDATA;
        release dut.program_sram_i.S_AXI_WSTRB;
        release dut.program_sram_i.S_AXI_WVALID;

        wait ((dut.program_sram_i.state === 3'd7) &&
              (dut.program_sram_i.S_AXI_BVALID === 1'b1));

        @(posedge clk);
        #1;
        if ((dut.program_sram_i.state === 3'd7) &&
            (dut.program_sram_i.S_AXI_BVALID === 1'b1) &&
            (dut.program_sram_i.S_AXI_BREADY === 1'b0)) begin
            saw_program_zero_strobe_write = 1'b1;
            saw_program_write_backpressure = 1'b1;
        end

        @(negedge clk);
        force dut.program_sram_i.S_AXI_BREADY = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.program_sram_i.S_AXI_BREADY;

        /* Program SRAM read-response backpressure. */
        wait (dut.program_sram_i.state === 3'd0);
        @(negedge clk);

        force dut.program_sram_i.S_AXI_ARADDR  = 32'h0001_3000;
        force dut.program_sram_i.S_AXI_ARVALID = 1'b1;
        force dut.program_sram_i.S_AXI_RREADY  = 1'b0;

        @(posedge clk);
        @(negedge clk);

        release dut.program_sram_i.S_AXI_ARADDR;
        release dut.program_sram_i.S_AXI_ARVALID;

        wait ((dut.program_sram_i.state === 3'd3) &&
              (dut.program_sram_i.S_AXI_RVALID === 1'b1));

        @(posedge clk);
        #1;
        if ((dut.program_sram_i.state === 3'd3) &&
            (dut.program_sram_i.S_AXI_RVALID === 1'b1) &&
            (dut.program_sram_i.S_AXI_RREADY === 1'b0))
            saw_program_read_backpressure = 1'b1;

        @(negedge clk);
        force dut.program_sram_i.S_AXI_RREADY = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.program_sram_i.S_AXI_RREADY;

        /* Data SRAM zero-strobe write with B-channel backpressure. */
        wait (dut.data_sram_i.state === 3'd0);
        @(negedge clk);

        force dut.data_sram_i.S_AXI_AWADDR  = 32'h0002_3000;
        force dut.data_sram_i.S_AXI_AWVALID = 1'b1;
        force dut.data_sram_i.S_AXI_WDATA   = 32'h5A5A_A5A5;
        force dut.data_sram_i.S_AXI_WSTRB   = 4'b0000;
        force dut.data_sram_i.S_AXI_WVALID  = 1'b1;
        force dut.data_sram_i.S_AXI_BREADY  = 1'b0;

        @(posedge clk);
        @(negedge clk);

        release dut.data_sram_i.S_AXI_AWADDR;
        release dut.data_sram_i.S_AXI_AWVALID;
        release dut.data_sram_i.S_AXI_WDATA;
        release dut.data_sram_i.S_AXI_WSTRB;
        release dut.data_sram_i.S_AXI_WVALID;

        wait ((dut.data_sram_i.state === 3'd7) &&
              (dut.data_sram_i.S_AXI_BVALID === 1'b1));

        @(posedge clk);
        #1;
        if ((dut.data_sram_i.state === 3'd7) &&
            (dut.data_sram_i.S_AXI_BVALID === 1'b1) &&
            (dut.data_sram_i.S_AXI_BREADY === 1'b0))
            saw_data_write_backpressure = 1'b1;

        @(negedge clk);
        force dut.data_sram_i.S_AXI_BREADY = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.data_sram_i.S_AXI_BREADY;

        /* Data SRAM read-response backpressure. */
        wait (dut.data_sram_i.state === 3'd0);
        @(negedge clk);

        force dut.data_sram_i.S_AXI_ARADDR  = 32'h0002_3000;
        force dut.data_sram_i.S_AXI_ARVALID = 1'b1;
        force dut.data_sram_i.S_AXI_RREADY  = 1'b0;

        @(posedge clk);
        @(negedge clk);

        release dut.data_sram_i.S_AXI_ARADDR;
        release dut.data_sram_i.S_AXI_ARVALID;

        wait ((dut.data_sram_i.state === 3'd3) &&
              (dut.data_sram_i.S_AXI_RVALID === 1'b1));

        @(posedge clk);
        #1;
        if ((dut.data_sram_i.state === 3'd3) &&
            (dut.data_sram_i.S_AXI_RVALID === 1'b1) &&
            (dut.data_sram_i.S_AXI_RREADY === 1'b0))
            saw_data_read_backpressure = 1'b1;

        @(negedge clk);
        force dut.data_sram_i.S_AXI_RREADY = 1'b1;
        @(posedge clk);
        @(negedge clk);
        release dut.data_sram_i.S_AXI_RREADY;

        /*
         * Exercise one safe word in every Program SRAM bank.
         *
         * Address bits [13:12] select banks 0, 1, 2 and 3.
         * Bank-0 address 0x0001_0C00 is beyond the loaded firmware image.
         */
        exercise_sram_bank_data_toggle(
            0, 32'h0001_0C00
        );
        exercise_sram_bank_data_toggle(
            0, 32'h0001_1C00
        );
        exercise_sram_bank_data_toggle(
            0, 32'h0001_2C00
        );
        exercise_sram_bank_data_toggle(
            0, 32'h0001_3C00
        );

        /*
         * Exercise one safe word in every Data SRAM bank.
         */
        exercise_sram_bank_data_toggle(
            1, 32'h0002_0C00
        );
        exercise_sram_bank_data_toggle(
            1, 32'h0002_1C00
        );
        exercise_sram_bank_data_toggle(
            1, 32'h0002_2C00
        );
        exercise_sram_bank_data_toggle(
            1, 32'h0002_3C00
        );

        @(negedge clk);
        release dut.imem_req;

        @(posedge clk);
        sram_directed_done = 1'b1;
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
        chip_select_collision = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC SRAM BANK COVERAGE TEST STARTED");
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

        if (loader_error !== 1'b1)
            wait (sram_directed_done === 1'b1);

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("SRAM bank coverage test completed after %0d monitored cycles",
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
            "All 88 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_0058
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
            "Program SRAM zero-strobe write exercised",
            saw_program_zero_strobe_write,
            1'b1
        );

        check_bit(
            "Program SRAM read backpressure exercised",
            saw_program_read_backpressure,
            1'b1
        );

        check_bit(
            "Program SRAM write backpressure exercised",
            saw_program_write_backpressure,
            1'b1
        );

        check_bit(
            "Data SRAM read backpressure exercised",
            saw_data_read_backpressure,
            1'b1
        );

        check_bit(
            "Data SRAM write backpressure exercised",
            saw_data_write_backpressure,
            1'b1
        );

        check_word(
            "Firmware wrote DEBUG_OUT PASS value",
            debug_out,
            32'h0000_0001
        );

        $display("");
        $display("==================================================");
        $display("SRAM BANK COVERAGE TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC SRAM BANK COVERAGE TEST PASSED");
        else
            $display("[FAIL] FULL SOC SRAM BANK COVERAGE TEST FAILED");

        $finish;
    end

endmodule
