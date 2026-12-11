`timescale 1ns/1fs

// ============================================================================
// Compact full-chip demonstration:
//   x1=5 and x2=4 are loaded first.
//   GPIO0, UART0 and SPI become real peripheral interrupt sources.
//   All three reach the existing PLIC while machine interrupts are masked.
//   After MIE is enabled, the core services external IRQs before the ADD retires.
//   PLIC priority registers are NOT rewritten; reset priority is 1 for all
//   sources, so the existing lower-ID tie-break gives GPIO(1), UART0(3), SPI(5).
//   After three MRET returns, ADD executes once and GPIO_OUT becomes 9.
//
// No force/release/deposit is used. CLINT is not programmed or modified.
// ============================================================================
module tb_soc_irq_before_add;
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

    integer pass_count;
    integer fail_count;
    integer cycles;
    integer external_irq_count;
    integer claim_count;
    integer complete_count;
    integer mret_count;
    integer add_write_count;
    integer i;

    reg [2:0] claim_sequence [0:2];
    reg [31:0] resume_pc_sequence [0:2];
    reg gpio_edge_injected;
    reg all_three_pending_before_mie;
    reg operand_corruption_seen;
    reg add_retired_too_early;
    reg clint_activity_seen;
    reg done_loop_seen;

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

    // The board/testbench drives only GPIO0 to create a real rising edge.
    // The DUT leaves GPIO direction disabled in this compact firmware, so
    // there is no pad contention.
    genvar gpio_i;
    generate
        for (gpio_i = 0; gpio_i < 32; gpio_i = gpio_i + 1) begin : g_gpio_ext
            assign gpio_pad[gpio_i] = gpio_ext_oe[gpio_i] ?
                                      gpio_ext_value[gpio_i] : 1'bz;
        end
    endgenerate

    assign gpio_out = dut.soc_gpio_out;
    assign gpio_oe  = dut.soc_gpio_oe;

    spi_flash_model #(
        .ADDR_WIDTH(16),
        .INIT_VALUE(8'hFF)
    ) flash (
        .spi_sclk(spi_sclk),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .spi_cs_n(spi_flash_cs_n)
    );

    `include "spi_image_irq_before_add.vh"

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

    // ------------------------------------------------------------------------
    // Architectural/PLIC monitors used only for checking and waveform clarity.
    // They never drive or overwrite DUT state.
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n || dut.soc_i.cpu_rst_dbg) begin
            external_irq_count       <= 0;
            claim_count              <= 0;
            complete_count           <= 0;
            mret_count               <= 0;
            add_write_count          <= 0;
            all_three_pending_before_mie <= 1'b0;
            operand_corruption_seen  <= 1'b0;
            add_retired_too_early    <= 1'b0;
            clint_activity_seen      <= 1'b0;
            done_loop_seen            <= 1'b0;
        end else begin
            // Prove GPIO/UART0/SPI were simultaneously latched in the PLIC
            // before global machine interrupt enable became active.
            if (((dut.soc_i.apb_subsystem_i.plic_i.pending_reg & 32'h0000_002A)
                    == 32'h0000_002A) &&
                (dut.soc_i.core.csr_reg_i.csr_mem[0][3] == 1'b0)) begin
                all_three_pending_before_mie <= 1'b1;
            end

            if (dut.soc_i.pc_debug == IRQ_DEMO_DONE_PC)
                done_loop_seen <= 1'b1;

            // CLINT is intentionally not part of this test.
            if (dut.soc_i.software_irq_internal ||
                dut.soc_i.clint_timer_irq_internal)
                clint_activity_seen <= 1'b1;

            // Core accepts only machine-external interrupts in this demo.
            if (dut.soc_i.core.external_irq_taken_MW) begin
                if (external_irq_count < 3)
                    resume_pc_sequence[external_irq_count] <=
                        dut.soc_i.core.csr_trap_pc;

                // The operands must remain untouched across every interrupt.
                if ((dut.soc_i.core.reg_file_i.reg_mem[1] !== 32'd5) ||
                    (dut.soc_i.core.reg_file_i.reg_mem[2] !== 32'd4))
                    operand_corruption_seen <= 1'b1;

                external_irq_count <= external_irq_count + 1;
            end

            // Capture the PLIC source ID at the actual claim read.
            if (dut.soc_i.apb_subsystem_i.plic_i.claim_read &&
                (dut.soc_i.apb_subsystem_i.plic_i.claim_irq_id != 3'd0)) begin
                if (claim_count < 3)
                    claim_sequence[claim_count] <=
                        dut.soc_i.apb_subsystem_i.plic_i.claim_irq_id;
                claim_count <= claim_count + 1;
            end

            if (dut.soc_i.apb_subsystem_i.plic_i.complete_write)
                complete_count <= complete_count + 1;

            if (dut.soc_i.core.is_mret_MW)
                mret_count <= mret_count + 1;

            // x3 must not receive the ADD result until all three IRQs have
            // been accepted. This is the key proof for the waveform demo.
            if (dut.soc_i.rf_we && (dut.soc_i.rf_waddr == 5'd3)) begin
                if (dut.soc_i.rf_wdata == 32'd9)
                    add_write_count <= add_write_count + 1;
                if (external_irq_count < 3)
                    add_retired_too_early <= 1'b1;
            end
        end
    end

    // Generate the one real asynchronous external input event used by GPIO.
    // UART0 and SPI generate their own real peripheral IRQs from firmware.
    initial begin : gpio_irq_stimulus
        gpio_edge_injected = 1'b0;
        wait (flash_image_loaded === 1'b1);
        wait (rst_n === 1'b1);
        wait (dut.soc_i.cpu_rst_dbg === 1'b0);
        wait ((dut.soc_i.apb_subsystem_i.gpio_i.irq_enable_reg[0] === 1'b1) &&
              (dut.soc_i.apb_subsystem_i.gpio_i.irq_rise_enable_reg[0] === 1'b1));
        @(negedge clk);
        gpio_ext_value[0] = 1'b1;
        gpio_edge_injected = 1'b1;
    end

    initial begin
        pass_count = 0;
        fail_count = 0;
        cycles = 0;
        external_irq_count = 0;
        claim_count = 0;
        complete_count = 0;
        mret_count = 0;
        add_write_count = 0;
        all_three_pending_before_mie = 1'b0;
        operand_corruption_seen = 1'b0;
        add_retired_too_early = 1'b0;
        clint_activity_seen = 1'b0;
        done_loop_seen = 1'b0;
        gpio_edge_injected = 1'b0;

        for (i = 0; i < 3; i = i + 1) begin
            claim_sequence[i] = 3'd0;
            resume_pc_sequence[i] = 32'd0;
        end

        rst_n = 1'b0;
        uart0_rx = 1'b1;
        uart1_rx = 1'b1;
        gpio_ext_value = 32'd0;
        gpio_ext_oe = 32'h0000_0001; // only external GPIO0 is driven

        wait (flash_image_loaded === 1'b1);
        repeat (8) @(posedge clk);
        rst_n = 1'b1;

        while (!boot_ok && !boot_error && (cycles < 180_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        check_condition("SPI boot completed", boot_ok === 1'b1);
        check_condition("SPI boot had no header/CRC error", boot_error === 1'b0);
        check32("compact payload word count",
                {19'd0, dut.soc_i.loader_words_loaded}, FLASH_IMAGE_WORDS);

        // Wait until ADD result has been written to GPIO_OUT.
        cycles = 0;
        while ((gpio_out !== 32'd9) && (cycles < 120_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        repeat (12) @(posedge clk);

        check_condition("GPIO0 rising edge was injected", gpio_edge_injected);
        check_condition("GPIO remained input/no DUT pad contention", gpio_oe == 32'd0);
        check_condition("GPIO UART0 SPI were all pending before MIE",
                        all_three_pending_before_mie);

        check_condition("exactly three machine external IRQs accepted",
                        external_irq_count == 3);
        check_condition("exactly three PLIC claims", claim_count == 3);
        check_condition("exactly three PLIC completions", complete_count == 3);
        check_condition("exactly three MRET instructions", mret_count == 3);

        check_condition("PLIC claim 1 = GPIO source ID1",
                        claim_sequence[0] == 3'd1);
        check_condition("PLIC claim 2 = UART0 source ID3",
                        claim_sequence[1] == 3'd3);
        check_condition("PLIC claim 3 = SPI source ID5",
                        claim_sequence[2] == 3'd5);

        check32("IRQ1 mepc/resume is ADD instruction",
                resume_pc_sequence[0], IRQ_DEMO_ADD_PC);
        check32("IRQ2 mepc/resume is same ADD instruction",
                resume_pc_sequence[1], IRQ_DEMO_ADD_PC);
        check32("IRQ3 mepc/resume is same ADD instruction",
                resume_pc_sequence[2], IRQ_DEMO_ADD_PC);

        check_condition("x1=5 and x2=4 survived every interrupt",
                        !operand_corruption_seen);
        check_condition("ADD did not retire before all three IRQs",
                        !add_retired_too_early);
        check_condition("ADD wrote x3 exactly once", add_write_count == 1);

        check32("final x1 operand",
                dut.soc_i.core.reg_file_i.reg_mem[1], 32'd5);
        check32("final x2 operand",
                dut.soc_i.core.reg_file_i.reg_mem[2], 32'd4);
        check32("final x3 = 5 + 4",
                dut.soc_i.core.reg_file_i.reg_mem[3], 32'd9);
        check32("GPIO_OUT contains ALU result 9", gpio_out, 32'd9);

        check32("last mcause = machine external interrupt",
                dut.soc_i.core.csr_reg_i.csr_mem[4], 32'h8000_000B);
        check32("last mepc points to ADD",
                dut.soc_i.core.csr_reg_i.csr_mem[3], IRQ_DEMO_ADD_PC);

        check32("PLIC pending empty after service",
                dut.soc_i.apb_subsystem_i.plic_i.pending_reg, 32'd0);
        check32("PLIC in-service empty after completion",
                dut.soc_i.apb_subsystem_i.plic_i.in_service_reg, 32'd0);

        // Prove this demo used the existing reset priorities instead of
        // rewriting the PLIC priority registers.
        check32("GPIO PLIC priority stayed at reset value 1",
                dut.soc_i.apb_subsystem_i.plic_i.priority1_reg, 32'd1);
        check32("UART0 PLIC priority stayed at reset value 1",
                dut.soc_i.apb_subsystem_i.plic_i.priority3_reg, 32'd1);
        check32("SPI PLIC priority stayed at reset value 1",
                dut.soc_i.apb_subsystem_i.plic_i.priority5_reg, 32'd1);

        check_condition("CLINT software/timer IRQs stayed inactive",
                        !clint_activity_seen);
        check_condition("CPU remains released after demo",
                        dut.soc_i.cpu_rst_dbg === 1'b0);
        check_condition("CPU reached the final loop", done_loop_seen);

        if (fail_count == 0)
            $display("[PASS] TB_SOC_IRQ_BEFORE_ADD pass=%0d", pass_count);
        else
            $display("[FAIL] TB_SOC_IRQ_BEFORE_ADD pass=%0d fail=%0d",
                     pass_count, fail_count);

        #100;
        $finish;
    end

    initial begin
        #25_000_000;
        $display("[FAIL] TB_SOC_IRQ_BEFORE_ADD global timeout");
        $finish;
    end
endmodule
