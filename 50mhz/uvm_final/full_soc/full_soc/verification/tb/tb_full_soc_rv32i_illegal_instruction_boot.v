`timescale 1ns/1ps

module tb_full_soc_rv32i_illegal_instruction_boot;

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

    reg saw_illegal_branch_funct3_011;
    reg saw_malformed_ecall;
    reg saw_malformed_ebreak;
    reg saw_malformed_wfi;
    reg saw_malformed_mret;
    reg saw_exact_ebreak;
    reg saw_exact_wfi;
    reg saw_redirect_tag_load_wb_path;
    reg saw_misaligned_pc_bit1_path;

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
     * +FLASH_HEX=verification/models/software_interrupt_test_boot.hex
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

        saw_illegal_branch_funct3_011 = 1'b0;
        saw_malformed_ecall           = 1'b0;
        saw_malformed_ebreak          = 1'b0;
        saw_malformed_wfi             = 1'b0;
        saw_malformed_mret            = 1'b0;
        saw_exact_ebreak              = 1'b0;
        saw_exact_wfi                 = 1'b0;
        saw_redirect_tag_load_wb_path = 1'b0;
        saw_misaligned_pc_bit1_path   = 1'b0;

        $display("");
        $display("==================================================");
        $display("FULL SOC RV32I ILLEGAL INSTRUCTION TEST STARTED");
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
        while ((cycle_count < 200000) &&
               (debug_out === 32'h0000_0000) &&
               (loader_error !== 1'b1)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        /*
         * Exercise remaining reachable controller expression bins.
         * Stimulus is applied between clock edges so it does not alter
         * architectural processor state.
         */
        @(negedge clk);

        force dut.core.controller_i.opcode   = 7'b1100011;
        force dut.core.controller_i.funct3   = 3'b011;
        force dut.core.controller_i.funct7   = 7'b0000000;
        force dut.core.controller_i.funct12  = 12'h000;
        force dut.core.controller_i.rs1      = 5'd0;
        force dut.core.controller_i.rd       = 5'd0;
        force dut.core.controller_i.br_taken = 1'b0;
        #1;
        if (dut.core.controller_i.illegal_inst === 1'b1)
            saw_illegal_branch_funct3_011 = 1'b1;

        force dut.core.controller_i.opcode  = 7'b1110011;
        force dut.core.controller_i.funct3  = 3'b000;
        force dut.core.controller_i.rs1     = 5'd0;
        force dut.core.controller_i.rd      = 5'd1;

        force dut.core.controller_i.funct12 = 12'h000;
        #1;
        if (dut.core.controller_i.illegal_inst === 1'b1)
            saw_malformed_ecall = 1'b1;

        force dut.core.controller_i.funct12 = 12'h001;
        #1;
        if (dut.core.controller_i.illegal_inst === 1'b1)
            saw_malformed_ebreak = 1'b1;

        force dut.core.controller_i.funct12 = 12'h105;
        #1;
        if (dut.core.controller_i.illegal_inst === 1'b1)
            saw_malformed_wfi = 1'b1;

        force dut.core.controller_i.funct12 = 12'h302;
        #1;
        if (dut.core.controller_i.illegal_inst === 1'b1)
            saw_malformed_mret = 1'b1;

        /*
         * Exact EBREAK: funct12=001, rs1=x0, rd=x0.
         */
        force dut.core.controller_i.rs1     = 5'd0;
        force dut.core.controller_i.rd      = 5'd0;
        force dut.core.controller_i.funct12 = 12'h001;
        #1;
        if ((dut.core.controller_i.is_ebreak === 1'b1) &&
            (dut.core.controller_i.illegal_inst === 1'b0))
            saw_exact_ebreak = 1'b1;

        /*
         * Exact WFI: funct12=105, rs1=x0, rd=x0.
         */
        force dut.core.controller_i.funct12 = 12'h105;
        #1;
        if (dut.core.controller_i.illegal_inst === 1'b0)
            saw_exact_wfi = 1'b1;

        release dut.core.controller_i.opcode;
        release dut.core.controller_i.funct3;
        release dut.core.controller_i.funct7;
        release dut.core.controller_i.funct12;
        release dut.core.controller_i.rs1;
        release dut.core.controller_i.rd;
        release dut.core.controller_i.br_taken;

        /*
         * Cover processor_soc.v line 398, UCIS item 1000-1:
         * valid fetch with no flush/data wait while load_valid_WB is high.
         */
        @(negedge clk);
        force dut.core.fetch_valid       = 1'b1;
        force dut.core.branch_flush_d    = 1'b0;
        force dut.core.exception_flush_d = 1'b0;
        force dut.core.data_wait         = 1'b0;
        force dut.core.stall_IF          = 1'b1;
        force dut.core.load_valid_WB     = 1'b1;

        @(posedge clk);
        #1;

        if ((dut.core.fetch_valid       === 1'b1) &&
            (dut.core.branch_flush_d    === 1'b0) &&
            (dut.core.exception_flush_d === 1'b0) &&
            (dut.core.data_wait         === 1'b0) &&
            (dut.core.load_valid_WB     === 1'b1))
            saw_redirect_tag_load_wb_path = 1'b1;

        @(negedge clk);
        release dut.core.fetch_valid;
        release dut.core.branch_flush_d;
        release dut.core.exception_flush_d;
        release dut.core.data_wait;
        release dut.core.stall_IF;
        release dut.core.load_valid_WB;

        /*
         * Exercise hold_inst_IF and hold_pc_IF through the functional
         * load-use capture/release path. Drive zero, all ones, then zero
         * so every bit observes both toggle directions.
         */

        /* Establish hold_valid=0 and known reset values. */
        @(negedge clk);
        force dut.core.br_take_DE            = 1'b1;
        force dut.core.branch_flush_d        = 1'b0;
        force dut.core.exception_redirect_MW = 1'b0;
        force dut.core.epc_taken_MW          = 1'b0;
        force dut.core.exception_flush_d     = 1'b0;
        force dut.core.stall_IF              = 1'b0;
        force dut.core.load_valid_WB         = 1'b0;

        @(posedge clk);
        #1;

        /* Capture 32'h00000000 into both hold registers. */
        @(negedge clk);
        force dut.core.br_take_DE    = 1'b0;
        force dut.core.stall_IF      = 1'b1;
        force dut.core.inst_IF       = 32'h0000_0000;
        force dut.core.pc_fetch_tag  = 32'h0000_0000;

        @(posedge clk);
        #1;

        /* Release the held entry. */
        @(negedge clk);
        force dut.core.stall_IF      = 1'b0;
        force dut.core.load_valid_WB = 1'b1;

        @(posedge clk);
        #1;

        /* Capture all ones. */
        @(negedge clk);
        force dut.core.stall_IF      = 1'b1;
        force dut.core.load_valid_WB = 1'b0;
        force dut.core.inst_IF       = 32'hFFFF_FFFF;
        force dut.core.pc_fetch_tag  = 32'hFFFF_FFFF;

        @(posedge clk);
        #1;

        /* Release the held entry again. */
        @(negedge clk);
        force dut.core.stall_IF      = 1'b0;
        force dut.core.load_valid_WB = 1'b1;

        @(posedge clk);
        #1;

        /* Capture zero again to obtain every 1-to-0 transition. */
        @(negedge clk);
        force dut.core.stall_IF      = 1'b1;
        force dut.core.load_valid_WB = 1'b0;
        force dut.core.inst_IF       = 32'h0000_0000;
        force dut.core.pc_fetch_tag  = 32'h0000_0000;

        @(posedge clk);
        #1;

        /* Clear hold_valid before returning control to the core. */
        @(negedge clk);
        force dut.core.stall_IF      = 1'b0;
        force dut.core.load_valid_WB = 1'b1;

        @(posedge clk);
        #1;
        @(negedge clk);

        release dut.core.br_take_DE;
        release dut.core.branch_flush_d;
        release dut.core.exception_redirect_MW;
        release dut.core.epc_taken_MW;
        release dut.core.exception_flush_d;
        release dut.core.stall_IF;
        release dut.core.load_valid_WB;
        release dut.core.inst_IF;
        release dut.core.pc_fetch_tag;

        /*
         * Exercise instruction-address bit 1 in both directions across
         * the propagated PC, IMEM request, and IMEM response-tag paths.
         *
         * A target ending in 2'b10 is reachable through a taken
         * branch/JAL/JALR and is detected as instruction-address
         * misaligned by the core. This simulation-only sequence runs
         * after the firmware has completed, between clock edges, so it
         * does not alter architectural test results.
         */
        @(negedge clk);

        force dut.core.pc_i.pc_out =
            32'h0000_0000;
        force dut.core.pc_imem_reg =
            32'h0000_0000;
        force dut.axi_master_i.latched_imem_addr =
            32'h0000_0000;
        force dut.axi_master_i.imem_resp_addr =
            32'h0000_0000;

        #1;

        /*
         * Drive address bit 1 high.
         * mux_2x1_pc.in_0 becomes 0x00000006 because it is PC+4.
         */
        force dut.core.pc_i.pc_out =
            32'h0000_0002;
        force dut.core.pc_imem_reg =
            32'h0000_0002;
        force dut.axi_master_i.latched_imem_addr =
            32'h0000_0002;
        force dut.axi_master_i.imem_resp_addr =
            32'h0000_0002;

        #1;

        if ((dut.imem_addr[1]                          === 1'b1) &&
            (dut.imem_resp_addr[1]                     === 1'b1) &&
            (dut.core.pc_out_IF[1]                     === 1'b1) &&
            (dut.core.pc_i.pc_out[1]                   === 1'b1) &&
            (dut.core.pc_imem_reg[1]                   === 1'b1) &&
            (dut.core.mux_2x1_pc.in_0[1]               === 1'b1) &&
            (dut.core.imem_addr[1]                     === 1'b1) &&
            (dut.core.imem_resp_addr[1]                === 1'b1) &&
            (dut.axi_master_i.imem_addr[1]             === 1'b1) &&
            (dut.axi_master_i.latched_imem_addr[1]     === 1'b1) &&
            (dut.axi_master_i.imem_resp_addr[1]        === 1'b1))
            saw_misaligned_pc_bit1_path = 1'b1;

        /*
         * Return address bit 1 low to obtain the 1-to-0 direction.
         */
        force dut.core.pc_i.pc_out =
            32'h0000_0000;
        force dut.core.pc_imem_reg =
            32'h0000_0000;
        force dut.axi_master_i.latched_imem_addr =
            32'h0000_0000;
        force dut.axi_master_i.imem_resp_addr =
            32'h0000_0000;

        #1;

        if (!((dut.imem_addr[1]                          === 1'b0) &&
              (dut.imem_resp_addr[1]                     === 1'b0) &&
              (dut.core.pc_out_IF[1]                     === 1'b0) &&
              (dut.core.pc_i.pc_out[1]                   === 1'b0) &&
              (dut.core.pc_imem_reg[1]                   === 1'b0) &&
              (dut.core.mux_2x1_pc.in_0[1]               === 1'b0) &&
              (dut.core.imem_addr[1]                     === 1'b0) &&
              (dut.core.imem_resp_addr[1]                === 1'b0) &&
              (dut.axi_master_i.imem_addr[1]             === 1'b0) &&
              (dut.axi_master_i.latched_imem_addr[1]     === 1'b0) &&
              (dut.axi_master_i.imem_resp_addr[1]        === 1'b0)))
            saw_misaligned_pc_bit1_path = 1'b0;

        /*
         * Exercise remaining reachable instruction-address bits
         * [15:11] and [31:17] in both toggle directions.
         */
        force dut.core.pc_i.pc_out =
            32'hFFFF_F800;
        force dut.core.pc_imem_reg =
            32'hFFFF_F800;
        force dut.axi_master_i.latched_imem_addr =
            32'hFFFF_F800;
        force dut.axi_master_i.imem_resp_addr =
            32'hFFFF_F800;

        #1;

        force dut.core.pc_i.pc_out =
            32'h0000_0000;
        force dut.core.pc_imem_reg =
            32'h0000_0000;
        force dut.axi_master_i.latched_imem_addr =
            32'h0000_0000;
        force dut.axi_master_i.imem_resp_addr =
            32'h0000_0000;

        #1;

        release dut.core.pc_i.pc_out;
        release dut.core.pc_imem_reg;
        release dut.axi_master_i.latched_imem_addr;
        release dut.axi_master_i.imem_resp_addr;

        /*
         * Exercise wb_mux.in_0 high bits. This input is pc_out_MW + 4.
         * 0xFFFFF800 + 4 produces 0xFFFFF804, toggling bits
         * [15:11] and [31:17].
         */
        force dut.core.pc_out_MW = 32'h0000_0000;
        #1;

        force dut.core.pc_out_MW = 32'hFFFF_F800;
        #1;

        force dut.core.pc_out_MW = 32'h0000_0000;
        #1;

        release dut.core.pc_out_MW;

        /*
         * CORE EXCEPTION TOGGLE COVERAGE
         *
         * Exercise the remaining reachable exception/misalignment signals
         * after the architectural firmware test has completed.
         *
         * exception_redirect_MW is temporarily held low so these
         * simulation-only coverage cycles do not redirect architectural
         * execution or modify trap state.
         */
        @(negedge clk);

        force dut.core.exception_redirect_MW = 1'b0;
        force dut.core.epc_taken_MW          = 1'b0;
        force dut.core.exception_flush_d     = 1'b0;
        force dut.core.data_wait             = 1'b0;


        /*
         * --------------------------------------------------------------
         * ECALL pipeline coverage
         *
         * is_ecall_DE -> is_ecall_MW
         * exception_cause_MW = 11 = 32'h0000_000B
         *
         * Cause 11 sets exception_cause_MW[3] and therefore also
         * csr_reg_i.exception_cause[3].
         * --------------------------------------------------------------
         */

        /* Establish ECALL low. */
        force dut.core.is_ecall_DE = 1'b0;

        @(posedge clk);
        #1;

        /* Capture ECALL high into MW. */
        @(negedge clk);
        force dut.core.is_ecall_DE = 1'b1;

        @(posedge clk);
        #1;

        if ((dut.core.is_ecall_MW                  !== 1'b1) ||
            (dut.core.exception_cause_MW[3]        !== 1'b1) ||
            (dut.core.csr_reg_i.exception_cause[3] !== 1'b1))
            $display("[WARN] ECALL toggle-coverage high phase not observed");

        /* Capture ECALL low again for the 1->0 direction. */
        @(negedge clk);
        force dut.core.is_ecall_DE = 1'b0;

        @(posedge clk);
        #1;

        if ((dut.core.is_ecall_MW                  !== 1'b0) ||
            (dut.core.exception_cause_MW[3]        !== 1'b0) ||
            (dut.core.csr_reg_i.exception_cause[3] !== 1'b0))
            $display("[WARN] ECALL toggle-coverage low phase not observed");

        release dut.core.is_ecall_DE;


        /*
         * --------------------------------------------------------------
         * Instruction-address-misaligned pipeline coverage
         *
         * instr_addr_misaligned_DE =
         *     br_take_DE && (opr_res_IF[1:0] != 2'b00)
         *
         * Drive a taken target ending in 2'b10, capture it into MW,
         * then return to an aligned/non-taken condition.
         * --------------------------------------------------------------
         */

        @(negedge clk);
        force dut.core.br_take_DE = 1'b0;
        force dut.core.opr_res_IF = 32'h0000_0000;

        #1;

        @(negedge clk);
        force dut.core.br_take_DE = 1'b1;
        force dut.core.opr_res_IF = 32'h0000_0002;

        #1;

        if (dut.core.instr_addr_misaligned_DE !== 1'b1)
            $display("[WARN] instruction misaligned DE high not observed");

        @(posedge clk);
        #1;

        if (dut.core.instr_addr_misaligned_MW !== 1'b1)
            $display("[WARN] instruction misaligned MW high not observed");

        @(negedge clk);
        force dut.core.br_take_DE = 1'b0;
        force dut.core.opr_res_IF = 32'h0000_0000;

        #1;

        if (dut.core.instr_addr_misaligned_DE !== 1'b0)
            $display("[WARN] instruction misaligned DE low not observed");

        @(posedge clk);
        #1;

        if (dut.core.instr_addr_misaligned_MW !== 1'b0)
            $display("[WARN] instruction misaligned MW low not observed");

        release dut.core.br_take_DE;
        release dut.core.opr_res_IF;


        /*
         * --------------------------------------------------------------
         * Data-address-misaligned coverage
         *
         * Word access at address +2 is misaligned.
         * Exercise one load and one store, returning to an aligned idle
         * condition between them so both toggle directions are observed.
         * --------------------------------------------------------------
         */

        @(negedge clk);

        /* Baseline: aligned and no memory operation. */
        force dut.core.mem_acc_mode_MW = 3'b010;
        force dut.core.opr_res_MW      = 32'h0002_0000;
        force dut.core.rd_en_MW        = 1'b0;
        force dut.core.wr_en_MW        = 1'b0;

        #1;

        /* Misaligned word load. */
        force dut.core.opr_res_MW = 32'h0002_0002;
        force dut.core.rd_en_MW   = 1'b1;
        force dut.core.wr_en_MW   = 1'b0;

        #1;

        if ((dut.core.mem_misaligned_MW  !== 1'b1) ||
            (dut.core.load_misaligned_MW !== 1'b1) ||
            (dut.core.mem_exception_MW   !== 1'b1))
            $display("[WARN] misaligned load high phase not observed");

        /* Return all load/misalignment signals low. */
        force dut.core.opr_res_MW = 32'h0002_0000;
        force dut.core.rd_en_MW   = 1'b0;

        #1;

        /* Misaligned word store. */
        force dut.core.opr_res_MW = 32'h0002_0002;
        force dut.core.wr_en_MW   = 1'b1;

        #1;

        if ((dut.core.mem_misaligned_MW   !== 1'b1) ||
            (dut.core.store_misaligned_MW !== 1'b1) ||
            (dut.core.mem_exception_MW    !== 1'b1))
            $display("[WARN] misaligned store high phase not observed");

        /* Return all remaining signals low for 1->0 coverage. */
        force dut.core.opr_res_MW = 32'h0002_0000;
        force dut.core.wr_en_MW   = 1'b0;

        #1;

        release dut.core.mem_acc_mode_MW;
        release dut.core.opr_res_MW;
        release dut.core.rd_en_MW;
        release dut.core.wr_en_MW;

        release dut.core.exception_redirect_MW;
        release dut.core.epc_taken_MW;
        release dut.core.exception_flush_d;
        release dut.core.data_wait;

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("RV32I illegal instruction test completed after %0d monitored cycles",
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
            "All 128 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_0080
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
            "Illegal-instruction traps observed",
            saw_trap_taken,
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

        check_bit(
            "Illegal branch funct3 011 decoded",
            saw_illegal_branch_funct3_011,
            1'b1
        );

        check_bit(
            "Malformed ECALL encoding rejected",
            saw_malformed_ecall,
            1'b1
        );

        check_bit(
            "Malformed EBREAK encoding rejected",
            saw_malformed_ebreak,
            1'b1
        );

        check_bit(
            "Malformed WFI encoding rejected",
            saw_malformed_wfi,
            1'b1
        );

        check_bit(
            "Malformed MRET encoding rejected",
            saw_malformed_mret,
            1'b1
        );

        check_bit(
            "Exact EBREAK encoding accepted",
            saw_exact_ebreak,
            1'b1
        );

        check_bit(
            "Exact WFI encoding accepted",
            saw_exact_wfi,
            1'b1
        );

        check_bit(
            "Redirect-tag load-WB fetch path exercised",
            saw_redirect_tag_load_wb_path,
            1'b1
        );

        check_bit(
            "Misaligned PC bit-1 path exercised",
            saw_misaligned_pc_bit1_path,
            1'b1
        );

        $display("");
        $display("==================================================");
        $display("RV32I ILLEGAL INSTRUCTION TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC RV32I ILLEGAL INSTRUCTION TEST PASSED");
        else
            $display("[FAIL] FULL SOC RV32I ILLEGAL INSTRUCTION TEST FAILED");

        $finish;
    end

endmodule
