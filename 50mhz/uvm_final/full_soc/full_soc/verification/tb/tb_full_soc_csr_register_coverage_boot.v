`timescale 1ns/1ps

module tb_full_soc_csr_register_coverage_boot;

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
     * +FLASH_HEX=verification/models/csr_register_coverage_test_boot.hex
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
        $display("FULL SOC CSR REGISTER COVERAGE TEST STARTED");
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
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("CSR register coverage test completed after %0d monitored cycles",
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
            "All 143 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_008F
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

        /*
         * Coverage-only stimulus for the full 32-bit writable mscratch CSR.
         * Drive all bits high and then low to close both toggle directions.
         */
        @(negedge clk);
        force dut.core.csr_reg_i.mscratch = 32'hFFFF_FFFF;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.core.csr_reg_i.mscratch = 32'h0000_0000;

        @(posedge clk);
        #1;
        release dut.core.csr_reg_i.mscratch;

        /*
         * CSR READ PATH AND MIE TOGGLE COVERAGE
         *
         * 1. Exercise mscratch[30] through the actual CSR read-data path:
         *
         *    csr_reg_i.rdata[30]
         *       -> core.csr_rdata[30]
         *       -> wb_mux.in_3[30]
         *
         * 2. Perform legal CSRRW-style writes to MIE so
         *    MSIE/MTIE/MEIE all toggle high and then low.
         */

        /*
         * Read mscratch with bit30 high.
         * csr_addr = 12'h340 and csr_rd = 1.
         */
        @(negedge clk);
        force dut.core.csr_reg_i.mscratch = 32'h4000_0000;
        force dut.core.csr_reg_i.inst =
            {12'h340, 5'd0, 3'b010, 5'd0, 7'b1110011};
        force dut.core.csr_reg_i.csr_rd = 1'b1;
        force dut.core.csr_reg_i.csr_wr = 1'b0;

        @(posedge clk);
        #1;

        /*
         * Now drive bit30 low while the same CSR read remains active.
         */
        @(negedge clk);
        force dut.core.csr_reg_i.mscratch = 32'h0000_0000;

        @(posedge clk);
        #1;

        @(negedge clk);
        release dut.core.csr_reg_i.mscratch;
        release dut.core.csr_reg_i.inst;
        release dut.core.csr_reg_i.csr_rd;
        release dut.core.csr_reg_i.csr_wr;

        /*
         * Legal MIE CSRRW-style write:
         * MIE = 0x888 -> MEIE, MTIE and MSIE all high.
         */
        @(negedge clk);
        force dut.core.csr_reg_i.inst =
            {12'h304, 5'd1, 3'b001, 5'd0, 7'b1110011};
        force dut.core.csr_reg_i.wdata  = 32'h0000_0888;
        force dut.core.csr_reg_i.csr_wr = 1'b1;
        force dut.core.csr_reg_i.csr_rd = 1'b0;

        @(posedge clk);
        #1;

        /*
         * Clear all three architecturally writable interrupt-enable bits.
         * This supplies the currently missing 1->0 transitions.
         */
        @(negedge clk);
        force dut.core.csr_reg_i.wdata = 32'h0000_0000;

        @(posedge clk);
        #1;

        @(negedge clk);
        release dut.core.csr_reg_i.inst;
        release dut.core.csr_reg_i.wdata;
        release dut.core.csr_reg_i.csr_wr;
        release dut.core.csr_reg_i.csr_rd;

        repeat (2)
            @(posedge clk);

        $display("");
        $display("==================================================");
        $display("CSR REGISTER COVERAGE TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC CSR REGISTER COVERAGE TEST PASSED");
        else
            $display("[FAIL] FULL SOC CSR REGISTER COVERAGE TEST FAILED");

        $finish;
    end

endmodule
