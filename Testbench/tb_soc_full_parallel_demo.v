`timescale 1ns/1fs
//include "/home/user/Documents/1tops/RTL/rtl_filelist.f"
// MIP_SAMPLING_FIX_VERSION_2026_08_07

// ============================================================================
// Module : tb_soc_full_parallel_demo
// Purpose:
//   Single full-chip company-demonstration testbench showing, in one run:
//     * SPI-flash boot and handover to runtime SPI
//     * normal RV32I instruction execution (3 + 4 = 7 -> physical GPIO)
//     * common 32-bit bidirectional GPIO input/output operation
//     * UART0 and UART1 TX/RX activity in parallel
//     * runtime SPI transfer in parallel
//     * general APB timer interrupt
//     * GPIO/UART0/UART1/SPI/timer all pending together in the PLIC
//     * PLIC priority, claim, service, and completion
//     * CLINT software and machine-timer interrupts pending with PLIC external
//     * core interrupt priority and architectural causes 11 -> 3 -> 7
//
// PLIC source IDs used by this RTL:
//   1 GPIO, 2 general timer, 3 UART0, 4 UART1, 5 SPI
// Firmware programs priorities 5,4,3,2,1 respectively, so claim order is
//   1 -> 2 -> 3 -> 4 -> 5.
// ============================================================================
module tb_soc_full_parallel_demo;
    reg clk;
    reg rst_n;
    reg flash_image_loaded;

    reg [31:0] gpio_ext_value;
    reg [31:0] gpio_ext_oe;
    tri [31:0] gpio_pad;

    wire spi_sclk;
    wire spi_mosi;
    wire spi_miso;
    wire flash_miso;
    wire spi_flash_cs_n;
    wire spi_peripheral_cs_n;

    wire uart0_tx;
    wire uart1_tx;
    wire uart0_rx;
    wire uart1_rx;

    wire boot_ok;
    wire boot_error;

    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;
    wire [31:0] gpio_drive_enable;

    integer pass_count;
    integer fail_count;
    integer cycles;
    integer irq_count;
    integer claim_count;
    integer runtime_spi_select_count;
    integer runtime_spi_sclk_rise_count;
    integer synchronous_exception_count;
    integer monitor_i;

    reg [31:0] irq_cause_sequence [0:7];
    reg [2:0]  claim_sequence [0:7];

    reg [6:0] apb_access_seen;
    reg [31:0] gpio_read_capture;
    reg [7:0]  spi_rx_capture;
    reg [7:0]  uart0_rx_capture;
    reg [7:0]  uart1_rx_capture;
    reg gpio_read_seen;
    reg spi_rx_read_seen;
    reg uart0_rbr_read_seen;
    reg uart1_rbr_read_seen;

    reg uart0_tx_low_seen;
    reg uart1_tx_low_seen;
    reg all_five_plic_sources_high_seen;
    reg all_three_machine_classes_pending_seen;
    reg cpu_mip_all_three_pending_seen;
    reg all_five_plic_pending_seen;
    reg gpio_edge_injected;
    reg simultaneous_cs_seen;
    reg flash_selected_after_boot;
    reg gpio_contention_seen;
    reg driven_gpio_x_seen;

    localparam [31:0] PHASE_BOOT       = 32'hD3A0_0001;
    localparam [31:0] PHASE_PARALLEL   = 32'hD3A0_0002;
    localparam [31:0] PHASE_PENDING    = 32'hD3A0_0003;
    localparam [31:0] PHASE_IRQS_DONE  = 32'hD3A0_0004;
    localparam [31:0] PASS_SIGNATURE   = 32'hD3A0_CAFE;

    rv32i_chip_top_bootrom_spiflash_cio250 #(
        .FLASH_CLK_DIV(16'd1),
        .BOOT_TIMEOUT_CYCLES(32'd180_000)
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

    // External-board GPIO side. Firmware drives GPIO[7:0]; the testbench drives
    // GPIO[31:8], proving input and output activity on one common inout bus.
    genvar gpio_i;
    generate
        for (gpio_i = 0; gpio_i < 32; gpio_i = gpio_i + 1) begin : g_external_gpio
            assign gpio_pad[gpio_i] = gpio_ext_oe[gpio_i] ?
                                      gpio_ext_value[gpio_i] : 1'bz;
        end
    endgenerate

    assign gpio_out          = dut.soc_gpio_out;
    assign gpio_oe           = dut.soc_gpio_oe;
    assign gpio_drive_enable = dut.gpio_drive_enable;

    // UART board loopback keeps the physical TX waveforms visible while also
    // exercising each RX engine. RX interrupts are not enabled, so this does
    // not add extra PLIC claims.
    assign uart0_rx = uart0_tx;
    assign uart1_rx = uart1_tx;

    // Boot uses the flash model. After handover, runtime SPI MISO is a simple
    // mode-0 loopback of MOSI, so firmware can verify TX=A5 -> RX=A5.
    assign spi_miso = (spi_flash_cs_n === 1'b0) ? flash_miso :
                      ((spi_peripheral_cs_n === 1'b0) ? spi_mosi : 1'b1);

    spi_flash_model #(
        .ADDR_WIDTH(16),
        .INIT_VALUE(8'hFF)
    ) flash (
        .spi_sclk(spi_sclk),
        .spi_mosi(spi_mosi),
        .spi_miso(flash_miso),
        .spi_cs_n(spi_flash_cs_n)
    );

    `include "spi_image_full_parallel_demo.vh"

    initial begin
        clk = 1'b0;
        forever #20 clk = ~clk; // 25 MHz
    end

    task check_condition;
        input [511:0] name;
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
        input [511:0] name;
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

    // Runtime SPI activity counters (boot SCLK is excluded by peripheral CS).
    always @(negedge spi_peripheral_cs_n)
        runtime_spi_select_count = runtime_spi_select_count + 1;

    always @(posedge spi_sclk) begin
        if (spi_peripheral_cs_n === 1'b0)
            runtime_spi_sclk_rise_count = runtime_spi_sclk_rise_count + 1;
    end

    always @(negedge spi_flash_cs_n) begin
        if (dut.soc_i.loader_done)
            flash_selected_after_boot = 1'b1;
    end

    always @(*) begin
        if ((spi_flash_cs_n === 1'b0) &&
            (spi_peripheral_cs_n === 1'b0))
            simultaneous_cs_seen = 1'b1;
    end

    // Monitor the physical serial activity.
    always @(negedge uart0_tx)
        uart0_tx_low_seen = 1'b1;

    always @(negedge uart1_tx)
        uart1_tx_low_seen = 1'b1;

    // Capture accepted machine-interrupt causes. These are accepted traps,
    // not merely pending wires.
    always @(posedge clk) begin
        if (!rst_n || dut.soc_i.cpu_rst_dbg) begin
            irq_count <= 0;
            synchronous_exception_count <= 0;
        end else begin
            if (dut.soc_i.core.exception_redirect_MW)
                synchronous_exception_count <= synchronous_exception_count + 1;

            if (dut.soc_i.core.external_irq_taken_MW) begin
                if (irq_count < 8)
                    irq_cause_sequence[irq_count] <= 32'd11;
                irq_count <= irq_count + 1;
            end else if (dut.soc_i.core.software_irq_taken_MW) begin
                if (irq_count < 8)
                    irq_cause_sequence[irq_count] <= 32'd3;
                irq_count <= irq_count + 1;
            end else if (dut.soc_i.core.timer_irq_taken_MW) begin
                if (irq_count < 8)
                    irq_cause_sequence[irq_count] <= 32'd7;
                irq_count <= irq_count + 1;
            end
        end
    end

    // PLIC claim order is the peripheral-level interrupt identity.
    always @(posedge clk) begin
        if (!rst_n || dut.soc_i.cpu_rst_dbg) begin
            claim_count <= 0;
        end else if (dut.soc_i.apb_subsystem_i.plic_i.claim_read) begin
            if (claim_count < 8)
                claim_sequence[claim_count] <=
                    dut.soc_i.apb_subsystem_i.plic_i.claim_irq_id;
            claim_count <= claim_count + 1;
        end
    end

    // Observe the important simultaneous-pending conditions.
    always @(posedge clk) begin
        if (!rst_n) begin
            all_five_plic_sources_high_seen <= 1'b0;
            all_three_machine_classes_pending_seen <= 1'b0;
            cpu_mip_all_three_pending_seen <= 1'b0;
            all_five_plic_pending_seen <= 1'b0;
        end else begin
            if (dut.soc_i.apb_subsystem_i.gpio_irq_src &&
                dut.soc_i.apb_subsystem_i.timer_irq_src &&
                dut.soc_i.apb_subsystem_i.uart0_irq_src &&
                dut.soc_i.apb_subsystem_i.uart1_irq_src &&
                dut.soc_i.apb_subsystem_i.spi_irq_src)
                all_five_plic_sources_high_seen <= 1'b1;

            if (dut.soc_i.apb_subsystem_i.machine_external_irq &&
                dut.soc_i.apb_subsystem_i.software_irq &&
                dut.soc_i.apb_subsystem_i.clint_timer_irq)
                all_three_machine_classes_pending_seen <= 1'b1;

            // csr_reg receives the core's *_pending_safe signals. Those are
            // intentionally masked while data_wait/redirect is active. Latch
            // the architectural mip overlap when the core reaches a safe cycle
            // instead of sampling it on the APB DEBUG_OUT marker write itself.
            if ((dut.soc_i.core.csr_reg_i.mip_value & 32'h0000_0888) ===
                32'h0000_0888)
                cpu_mip_all_three_pending_seen <= 1'b1;

            if ((dut.soc_i.apb_subsystem_i.plic_i.pending_reg & 32'h3E) ===
                32'h0000_003E)
                all_five_plic_pending_seen <= 1'b1;
        end
    end

    // APB transaction monitor: proves the firmware really touched every
    // peripheral, and captures data returned by GPIO/SPI/UART reads.
    always @(posedge clk) begin
        if (!rst_n) begin
            apb_access_seen <= 7'd0;
            gpio_read_seen <= 1'b0;
            spi_rx_read_seen <= 1'b0;
            uart0_rbr_read_seen <= 1'b0;
            uart1_rbr_read_seen <= 1'b0;
            gpio_read_capture <= 32'd0;
            spi_rx_capture <= 8'd0;
            uart0_rx_capture <= 8'd0;
            uart1_rx_capture <= 8'd0;
        end else if (dut.soc_i.apb_subsystem_i.apb_psel &&
                     dut.soc_i.apb_subsystem_i.apb_penable) begin
            if ((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1000_0000) &&
                (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1000_1000))
                apb_access_seen[0] <= 1'b1; // general timer
            if ((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1000_1000) &&
                (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1000_2000))
                apb_access_seen[1] <= 1'b1; // GPIO
            if ((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1000_2000) &&
                (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1000_3000))
                apb_access_seen[2] <= 1'b1; // SPI
            if ((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1000_3000) &&
                (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1000_4000))
                apb_access_seen[3] <= 1'b1; // UART0
            if ((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1000_4000) &&
                (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1000_5000))
                apb_access_seen[4] <= 1'b1; // UART1
            if ((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1000_5000) &&
                (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1000_6000))
                apb_access_seen[5] <= 1'b1; // CLINT
            if (((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1000_6000) &&
                 (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1000_9000)) ||
                ((dut.soc_i.apb_subsystem_i.apb_paddr >= 32'h1020_6000) &&
                 (dut.soc_i.apb_subsystem_i.apb_paddr <  32'h1020_6008)))
                apb_access_seen[6] <= 1'b1; // PLIC low/context windows

            if (!dut.soc_i.apb_subsystem_i.apb_pwrite) begin
                if (dut.soc_i.apb_subsystem_i.apb_paddr == 32'h1000_1008) begin
                    gpio_read_capture <= dut.soc_i.apb_subsystem_i.apb_prdata;
                    gpio_read_seen <= 1'b1;
                end
                if (dut.soc_i.apb_subsystem_i.apb_paddr == 32'h1000_200C) begin
                    spi_rx_capture <= dut.soc_i.apb_subsystem_i.apb_prdata[7:0];
                    spi_rx_read_seen <= 1'b1;
                end
                if (dut.soc_i.apb_subsystem_i.apb_paddr == 32'h1000_3000) begin
                    uart0_rx_capture <= dut.soc_i.apb_subsystem_i.apb_prdata[7:0];
                    uart0_rbr_read_seen <= 1'b1;
                end
                if (dut.soc_i.apb_subsystem_i.apb_paddr == 32'h1000_4000) begin
                    uart1_rx_capture <= dut.soc_i.apb_subsystem_i.apb_prdata[7:0];
                    uart1_rbr_read_seen <= 1'b1;
                end
            end
        end
    end

    // Explicitly detect any illegal testbench/DUT contention or X on a driven
    // GPIO pin. This is especially important for the common inout package bus.
    always @(posedge clk) begin
        if (!rst_n) begin
            gpio_contention_seen <= 1'b0;
            driven_gpio_x_seen <= 1'b0;
        end else begin
            for (monitor_i = 0; monitor_i < 32; monitor_i = monitor_i + 1) begin
                if (gpio_ext_oe[monitor_i] && gpio_drive_enable[monitor_i])
                    gpio_contention_seen <= 1'b1;
                if ((gpio_ext_oe[monitor_i] || gpio_drive_enable[monitor_i]) &&
                    (gpio_pad[monitor_i] === 1'bx))
                    driven_gpio_x_seen <= 1'b1;
            end
        end
    end

    // External GPIO event. GPIO31 is already being driven low; firmware's
    // PHASE_PARALLEL marker means all other peripheral sources are armed.
    initial begin : gpio_irq_injector
        gpio_edge_injected = 1'b0;
        wait (flash_image_loaded === 1'b1);
        wait (dut.soc_i.debug_out === PHASE_PARALLEL);
        @(negedge clk);
        gpio_ext_value[31] = 1'b1;
        gpio_edge_injected = 1'b1;
    end

    initial begin
        pass_count = 0;
        fail_count = 0;
        cycles = 0;
        irq_count = 0;
        claim_count = 0;
        runtime_spi_select_count = 0;
        runtime_spi_sclk_rise_count = 0;
        synchronous_exception_count = 0;
        apb_access_seen = 7'd0;
        gpio_read_seen = 1'b0;
        spi_rx_read_seen = 1'b0;
        uart0_rbr_read_seen = 1'b0;
        uart1_rbr_read_seen = 1'b0;
        gpio_read_capture = 32'd0;
        spi_rx_capture = 8'd0;
        uart0_rx_capture = 8'd0;
        uart1_rx_capture = 8'd0;
        uart0_tx_low_seen = 1'b0;
        uart1_tx_low_seen = 1'b0;
        all_five_plic_sources_high_seen = 1'b0;
        all_three_machine_classes_pending_seen = 1'b0;
        all_five_plic_pending_seen = 1'b0;
        simultaneous_cs_seen = 1'b0;
        flash_selected_after_boot = 1'b0;
        gpio_contention_seen = 1'b0;
        driven_gpio_x_seen = 1'b0;
        rst_n = 1'b0;

        // GPIO[31:8] are externally driven inputs throughout the demo.
        // GPIO31 starts low and is later raised to generate the GPIO IRQ.
        gpio_ext_value = 32'h0000_0000;
        gpio_ext_oe    = 32'hFFFF_FF00;

        for (monitor_i = 0; monitor_i < 8; monitor_i = monitor_i + 1) begin
            irq_cause_sequence[monitor_i] = 32'hFFFF_FFFF;
            claim_sequence[monitor_i] = 3'd0;
        end

        wait (flash_image_loaded === 1'b1);
        repeat (8) @(posedge clk);
        check_condition("boot status pins low while external reset asserted",
                        (boot_ok === 1'b0) && (boot_error === 1'b0));
        check32("DUT GPIO drive enable zero during external reset",
                gpio_drive_enable, 32'd0);
        rst_n = 1'b1;

        while (!boot_ok && !boot_error && (cycles < 220_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        check_condition("full-parallel image boot completed", boot_ok === 1'b1);
        check_condition("full-parallel image CRC/header accepted",
                        boot_error === 1'b0);
        check32("full-parallel boot payload word count",
                {19'd0, dut.soc_i.loader_words_loaded}, FLASH_IMAGE_WORDS);

        // First visible CPU result: ADD 3+4 is driven to GPIO[7:0].
        wait (dut.soc_i.debug_out === PHASE_BOOT);
        repeat (6) @(posedge clk);
        check32("GPIO output register shows ADD result 3+4=7",
                gpio_out, 32'h0000_0007);
        check32("GPIO direction mixes 8 outputs with 24 inputs",
                gpio_oe, 32'h0000_00FF);
        check32("physical common GPIO bus before input edge",
                gpio_pad, 32'h0000_0007);

        // Firmware launches UART0/UART1/SPI/timer/CLINT in parallel, then TB
        // injects GPIO31. Firmware will not enable global MIE until all five
        // PLIC pending bits are simultaneously set.
        wait (dut.soc_i.debug_out === PHASE_PENDING);
        check_condition("GPIO31 edge was injected", gpio_edge_injected === 1'b1);
        check32("all five PLIC pending bits simultaneously set",
                dut.soc_i.apb_subsystem_i.plic_i.pending_reg & 32'h3E,
                32'h0000_003E);
        check_condition("raw software+timer+external IRQ sources all pending",
                        dut.soc_i.apb_subsystem_i.software_irq &&
                        dut.soc_i.apb_subsystem_i.clint_timer_irq &&
                        dut.soc_i.apb_subsystem_i.machine_external_irq);
        check_condition("global mstatus.MIE is still masked at pending marker",
                        dut.soc_i.core.csr_reg_i.csr_mem[0][3] === 1'b0);
        check32("mie enables MSIE+MTIE+MEIE",
                dut.soc_i.core.csr_reg_i.csr_mem[1] & 32'h0000_0888,
                32'h0000_0888);
        check32("mixed-direction physical GPIO after GPIO31 input edge",
                gpio_pad, 32'h8000_0007);

        // Wait for firmware self-check PASS or a D3A0Exxx failure signature.
        cycles = 0;
        while ((dut.soc_i.debug_out !== PASS_SIGNATURE) &&
               (cycles < 300_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
            if ((dut.soc_i.debug_out[31:16] === 16'hD3A0) &&
                (dut.soc_i.debug_out[15:12] === 4'hE)) begin
                $display("[FAIL] demo firmware failure code=%08x pc=%08x inst=%08x",
                         dut.soc_i.debug_out,
                         dut.soc_i.pc_debug,
                         dut.soc_i.inst_debug);
                fail_count = fail_count + 1;
                cycles = 300_000;
            end
        end

        check32("full-parallel firmware pass signature",
                dut.soc_i.debug_out, PASS_SIGNATURE);
        check_condition("all five peripheral IRQ source lines overlapped",
                        all_five_plic_sources_high_seen === 1'b1);
        check_condition("all five PLIC pending bits overlapped",
                        all_five_plic_pending_seen === 1'b1);
        check_condition("PLIC external + CLINT software + CLINT timer overlapped",
                        all_three_machine_classes_pending_seen === 1'b1);
        check_condition("CPU mip exposed MSIP+MTIP+MEIP together in a safe cycle",
                        cpu_mip_all_three_pending_seen === 1'b1);

        check_condition("exactly seven architectural interrupts accepted",
                        irq_count == 7);
        check_condition("interrupt cause 1 external mcause=11",
                        irq_cause_sequence[0] == 32'd11);
        check_condition("interrupt cause 2 external mcause=11",
                        irq_cause_sequence[1] == 32'd11);
        check_condition("interrupt cause 3 external mcause=11",
                        irq_cause_sequence[2] == 32'd11);
        check_condition("interrupt cause 4 external mcause=11",
                        irq_cause_sequence[3] == 32'd11);
        check_condition("interrupt cause 5 external mcause=11",
                        irq_cause_sequence[4] == 32'd11);
        check_condition("interrupt cause 6 software mcause=3",
                        irq_cause_sequence[5] == 32'd3);
        check_condition("interrupt cause 7 timer mcause=7",
                        irq_cause_sequence[6] == 32'd7);

        check_condition("exactly five PLIC claims occurred", claim_count == 5);
        check_condition("PLIC claim 1 = GPIO source ID 1",
                        claim_sequence[0] == 3'd1);
        check_condition("PLIC claim 2 = general timer source ID 2",
                        claim_sequence[1] == 3'd2);
        check_condition("PLIC claim 3 = UART0 source ID 3",
                        claim_sequence[2] == 3'd3);
        check_condition("PLIC claim 4 = UART1 source ID 4",
                        claim_sequence[3] == 3'd4);
        check_condition("PLIC claim 5 = SPI source ID 5",
                        claim_sequence[4] == 3'd5);

        check32("all seven APB peripherals were accessed",
                {25'd0, apb_access_seen}, 32'h0000_007F);
        check_condition("runtime SPI peripheral selected",
                        runtime_spi_select_count > 0);
        check_condition("runtime SPI generated at least eight SCLK rising edges",
                        runtime_spi_sclk_rise_count >= 8);
        check_condition("runtime SPI RX register was read",
                        spi_rx_read_seen === 1'b1);
        check_condition("runtime SPI mode-0 loopback returned A5",
                        spi_rx_capture == 8'hA5);

        check_condition("UART0 physical TX waveform became active",
                        uart0_tx_low_seen === 1'b1);
        check_condition("UART1 physical TX waveform became active",
                        uart1_tx_low_seen === 1'b1);
        check_condition("UART0 RBR was read by firmware",
                        uart0_rbr_read_seen === 1'b1);
        check_condition("UART1 RBR was read by firmware",
                        uart1_rbr_read_seen === 1'b1);
        check_condition("UART0 loopback received transmitted A",
                        uart0_rx_capture == 8'h41);
        check_condition("UART1 loopback received transmitted B",
                        uart1_rx_capture == 8'h42);

        check_condition("GPIO input register was read by firmware",
                        gpio_read_seen === 1'b1);
        check32("GPIO synchronized readback contains external bit31 and output 7",
                gpio_read_capture, 32'h8000_0007);
        check32("final physical common GPIO bus remains mixed input/output",
                gpio_pad, 32'h8000_0007);
        check_condition("no external/DUT GPIO contention occurred",
                        gpio_contention_seen === 1'b0);
        check_condition("no actively driven GPIO pin became X",
                        driven_gpio_x_seen === 1'b0);

        check_condition("no synchronous exception occurred in clean demo",
                        synchronous_exception_count == 0);
        check32("PLIC pending register drained after service",
                dut.soc_i.apb_subsystem_i.plic_i.pending_reg & 32'h3E,
                32'h0000_0000);
        check32("PLIC in-service register drained after completion",
                dut.soc_i.apb_subsystem_i.plic_i.in_service_reg & 32'h3E,
                32'h0000_0000);
        check_condition("GPIO interrupt source cleared",
                        dut.soc_i.apb_subsystem_i.gpio_irq_src === 1'b0);
        check_condition("general timer interrupt source cleared",
                        dut.soc_i.apb_subsystem_i.timer_irq_src === 1'b0);
        check_condition("UART0 interrupt source cleared",
                        dut.soc_i.apb_subsystem_i.uart0_irq_src === 1'b0);
        check_condition("UART1 interrupt source cleared",
                        dut.soc_i.apb_subsystem_i.uart1_irq_src === 1'b0);
        check_condition("SPI interrupt source cleared",
                        dut.soc_i.apb_subsystem_i.spi_irq_src === 1'b0);
        check_condition("CLINT software interrupt cleared",
                        dut.soc_i.apb_subsystem_i.software_irq === 1'b0);
        check_condition("CLINT timer interrupt cleared",
                        dut.soc_i.apb_subsystem_i.clint_timer_irq === 1'b0);

        check_condition("boot flash never reselected after handover",
                        flash_selected_after_boot === 1'b0);
        check_condition("flash and runtime SPI chip-selects never overlap",
                        simultaneous_cs_seen === 1'b0);
        check_condition("CPU remains released after full demo",
                        dut.soc_i.cpu_rst_dbg === 1'b0);

        if (fail_count == 0)
            $display("[PASS] TB_SOC_FULL_PARALLEL_DEMO pass=%0d", pass_count);
        else
            $display("[FAIL] TB_SOC_FULL_PARALLEL_DEMO pass=%0d fail=%0d",
                     pass_count, fail_count);
        #100;
        $finish;
    end

    initial begin
        #35_000_000;
        $display("[FAIL] TB_SOC_FULL_PARALLEL_DEMO global timeout");
        $finish;
    end
endmodule
