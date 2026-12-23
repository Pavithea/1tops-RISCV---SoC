`timescale 1ns/1fs

// Full-chip concurrency test. Firmware deliberately accumulates PLIC, CLINT
// software, and CLINT timer events while global MIE is masked, verifies the
// core architectural priority, then receives a GPIO interrupt during an active
// data-memory transaction to exercise interrupt deferral across data_wait.
module tb_soc_fw_interrupt_concurrency;
    reg clk;
    reg rst_n;
    reg [31:0] gpio_in;
    reg [31:0] gpio_tb_oe;
    reg uart0_rx;
    reg uart1_rx;
    reg flash_image_loaded;

    wire spi_sclk;
    wire spi_mosi;
    wire spi_miso;
    wire spi_flash_cs_n;
    wire spi_peripheral_cs_n;
    tri  [31:0] gpio_pad;
    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;
    wire [31:0] gpio_drive_enable;
    wire boot_ok;
    wire boot_error;
    wire uart0_tx;
    wire uart1_tx;

    integer pass_count;
    integer fail_count;
    integer cycles;
    integer irq_count;
    integer peripheral_select_count;
    integer i;
    reg [1:0] irq_sequence [0:7];
    reg gpio_injected;
    reg injected_during_memory_request;
    reg simultaneous_cs_seen;
    reg flash_selected_after_boot;

    localparam [31:0] PHASE_GPIO_SIGNATURE = 32'h1A2B_0002;
    localparam [31:0] PASS_SIGNATURE       = 32'h1A2B_CAFE;
    localparam [1:0] IRQ_EXT = 2'd1;
    localparam [1:0] IRQ_SW  = 2'd2;
    localparam [1:0] IRQ_TMR = 2'd3;

    rv32i_chip_top_bootrom_spiflash_cio250 #(
        .FLASH_CLK_DIV(16'd1),
        .BOOT_TIMEOUT_CYCLES(32'd150_000)
    ) dut (
        .clk_pad(clk), .rst_n_pad(rst_n),
        .spi_flash_sclk_pad(spi_sclk),
        .spi_flash_mosi_pad(spi_mosi),
        .spi_flash_miso_pad(spi_miso),
        .spi_flash_cs_n_pad(spi_flash_cs_n),
        .spi_peripheral_cs_n_pad(spi_peripheral_cs_n),
        .gpio_pad(gpio_pad),
        .uart0_rx_pad(uart0_rx), .uart0_tx_pad(uart0_tx),
        .uart1_rx_pad(uart1_rx), .uart1_tx_pad(uart1_tx),
        .boot_ok_pad(boot_ok), .boot_error_pad(boot_error)
    );

    // External-board GPIO driver. gpio_tb_oe controls only the testbench
    // driver; the DUT independently controls each pin through soc_gpio_oe.
    genvar gpio_tb_i;
    generate
        for (gpio_tb_i = 0; gpio_tb_i < 32; gpio_tb_i = gpio_tb_i + 1) begin : g_tb_gpio_drive
            assign gpio_pad[gpio_tb_i] = gpio_tb_oe[gpio_tb_i] ?
                                          gpio_in[gpio_tb_i] : 1'bz;
        end
    endgenerate

    assign gpio_out = dut.soc_gpio_out;
    assign gpio_oe = dut.soc_gpio_oe;
    assign gpio_drive_enable = dut.gpio_drive_enable;

    spi_flash_model #(.ADDR_WIDTH(16), .INIT_VALUE(8'hFF)) flash (
        .spi_sclk(spi_sclk), .spi_mosi(spi_mosi),
        .spi_miso(spi_miso), .spi_cs_n(spi_flash_cs_n)
    );

    `include "spi_image_interrupt_concurrency.vh"

    initial begin
        clk = 1'b0;
        forever #20 clk = ~clk;
    end

    task check_condition;
        input [319:0] name;
        input condition;
        begin
            if (condition === 1'b1) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s", name);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0s", name);
            end
        end
    endtask

    task check32;
        input [319:0] name;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s actual=%08x", name, actual);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0s expected=%08x actual=%08x",
                         name, expected, actual);
            end
        end
    endtask

    always @(negedge spi_peripheral_cs_n)
        peripheral_select_count = peripheral_select_count + 1;

    always @(negedge spi_flash_cs_n) begin
        if (dut.soc_i.loader_done)
            flash_selected_after_boot = 1'b1;
    end

    always @(*) begin
        if ((spi_flash_cs_n === 1'b0) &&
            (spi_peripheral_cs_n === 1'b0))
            simultaneous_cs_seen = 1'b1;
    end

    // These core wires identify accepted interrupts, not merely pending lines.
    always @(posedge clk) begin
        if (!rst_n || dut.soc_i.cpu_rst_dbg) begin
            irq_count <= 0;
        end else begin
            if (dut.soc_i.core.external_irq_taken_MW) begin
                if (irq_count < 8)
                    irq_sequence[irq_count] <= IRQ_EXT;
                irq_count <= irq_count + 1;
            end else if (dut.soc_i.core.software_irq_taken_MW) begin
                if (irq_count < 8)
                    irq_sequence[irq_count] <= IRQ_SW;
                irq_count <= irq_count + 1;
            end else if (dut.soc_i.core.timer_irq_taken_MW) begin
                if (irq_count < 8)
                    irq_sequence[irq_count] <= IRQ_TMR;
                irq_count <= irq_count + 1;
            end
        end
    end

    // Inject an asynchronous GPIO edge only when the firmware has entered its
    // MIE-enabled memory-stress phase and a real data-memory request is active.
    initial begin : gpio_interrupt_injector
        gpio_injected = 1'b0;
        injected_during_memory_request = 1'b0;
        wait (flash_image_loaded === 1'b1);
        wait (dut.soc_i.debug_out === PHASE_GPIO_SIGNATURE);
        wait ((dut.soc_i.mem_re === 1'b1) || (dut.soc_i.mem_we === 1'b1));
        injected_during_memory_request = 1'b1;
        @(negedge clk);
        gpio_in[0] = 1'b1;
        repeat (8) @(posedge clk);
        @(negedge clk);
        gpio_in[0] = 1'b0;
        gpio_injected = 1'b1;
    end

    initial begin
        pass_count = 0;
        fail_count = 0;
        cycles = 0;
        irq_count = 0;
        peripheral_select_count = 0;
        simultaneous_cs_seen = 1'b0;
        flash_selected_after_boot = 1'b0;
        rst_n = 1'b0;
        gpio_in = 32'd0;
        gpio_tb_oe = 32'h0000_0001; // external source drives GPIO0 only
        uart0_rx = 1'b1;
        uart1_rx = 1'b1;
        for (i = 0; i < 8; i = i + 1)
            irq_sequence[i] = 2'd0;

        wait (flash_image_loaded === 1'b1);
        repeat (8) @(posedge clk);
        rst_n = 1'b1;

        while (!boot_ok && !boot_error &&
               (cycles < 180_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        check_condition("concurrency image boot completed",
                        boot_ok === 1'b1);
        check_condition("concurrency image CRC/header accepted",
                        boot_error === 1'b0);
        check32("concurrency image word count",
                {19'd0, dut.soc_i.loader_words_loaded}, FLASH_IMAGE_WORDS);

        cycles = 0;
        while ((dut.soc_i.debug_out !== PASS_SIGNATURE) &&
               (cycles < 350_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
            if ((dut.soc_i.debug_out !== 32'd0) &&
                (dut.soc_i.debug_out !== PHASE_GPIO_SIGNATURE) &&
                (dut.soc_i.debug_out !== PASS_SIGNATURE)) begin
                $display("[FAIL] Firmware failure code=%08x pc=%08x inst=%08x",
                         dut.soc_i.debug_out,
                         dut.soc_i.pc_debug,
                         dut.soc_i.inst_debug);
                fail_count = fail_count + 1;
                cycles = 350_000;
            end
        end

        check32("interrupt-concurrency pass signature",
                dut.soc_i.debug_out, PASS_SIGNATURE);
        check_condition("GPIO edge was injected", gpio_injected === 1'b1);
        check_condition("GPIO0 remained input during external stimulus",
                        gpio_oe[0] === 1'b0);
        check_condition("GPIO edge coincided with active memory request",
                        injected_during_memory_request === 1'b1);
        check_condition("five architectural interrupts accepted",
                        irq_count == 5);
        check_condition("interrupt 1 external", irq_sequence[0] == IRQ_EXT);
        check_condition("interrupt 2 external", irq_sequence[1] == IRQ_EXT);
        check_condition("interrupt 3 software", irq_sequence[2] == IRQ_SW);
        check_condition("interrupt 4 timer", irq_sequence[3] == IRQ_TMR);
        check_condition("interrupt 5 deferred GPIO external",
                        irq_sequence[4] == IRQ_EXT);
        check_condition("runtime SPI transfer selected peripheral",
                        peripheral_select_count > 0);
        check_condition("flash never selected after loader handover",
                        flash_selected_after_boot === 1'b0);
        check_condition("two chip selects never active together",
                        simultaneous_cs_seen === 1'b0);
        check_condition("CPU remains released at completion",
                        dut.soc_i.cpu_rst_dbg === 1'b0);

        if (fail_count == 0)
            $display("[PASS] TB_SOC_FW_INTERRUPT_CONCURRENCY pass=%0d",
                     pass_count);
        else
            $display("[FAIL] TB_SOC_FW_INTERRUPT_CONCURRENCY pass=%0d fail=%0d",
                     pass_count, fail_count);
        #100;
        $finish;
    end

    initial begin
        #25_000_000;
        $display("[FAIL] TB_SOC_FW_INTERRUPT_CONCURRENCY global timeout");
        $finish;
    end
endmodule
