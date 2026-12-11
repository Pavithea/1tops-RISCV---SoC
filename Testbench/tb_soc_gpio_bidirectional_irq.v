`timescale 1ns/1fs

// ============================================================================
// Full-chip GPIO pad test for the single 32-bit bidirectional package bus.
// Verifies:
//   1) reset/boot high-impedance safety,
//   2) lower outputs and upper inputs operating simultaneously,
//   3) dynamic per-pin direction reversal without contention,
//   4) GPIO input readback of both external and internally driven pad levels,
//   5) GPIO rising- and falling-edge interrupts through the PLIC,
//   6) final all-32-bit output operation.
// ============================================================================
module tb_soc_gpio_bidirectional_irq;
    reg clk;
    reg rst_n;
    reg flash_image_loaded;
    reg uart0_rx;
    reg uart1_rx;

    reg [31:0] gpio_ext_value;
    reg [31:0] gpio_ext_oe;
    tri [31:0] gpio_pad;

    wire spi_sclk;
    wire spi_mosi;
    wire spi_miso;
    wire spi_flash_cs_n;
    wire spi_peripheral_cs_n;
    wire uart0_tx;
    wire uart1_tx;
    wire boot_ok;
    wire boot_error;

    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;
    wire [31:0] gpio_drive_enable;

    integer pass_count;
    integer fail_count;
    integer cycles;
    integer external_irq_count;
    integer monitor_i;
    reg contention_seen;
    reg driven_x_seen;

    localparam [31:0] PHASE_MIXED        = 32'h4750_0001;
    localparam [31:0] PHASE_SWITCH_PREP  = 32'h4750_0002;
    localparam [31:0] PHASE_SWITCHED     = 32'h4750_0003;
    localparam [31:0] PHASE_RISE_IRQ     = 32'h4750_0004;
    localparam [31:0] PHASE_FALL_IRQ     = 32'h4750_0005;
    localparam [31:0] PHASE_RELEASE      = 32'h4750_0006;
    localparam [31:0] PASS_SIGNATURE     = 32'h4750_CAFE;

    rv32i_chip_top_bootrom_spiflash_cio250 #(
        .FLASH_CLK_DIV(16'd1),
        .BOOT_TIMEOUT_CYCLES(32'd150_000)
    ) dut (
        .clk_pad(clk),
        .rst_n_pad(rst_n),
        .spi_flash_sclk_pad(spi_sclk),
        .spi_flash_mosi_pad(spi_mosi),
        .spi_flash_miso_pad(spi_miso),
        .spi_flash_cs_n_pad(spi_flash_cs_n),
        .spi_peripheral_cs_n_pad(spi_peripheral_cs_n),
        .gpio_pad(gpio_pad),
        .uart0_rx_pad(uart0_rx),
        .uart0_tx_pad(uart0_tx),
        .uart1_rx_pad(uart1_rx),
        .uart1_tx_pad(uart1_tx),
        .boot_ok_pad(boot_ok),
        .boot_error_pad(boot_error)
    );

    genvar gpio_i;
    generate
        for (gpio_i = 0; gpio_i < 32; gpio_i = gpio_i + 1) begin : g_external_gpio_driver
            assign gpio_pad[gpio_i] = gpio_ext_oe[gpio_i] ?
                                      gpio_ext_value[gpio_i] : 1'bz;
        end
    endgenerate

    assign gpio_out = dut.soc_gpio_out;
    assign gpio_oe = dut.soc_gpio_oe;
    assign gpio_drive_enable = dut.gpio_drive_enable;

    spi_flash_model #(
        .ADDR_WIDTH(16),
        .INIT_VALUE(8'hFF)
    ) flash (
        .spi_sclk(spi_sclk),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .spi_cs_n(spi_flash_cs_n)
    );

    `include "spi_image_gpio_bidirectional_irq.vh"

    initial begin
        clk = 1'b0;
        forever #20 clk = ~clk; // 25 MHz
    end

    task check_condition;
        input [383:0] name;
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
        input [383:0] name;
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

    // Count architecturally accepted external interrupts.
    always @(posedge clk) begin
        if (!rst_n || dut.soc_i.cpu_rst_dbg)
            external_irq_count <= 0;
        else if (dut.soc_i.core.external_irq_taken_MW)
            external_irq_count <= external_irq_count + 1;
    end

    // Detect illegal simultaneous external/DUT driving and active driven X.
    always @(posedge clk) begin
        if (!rst_n) begin
            contention_seen <= 1'b0;
            driven_x_seen <= 1'b0;
        end else begin
            for (monitor_i = 0; monitor_i < 32; monitor_i = monitor_i + 1) begin
                if (gpio_ext_oe[monitor_i] && gpio_drive_enable[monitor_i])
                    contention_seen <= 1'b1;
                if ((gpio_ext_oe[monitor_i] || gpio_drive_enable[monitor_i]) &&
                    (gpio_pad[monitor_i] === 1'bx))
                    driven_x_seen <= 1'b1;
            end
        end
    end

    initial begin
        pass_count = 0;
        fail_count = 0;
        cycles = 0;
        external_irq_count = 0;
        contention_seen = 1'b0;
        driven_x_seen = 1'b0;
        rst_n = 1'b0;
        uart0_rx = 1'b1;
        uart1_rx = 1'b1;
        gpio_ext_value = 32'd0;
        gpio_ext_oe = 32'd0;

        wait (flash_image_loaded === 1'b1);
        repeat (8) @(posedge clk);
        check32("GPIO drive enable is zero during external reset",
                gpio_drive_enable, 32'd0);
        check_condition("all undriven GPIO pads are high-impedance in reset",
                        gpio_pad === {32{1'bz}});
        check_condition("boot status pins are low during reset",
                        (boot_ok === 1'b0) && (boot_error === 1'b0));

        rst_n = 1'b1;
        while (!boot_ok && !boot_error && (cycles < 180_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        check_condition("SPI boot OK pin asserted", boot_ok === 1'b1);
        check_condition("SPI boot error pin remained low", boot_error === 1'b0);
        check32("GPIO test boot payload word count",
                {19'd0, dut.soc_i.loader_words_loaded}, FLASH_IMAGE_WORDS);

        // Phase 1: DUT drives lower 16 while TB drives upper 16.
        wait (dut.soc_i.debug_out === PHASE_MIXED);
        @(negedge clk);
        gpio_ext_value = 32'h5A5A_0000;
        gpio_ext_oe = 32'hFFFF_0000;
        repeat (12) @(posedge clk);
        check32("mixed-direction GPIO output-enable mask",
                gpio_oe, 32'h0000_FFFF);
        check32("mixed-direction physical pad value",
                gpio_pad, 32'h5A5A_A55A);
        check32("mixed-direction synchronized GPIO input readback",
                dut.soc_i.apb_subsystem_i.gpio_i.gpio_sync2,
                32'h5A5A_A55A);

        // Firmware announces release before reversing directions.
        wait (dut.soc_i.debug_out === PHASE_SWITCH_PREP);
        @(negedge clk);
        gpio_ext_oe = 32'd0;

        wait (dut.soc_i.debug_out === PHASE_SWITCHED);
        @(negedge clk);
        gpio_ext_value = 32'h0000_0002; // GPIO1=1, GPIO0=0
        gpio_ext_oe = 32'h7FFF_FFFF;    // GPIO31 is DUT output
        repeat (12) @(posedge clk);
        check32("reversed-direction GPIO output-enable mask",
                gpio_oe, 32'h8000_0000);
        check32("reversed-direction physical pad value",
                gpio_pad, 32'h8000_0002);
        check32("reversed-direction synchronized GPIO input readback",
                dut.soc_i.apb_subsystem_i.gpio_i.gpio_sync2,
                32'h8000_0002);

        // Rising edge on GPIO0.
        wait (dut.soc_i.debug_out === PHASE_RISE_IRQ);
        @(negedge clk);
        gpio_ext_value[0] = 1'b1;
        wait (dut.soc_i.debug_out === PHASE_FALL_IRQ);
        check_condition("GPIO rising edge produced one external interrupt",
                        external_irq_count == 1);

        // Falling edge on GPIO1.
        @(negedge clk);
        gpio_ext_value[1] = 1'b0;
        wait (dut.soc_i.debug_out === PHASE_RELEASE);
        check_condition("GPIO falling edge produced second external interrupt",
                        external_irq_count == 2);
        check32("GPIO sticky interrupt status was cleared by firmware",
                dut.soc_i.apb_subsystem_i.gpio_i.irq_status_reg, 32'd0);

        // Release every external driver before firmware makes all pads outputs.
        @(negedge clk);
        gpio_ext_oe = 32'd0;

        cycles = 0;
        while ((dut.soc_i.debug_out !== PASS_SIGNATURE) &&
               (cycles < 80_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
            if ((dut.soc_i.debug_out[31:16] === 16'h4750) &&
                (dut.soc_i.debug_out[15:12] === 4'hE)) begin
                $display("[FAIL] GPIO firmware failure code=%08x pc=%08x",
                         dut.soc_i.debug_out, dut.soc_i.pc_debug);
                fail_count = fail_count + 1;
                cycles = 80_000;
            end
        end

        check32("GPIO firmware pass signature",
                dut.soc_i.debug_out, PASS_SIGNATURE);
        check32("all-output GPIO OE mask", gpio_oe, 32'hFFFF_FFFF);
        check32("all-output physical GPIO pad value",
                gpio_pad, 32'hC3C3_5A5A);
        check_condition("no external/DUT pad contention occurred",
                        contention_seen === 1'b0);
        check_condition("no actively driven GPIO pad became X",
                        driven_x_seen === 1'b0);
        check_condition("CPU remains released after GPIO test",
                        dut.soc_i.cpu_rst_dbg === 1'b0);

        if (fail_count == 0)
            $display("[PASS] TB_SOC_GPIO_BIDIRECTIONAL_IRQ pass=%0d",
                     pass_count);
        else
            $display("[FAIL] TB_SOC_GPIO_BIDIRECTIONAL_IRQ pass=%0d fail=%0d",
                     pass_count, fail_count);
        #100;
        $finish;
    end

    initial begin
        #25_000_000;
        $display("[FAIL] TB_SOC_GPIO_BIDIRECTIONAL_IRQ global timeout");
        $finish;
    end
endmodule
