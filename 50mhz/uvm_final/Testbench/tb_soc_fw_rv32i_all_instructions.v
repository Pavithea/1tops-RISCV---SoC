`timescale 1ns/1fs

// Full-chip SPI-boot firmware test covering all 40 RV32I base instructions,
// six Zicsr forms, MRET, WFI-as-NOP, traps, load/store lane behavior, hazards,
// branch flushing, JAL/JALR link behavior, and firmware self-check signatures.
module tb_soc_fw_rv32i_all_instructions;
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
    integer flash_select_count;
    reg simultaneous_cs_seen;
    reg flash_selected_after_boot;
    reg [47:0] instruction_seen;
    reg [31:0] observed_inst;

    localparam [31:0] PASS_SIGNATURE = 32'hA11C_0DE1;
    localparam [47:0] REQUIRED_MASK  = 48'hFFFF_FFFF_FFFF;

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

    spi_flash_model #(
        .ADDR_WIDTH(16),
        .INIT_VALUE(8'hFF)
    ) flash (
        .spi_sclk(spi_sclk),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .spi_cs_n(spi_flash_cs_n)
    );

    `include "spi_image_rv32i_all_instr.vh"

    initial begin
        clk = 1'b0;
        forever #20 clk = ~clk; // 25 MHz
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

    always @(negedge spi_flash_cs_n) begin
        flash_select_count = flash_select_count + 1;
        if (dut.soc_i.loader_done)
            flash_selected_after_boot = 1'b1;
    end

    always @(*) begin
        if ((spi_flash_cs_n === 1'b0) &&
            (spi_peripheral_cs_n === 1'b0))
            simultaneous_cs_seen = 1'b1;
    end

    // Retire-stage instruction classification. The firmware itself checks the
    // architectural results; this monitor independently confirms that every
    // intended instruction class actually reached the core retirement stage.
    always @(posedge clk) begin
        if (!rst_n || dut.soc_i.cpu_rst_dbg) begin
            instruction_seen <= 48'd0;
        end else begin
            observed_inst = dut.soc_i.inst_debug;
            case (observed_inst[6:0])
                7'b0110111: instruction_seen[0]  <= 1'b1; // LUI
                7'b0010111: instruction_seen[1]  <= 1'b1; // AUIPC
                7'b1101111: instruction_seen[2]  <= 1'b1; // JAL
                7'b1100111: if (observed_inst[14:12] == 3'b000)
                                instruction_seen[3] <= 1'b1; // JALR
                7'b1100011: begin
                    case (observed_inst[14:12])
                        3'b000: instruction_seen[4] <= 1'b1; // BEQ
                        3'b001: instruction_seen[5] <= 1'b1; // BNE
                        3'b100: instruction_seen[6] <= 1'b1; // BLT
                        3'b101: instruction_seen[7] <= 1'b1; // BGE
                        3'b110: instruction_seen[8] <= 1'b1; // BLTU
                        3'b111: instruction_seen[9] <= 1'b1; // BGEU
                        default: begin end
                    endcase
                end
                7'b0000011: begin
                    case (observed_inst[14:12])
                        3'b000: instruction_seen[10] <= 1'b1; // LB
                        3'b001: instruction_seen[11] <= 1'b1; // LH
                        3'b010: instruction_seen[12] <= 1'b1; // LW
                        3'b100: instruction_seen[13] <= 1'b1; // LBU
                        3'b101: instruction_seen[14] <= 1'b1; // LHU
                        default: begin end
                    endcase
                end
                7'b0100011: begin
                    case (observed_inst[14:12])
                        3'b000: instruction_seen[15] <= 1'b1; // SB
                        3'b001: instruction_seen[16] <= 1'b1; // SH
                        3'b010: instruction_seen[17] <= 1'b1; // SW
                        default: begin end
                    endcase
                end
                7'b0010011: begin
                    case (observed_inst[14:12])
                        3'b000: instruction_seen[18] <= 1'b1; // ADDI
                        3'b010: instruction_seen[19] <= 1'b1; // SLTI
                        3'b011: instruction_seen[20] <= 1'b1; // SLTIU
                        3'b100: instruction_seen[21] <= 1'b1; // XORI
                        3'b110: instruction_seen[22] <= 1'b1; // ORI
                        3'b111: instruction_seen[23] <= 1'b1; // ANDI
                        3'b001: if (observed_inst[31:25] == 7'b0000000)
                                    instruction_seen[24] <= 1'b1; // SLLI
                        3'b101: begin
                            if (observed_inst[31:25] == 7'b0000000)
                                instruction_seen[25] <= 1'b1; // SRLI
                            if (observed_inst[31:25] == 7'b0100000)
                                instruction_seen[26] <= 1'b1; // SRAI
                        end
                        default: begin end
                    endcase
                end
                7'b0110011: begin
                    case (observed_inst[14:12])
                        3'b000: begin
                            if (observed_inst[31:25] == 7'b0000000)
                                instruction_seen[27] <= 1'b1; // ADD
                            if (observed_inst[31:25] == 7'b0100000)
                                instruction_seen[28] <= 1'b1; // SUB
                        end
                        3'b001: instruction_seen[29] <= 1'b1; // SLL
                        3'b010: instruction_seen[30] <= 1'b1; // SLT
                        3'b011: instruction_seen[31] <= 1'b1; // SLTU
                        3'b100: instruction_seen[32] <= 1'b1; // XOR
                        3'b101: begin
                            if (observed_inst[31:25] == 7'b0000000)
                                instruction_seen[33] <= 1'b1; // SRL
                            if (observed_inst[31:25] == 7'b0100000)
                                instruction_seen[34] <= 1'b1; // SRA
                        end
                        3'b110: instruction_seen[35] <= 1'b1; // OR
                        3'b111: instruction_seen[36] <= 1'b1; // AND
                        default: begin end
                    endcase
                end
                7'b0001111: if (observed_inst[14:12] == 3'b000)
                                instruction_seen[37] <= 1'b1; // FENCE
                7'b1110011: begin
                    case (observed_inst[14:12])
                        3'b000: begin
                            case (observed_inst[31:20])
                                12'h000: instruction_seen[38] <= 1'b1; // ECALL
                                12'h001: instruction_seen[39] <= 1'b1; // EBREAK
                                12'h302: instruction_seen[46] <= 1'b1; // MRET
                                12'h105: instruction_seen[47] <= 1'b1; // WFI
                                default: begin end
                            endcase
                        end
                        3'b001: instruction_seen[40] <= 1'b1; // CSRRW
                        3'b010: instruction_seen[41] <= 1'b1; // CSRRS
                        3'b011: instruction_seen[42] <= 1'b1; // CSRRC
                        3'b101: instruction_seen[43] <= 1'b1; // CSRRWI
                        3'b110: instruction_seen[44] <= 1'b1; // CSRRSI
                        3'b111: instruction_seen[45] <= 1'b1; // CSRRCI
                        default: begin end
                    endcase
                end
                default: begin end
            endcase
        end
    end

    initial begin
        pass_count = 0;
        fail_count = 0;
        cycles = 0;
        flash_select_count = 0;
        simultaneous_cs_seen = 1'b0;
        flash_selected_after_boot = 1'b0;
        instruction_seen = 48'd0;
        observed_inst = 32'd0;
        rst_n = 1'b0;
        gpio_in = 32'd0;
        gpio_tb_oe = 32'd0;
        uart0_rx = 1'b1;
        uart1_rx = 1'b1;

        wait (flash_image_loaded === 1'b1);
        repeat (8) @(posedge clk);
        check_condition("flash CS safe-high during external reset",
                        spi_flash_cs_n === 1'b1);
        check_condition("peripheral CS safe-high during external reset",
                        spi_peripheral_cs_n === 1'b1);
        check_condition("GPIO drivers disabled during external reset",
                        gpio_drive_enable === 32'd0);
        check_condition("undriven GPIO pads are high-impedance in reset",
                        gpio_pad === {32{1'bz}});
        check_condition("UART TX pins idle-high during external reset",
                        (uart0_tx === 1'b1) && (uart1_tx === 1'b1));
        rst_n = 1'b1;

        while (!boot_ok && !boot_error &&
               (cycles < 180_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        check_condition("SPI boot completed", boot_ok === 1'b1);
        check_condition("SPI boot CRC/header accepted",
                        boot_error === 1'b0);
        check32("boot payload word count",
                {19'd0, dut.soc_i.loader_words_loaded}, FLASH_IMAGE_WORDS);
        check_condition("CPU released after successful boot",
                        dut.soc_i.cpu_rst_dbg === 1'b0);

        cycles = 0;
        while ((dut.soc_i.debug_out !== PASS_SIGNATURE) &&
               (cycles < 250_000)) begin
            @(posedge clk);
            cycles = cycles + 1;
            if ((dut.soc_i.debug_out !== 32'd0) &&
                (dut.soc_i.debug_out !== PASS_SIGNATURE)) begin
                $display("[FAIL] Firmware failure code=%08x pc=%08x inst=%08x",
                         dut.soc_i.debug_out,
                         dut.soc_i.pc_debug,
                         dut.soc_i.inst_debug);
                fail_count = fail_count + 1;
                cycles = 250_000;
            end
        end

        check32("firmware all-instruction pass signature",
                dut.soc_i.debug_out, PASS_SIGNATURE);
        check_condition("all 40 RV32I + 6 CSR + MRET + WFI retired",
                        instruction_seen === REQUIRED_MASK);
        if (instruction_seen !== REQUIRED_MASK)
            $display("[INFO] missing instruction mask=%012x",
                     REQUIRED_MASK & ~instruction_seen);
        check_condition("flash selected for boot", flash_select_count > 0);
        check_condition("flash never reselected after boot",
                        flash_selected_after_boot === 1'b0);
        check_condition("flash/peripheral chip selects never overlap",
                        simultaneous_cs_seen === 1'b0);
        check_condition("runtime peripheral CS remains inactive in ISA test",
                        spi_peripheral_cs_n === 1'b1);

        if (fail_count == 0)
            $display("[PASS] TB_SOC_FW_RV32I_ALL_INSTRUCTIONS pass=%0d",
                     pass_count);
        else
            $display("[FAIL] TB_SOC_FW_RV32I_ALL_INSTRUCTIONS pass=%0d fail=%0d",
                     pass_count, fail_count);
        #100;
        $finish;
    end

    initial begin
        #20_000_000;
        $display("[FAIL] TB_SOC_FW_RV32I_ALL_INSTRUCTIONS global timeout");
        $finish;
    end
endmodule
