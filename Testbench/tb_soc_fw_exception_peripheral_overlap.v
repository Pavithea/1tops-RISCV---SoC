`timescale 1ns/1fs

// Full-chip exception and peripheral-overlap test. Firmware verifies precise
// mcause/mtval/mepc behavior for nine exception corners, then starts UART0,
// UART1 and runtime SPI together and checks PLIC priority/claim/completion.
module tb_soc_fw_exception_peripheral_overlap;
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
    integer exception_count;
    integer external_irq_count;
    integer peripheral_select_count;
    integer i;
    reg [31:0] exception_cause [0:11];
    reg [31:0] exception_value [0:11];
    reg simultaneous_cs_seen;
    reg flash_selected_after_boot;

    localparam [31:0] PASS_SIGNATURE = 32'hC0DE_CAFE;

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

    `include "spi_image_exception_peripheral.vh"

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

    // Capture the core's precise synchronous-exception classification before
    // the trap handler modifies CSRs. Interrupts are counted separately.
    always @(posedge clk) begin
        if (!rst_n || dut.soc_i.cpu_rst_dbg) begin
            exception_count <= 0;
            external_irq_count <= 0;
        end else begin
            if (dut.soc_i.core.exception_redirect_MW) begin
                if (exception_count < 12) begin
                    exception_cause[exception_count] <=
                        dut.soc_i.core.exception_cause_MW;
                    exception_value[exception_count] <=
                        dut.soc_i.core.exception_value_MW;
                end
                exception_count <= exception_count + 1;
            end
            if (dut.soc_i.core.external_irq_taken_MW)
                external_irq_count <= external_irq_count + 1;
        end
    end

    initial begin
        pass_count = 0;
        fail_count = 0;
        cycles = 0;
        exception_count = 0;
        external_irq_count = 0;
        peripheral_select_count = 0;
        simultaneous_cs_seen = 1'b0;
        flash_selected_after_boot = 1'b0;
        rst_n = 1'b0;
        gpio_in = 32'd0;
        gpio_tb_oe = 32'd0;
        uart0_rx = 1'b1;
        uart1_rx = 1'b1;
        for (i = 0; i < 12; i = i + 1) begin
            exception_cause[i] = 32'hFFFF_FFFF;
            exception_value[i] = 32'hFFFF_FFFF;
        end

        wait (flash_image_loaded === 1'b1);
        repeat (8) @(posedge clk);
        rst_n = 1'b1;

        while (!boot_ok && !boot_error &&
               (cycles < 180_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        check_condition("exception/peripheral image boot completed",
                        boot_ok === 1'b1);
        check_condition("exception/peripheral image CRC/header accepted",
                        boot_error === 1'b0);
        check32("exception/peripheral image word count",
                {19'd0, dut.soc_i.loader_words_loaded}, FLASH_IMAGE_WORDS);

        cycles = 0;
        while ((dut.soc_i.debug_out !== PASS_SIGNATURE) &&
               (cycles < 450_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
            if ((dut.soc_i.debug_out !== 32'd0) &&
                (dut.soc_i.debug_out !== PASS_SIGNATURE)) begin
                $display("[FAIL] Firmware failure code=%08x pc=%08x inst=%08x",
                         dut.soc_i.debug_out,
                         dut.soc_i.pc_debug,
                         dut.soc_i.inst_debug);
                fail_count = fail_count + 1;
                cycles = 450_000;
            end
        end

        check32("exception/peripheral pass signature",
                dut.soc_i.debug_out, PASS_SIGNATURE);
        check_condition("exactly nine synchronous exceptions observed",
                        exception_count == 9);

        check32("exception 1 cause: load-address-misaligned",
                exception_cause[0], 32'd4);
        check32("exception 1 mtval", exception_value[0], 32'h0002_0001);
        check32("exception 2 cause: store-address-misaligned",
                exception_cause[1], 32'd6);
        check32("exception 2 mtval", exception_value[1], 32'h0002_0002);
        check32("exception 3 cause: load-access-fault",
                exception_cause[2], 32'd5);
        check32("exception 3 mtval", exception_value[2], 32'h3000_0000);
        check32("exception 4 cause: store-access-fault",
                exception_cause[3], 32'd7);
        check32("exception 4 mtval", exception_value[3], 32'h0000_0000);
        check32("exception 5 cause: illegal instruction",
                exception_cause[4], 32'd2);
        check32("exception 5 mtval", exception_value[4], 32'hFFFF_FFFF);
        check32("exception 6 cause: read-only CSR write",
                exception_cause[5], 32'd2);
        check32("exception 6 mtval", exception_value[5], 32'hF113_1073);
        check32("exception 7 cause: unsupported FENCE.I",
                exception_cause[6], 32'd2);
        check32("exception 7 mtval", exception_value[6], 32'h0000_100F);
        check32("exception 8 cause: instruction-address-misaligned",
                exception_cause[7], 32'd0);
        check32("exception 8 mtval", exception_value[7], 32'h0001_0002);
        check32("exception 9 cause: instruction-access-fault",
                exception_cause[8], 32'd1);
        check32("exception 9 mtval", exception_value[8], 32'h3000_0000);

        check_condition("three overlapping peripheral IRQs accepted",
                        external_irq_count == 3);
        check_condition("runtime SPI peripheral was selected",
                        peripheral_select_count > 0);
        check_condition("boot flash not reselected after handover",
                        flash_selected_after_boot === 1'b0);
        check_condition("flash and peripheral CS never overlap",
                        simultaneous_cs_seen === 1'b0);
        check32("firmware-programmed GPIO output", gpio_out, 32'hA5A5_5A5A);
        check32("firmware-programmed GPIO OE", gpio_oe, 32'hFFFF_FFFF);
        check32("physical bidirectional GPIO pad output",
                gpio_pad, 32'hA5A5_5A5A);
        check_condition("UART loopback leaves external TX pins idle-high",
                        (uart0_tx === 1'b1) && (uart1_tx === 1'b1));
        check_condition("CPU remains released after handled exceptions",
                        dut.soc_i.cpu_rst_dbg === 1'b0);

        if (fail_count == 0)
            $display("[PASS] TB_SOC_FW_EXCEPTION_PERIPHERAL_OVERLAP pass=%0d",
                     pass_count);
        else
            $display("[FAIL] TB_SOC_FW_EXCEPTION_PERIPHERAL_OVERLAP pass=%0d fail=%0d",
                     pass_count, fail_count);
        #100;
        $finish;
    end

    initial begin
        #30_000_000;
        $display("[FAIL] TB_SOC_FW_EXCEPTION_PERIPHERAL_OVERLAP global timeout");
        $finish;
    end
endmodule
