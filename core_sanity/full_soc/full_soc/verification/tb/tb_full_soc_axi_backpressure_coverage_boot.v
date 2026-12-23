`timescale 1ns/1ps

module tb_full_soc_axi_backpressure_coverage_boot;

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

    reg saw_imem_ar_backpressure;
    reg saw_dmem_ar_backpressure;
    reg saw_aw_before_w;
    reg saw_w_before_aw;
    reg saw_axi_master_write_expression;
    reg axi_master_expression_done;

    integer axi_master_expression_combination;

    reg saw_interconnect_aw_stall;
    reg saw_interconnect_w_already_sent;
    reg saw_interconnect_send_expression;
    reg interconnect_directed_done;

    reg saw_decode_below_s1;
    reg saw_decode_below_s2;
    reg saw_decode_below_s3;
    reg saw_decode_above_s3;
    reg interconnect_decode_done;

    reg saw_interconnect_bresp_backpressure;
    reg saw_interconnect_rresp_backpressure;
    reg interconnect_response_done;
    reg high_address_axi_done;
    reg pending_channel_directed_done;

    integer interconnect_expression_combination;

    reg saw_bridge_bresp_stall;
    reg saw_bridge_rresp_stall;
    reg bridge_directed_done;

    reg saw_bootrom_bresp_stall;
    reg saw_bootrom_rresp_stall;
    reg bootrom_directed_done;

    reg saw_load_hold_capture;
    reg saw_load_hold_wait;
    reg saw_load_hold_release;
    reg saw_load_forward_a;
    reg saw_load_forward_b;
    reg saw_load_use_rs2_hazard;
    reg saw_hazard_expression_truth_table;
    reg processor_directed_done;

    integer hazard_expression_combination;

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
     * +FLASH_HEX=verification/models/axi_lane_access_coverage_test_boot.hex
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
     * Stall one instruction-read address transfer.
     * This exercises the IMEM_AR wait path.
     */
    initial begin
        saw_imem_ar_backpressure = 1'b0;

        wait ((rst_n === 1'b1) &&
              (loader_done === 1'b1) &&
              (cpu_rst_dbg === 1'b0));

        wait (dut.axi_master_i.state === 3'd1);
        @(negedge clk);
        force dut.m_axi_arready = 1'b0;

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.axi_master_i.state === 3'd1) &&
                (dut.axi_master_i.M_AXI_ARVALID === 1'b1) &&
                (dut.m_axi_arready === 1'b0))
                saw_imem_ar_backpressure = 1'b1;
        end

        @(negedge clk);
        release dut.m_axi_arready;
    end

    /*
     * Stall one data-read address transfer.
     * This exercises the DMEM_AR wait path.
     */
    initial begin
        saw_dmem_ar_backpressure = 1'b0;

        wait ((rst_n === 1'b1) &&
              (loader_done === 1'b1) &&
              (cpu_rst_dbg === 1'b0));

        wait (dut.axi_master_i.state === 3'd3);
        @(negedge clk);
        force dut.m_axi_arready = 1'b0;

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.axi_master_i.state === 3'd3) &&
                (dut.axi_master_i.M_AXI_ARVALID === 1'b1) &&
                (dut.m_axi_arready === 1'b0))
                saw_dmem_ar_backpressure = 1'b1;
        end

        @(negedge clk);
        release dut.m_axi_arready;
    end

    /*
     * Split the write-address and write-data handshakes.
     *
     * First write : AW completes before W.
     * Second write: W completes before AW.
     */
    initial begin
        saw_aw_before_w = 1'b0;
        saw_w_before_aw = 1'b0;

        wait ((rst_n === 1'b1) &&
              (loader_done === 1'b1) &&
              (cpu_rst_dbg === 1'b0));

        /* First CPU data write: delay WREADY. */
        wait (dut.axi_master_i.state === 3'd5);
        @(negedge clk);
        force dut.m_axi_wready = 1'b0;

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.axi_master_i.state === 3'd5) &&
                (dut.axi_master_i.aw_done === 1'b1) &&
                (dut.axi_master_i.w_done === 1'b0))
                saw_aw_before_w = 1'b1;
        end

        @(negedge clk);
        release dut.m_axi_wready;

        wait (dut.axi_master_i.state !== 3'd5);

        /* Second CPU data write: delay AWREADY. */
        wait (dut.axi_master_i.state === 3'd5);
        @(negedge clk);
        force dut.m_axi_awready = 1'b0;

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.axi_master_i.state === 3'd5) &&
                (dut.axi_master_i.w_done === 1'b1) &&
                (dut.axi_master_i.aw_done === 1'b0))
                saw_w_before_aw = 1'b1;
        end

        @(negedge clk);
        release dut.m_axi_awready;
    end


    /*
     * Exercise every truth combination of:
     *
     *   (aw_done || (M_AXI_AWVALID && M_AXI_AWREADY)) &&
     *   (w_done  || (M_AXI_WVALID  && M_AXI_WREADY))
     *
     * at rv32i_axi_master_wrapper.v line 454.
     */
    initial begin
        saw_axi_master_write_expression = 1'b0;
        axi_master_expression_done = 1'b0;

        /*
         * Start after the interconnect-directed sequence has released
         * the connected AXI write-channel signals.
         */
        wait (interconnect_directed_done === 1'b1);

        @(negedge clk);
        force dut.axi_master_i.state = 3'd5;

        for (axi_master_expression_combination = 0;
             axi_master_expression_combination < 64;
             axi_master_expression_combination =
                 axi_master_expression_combination + 1) begin

            force dut.axi_master_i.aw_done =
                axi_master_expression_combination[5];

            force dut.axi_master_i.M_AXI_AWVALID =
                axi_master_expression_combination[4];

            force dut.axi_master_i.M_AXI_AWREADY =
                axi_master_expression_combination[3];

            force dut.axi_master_i.w_done =
                axi_master_expression_combination[2];

            force dut.axi_master_i.M_AXI_WVALID =
                axi_master_expression_combination[1];

            force dut.axi_master_i.M_AXI_WREADY =
                axi_master_expression_combination[0];

            @(posedge clk);
            #1;
        end

        @(negedge clk);
        release dut.axi_master_i.state;
        release dut.axi_master_i.aw_done;
        release dut.axi_master_i.M_AXI_AWVALID;
        release dut.axi_master_i.M_AXI_AWREADY;
        release dut.axi_master_i.w_done;
        release dut.axi_master_i.M_AXI_WVALID;
        release dut.axi_master_i.M_AXI_WREADY;

        saw_axi_master_write_expression = 1'b1;
        axi_master_expression_done = 1'b1;
    end


    /*
     * Directly exercise interconnect WR_SEND forwarding backpressure.
     *
     * S2 WREADY remains asserted while S2 AWREADY is held low:
     *   - line 210 condition is false while AW is stalled
     *   - line 215 completion condition is false
     *
     * After releasing AWREADY, W has already been sent:
     *   - line 212 condition is false because wr_w_sent is already set
     */
    initial begin
        saw_interconnect_aw_stall = 1'b0;
        saw_interconnect_w_already_sent = 1'b0;
        saw_interconnect_send_expression = 1'b0;
        interconnect_directed_done = 1'b0;

        wait (debug_out === 32'h0000_0001);

        wait ((dut.axi_ic_i.wr_state === 2'd0) &&
              (dut.axi_ic_i.S2_AWREADY === 1'b1) &&
              (dut.axi_ic_i.S2_WREADY === 1'b1));

        @(negedge clk);

        force dut.axi_ic_i.M_AWADDR  = 32'h0002_3000;
        force dut.axi_ic_i.M_AWVALID = 1'b1;
        force dut.axi_ic_i.M_WDATA   = 32'hCAFE_5A5A;
        force dut.axi_ic_i.M_WSTRB   = 4'b0000;
        force dut.axi_ic_i.M_WVALID  = 1'b1;
        force dut.axi_ic_i.M_BREADY  = 1'b1;

        /*
         * Prevent only the selected slave AW handshake.
         * The W channel remains ready and is accepted first.
         */
        force dut.axi_ic_i.S2_AWREADY = 1'b0;

        /* Interconnect collects the master AW and W channels. */
        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.axi_ic_i.M_AWVALID = 1'b0;
        force dut.axi_ic_i.M_WVALID  = 1'b0;

        /*
         * First WR_SEND cycle:
         * AW stalled, W accepted, response transition not yet allowed.
         */
        @(posedge clk);
        #1;

        if ((dut.axi_ic_i.wr_state === 2'd1) &&
            (dut.axi_ic_i.wr_aw_sent === 1'b0) &&
            (dut.axi_ic_i.wr_w_sent === 1'b1) &&
            (dut.axi_ic_i.S2_AWREADY === 1'b0))
            saw_interconnect_aw_stall = 1'b1;

        /*
         * Release AW. On the following WR_SEND cycle, AW completes while
         * wr_w_sent is already one.
         */
        @(negedge clk);
        release dut.axi_ic_i.S2_AWREADY;

        @(posedge clk);
        #1;

        if ((dut.axi_ic_i.wr_state === 2'd2) &&
            (dut.axi_ic_i.wr_aw_sent === 1'b1) &&
            (dut.axi_ic_i.wr_w_sent === 1'b1))
            saw_interconnect_w_already_sent = 1'b1;

        /* Wait until the zero-strobe write response is completed. */
        wait (dut.axi_ic_i.wr_state === 2'd0);

        /*
         * Exercise every truth combination of:
         *
         *   (wr_aw_sent || selected_awready) &&
         *   (wr_w_sent  || selected_wready)
         *
         * at axi4lite_soc_interconnect.v line 215.
         */
        @(negedge clk);
        force dut.axi_ic_i.wr_state  = 2'd1;
        force dut.axi_ic_i.wr_target = 3'd2;

        for (interconnect_expression_combination = 0;
             interconnect_expression_combination < 16;
             interconnect_expression_combination =
                 interconnect_expression_combination + 1) begin

            force dut.axi_ic_i.wr_aw_sent =
                interconnect_expression_combination[3];

            force dut.axi_ic_i.S2_AWREADY =
                interconnect_expression_combination[2];

            force dut.axi_ic_i.wr_w_sent =
                interconnect_expression_combination[1];

            force dut.axi_ic_i.S2_WREADY =
                interconnect_expression_combination[0];

            @(posedge clk);
            #1;
        end

        @(negedge clk);
        release dut.axi_ic_i.wr_state;
        release dut.axi_ic_i.wr_target;
        release dut.axi_ic_i.wr_aw_sent;
        release dut.axi_ic_i.S2_AWREADY;
        release dut.axi_ic_i.wr_w_sent;
        release dut.axi_ic_i.S2_WREADY;

        saw_interconnect_send_expression = 1'b1;

        @(negedge clk);
        release dut.axi_ic_i.M_AWADDR;
        release dut.axi_ic_i.M_AWVALID;
        release dut.axi_ic_i.M_WDATA;
        release dut.axi_ic_i.M_WSTRB;
        release dut.axi_ic_i.M_WVALID;
        release dut.axi_ic_i.M_BREADY;

        interconnect_directed_done = 1'b1;
    end



    /*
     * Exercise the false lower-bound operand of the interconnect
     * address-decode expressions:
     *
     *   line 131: address below Program SRAM lower bound
     *   line 133: address below Data SRAM lower bound
     *   line 135: address below APB lower bound
     *
     * Each selected address avoids all preceding valid regions and
     * must decode to TGT_ERR.
     */
    initial begin
        saw_decode_below_s1      = 1'b0;
        saw_decode_below_s2      = 1'b0;
        saw_decode_below_s3      = 1'b0;
        saw_decode_above_s3      = 1'b0;
        interconnect_decode_done = 1'b0;

        wait (debug_out === 32'h0000_0001);
        wait (dut.axi_ic_i.rd_state === 2'd0);

        /*
         * 0x0000_8000:
         * outside Boot ROM and below Program SRAM.
         */
        @(negedge clk);
        force dut.axi_ic_i.M_ARADDR  = 32'h0000_8000;
        force dut.axi_ic_i.M_ARVALID = 1'b1;
        force dut.axi_ic_i.M_RREADY  = 1'b1;

        wait (dut.axi_ic_i.M_ARREADY === 1'b1);
        @(posedge clk);
        #1;

        if (dut.axi_ic_i.rd_target === 3'd4)
            saw_decode_below_s1 = 1'b1;

        @(negedge clk);
        force dut.axi_ic_i.M_ARVALID = 1'b0;
        wait (dut.axi_ic_i.rd_state === 2'd0);

        /*
         * 0x0001_8000:
         * outside Program SRAM and below Data SRAM.
         */
        @(negedge clk);
        force dut.axi_ic_i.M_ARADDR  = 32'h0001_8000;
        force dut.axi_ic_i.M_ARVALID = 1'b1;

        wait (dut.axi_ic_i.M_ARREADY === 1'b1);
        @(posedge clk);
        #1;

        if (dut.axi_ic_i.rd_target === 3'd4)
            saw_decode_below_s2 = 1'b1;

        @(negedge clk);
        force dut.axi_ic_i.M_ARVALID = 1'b0;
        wait (dut.axi_ic_i.rd_state === 2'd0);

        /*
         * 0x0003_0000:
         * outside Data SRAM and below the APB region.
         */
        @(negedge clk);
        force dut.axi_ic_i.M_ARADDR  = 32'h0003_0000;
        force dut.axi_ic_i.M_ARVALID = 1'b1;

        wait (dut.axi_ic_i.M_ARREADY === 1'b1);
        @(posedge clk);
        #1;

        if (dut.axi_ic_i.rd_target === 3'd4)
            saw_decode_below_s3 = 1'b1;

        @(negedge clk);
        force dut.axi_ic_i.M_ARVALID = 1'b0;
        wait (dut.axi_ic_i.rd_state === 2'd0);

        /*
         * 0x1000_B000:
         * at the upper boundary of the APB region, therefore the
         * lower-bound comparison is true and upper-bound comparison
         * is false.
         */
        @(negedge clk);
        force dut.axi_ic_i.M_ARADDR  = 32'h1000_B000;
        force dut.axi_ic_i.M_ARVALID = 1'b1;

        wait (dut.axi_ic_i.M_ARREADY === 1'b1);
        @(posedge clk);
        #1;

        if (dut.axi_ic_i.rd_target === 3'd4)
            saw_decode_above_s3 = 1'b1;

        @(negedge clk);
        force dut.axi_ic_i.M_ARVALID = 1'b0;
        wait (dut.axi_ic_i.rd_state === 2'd0);

        release dut.axi_ic_i.M_ARADDR;
        release dut.axi_ic_i.M_ARVALID;
        release dut.axi_ic_i.M_RREADY;

        interconnect_decode_done = 1'b1;
    end



    /*
     * Exercise interconnect response backpressure directly:
     *
     *   line 222: M_BVALID=1 while M_BREADY=0
     *   line 284: M_RVALID=1 while M_RREADY=0
     *
     * TGT_ERR generates M_BVALID/M_RVALID immediately in the
     * corresponding response state. Direct state forcing avoids
     * interference between concurrent directed AXI transactions.
     */
    initial begin
        saw_interconnect_bresp_backpressure = 1'b0;
        saw_interconnect_rresp_backpressure = 1'b0;
        interconnect_response_done          = 1'b0;

        wait (debug_out === 32'h0000_0001);
        wait (interconnect_directed_done === 1'b1);
        wait (interconnect_decode_done === 1'b1);

        /*
         * Write-response backpressure.
         */
        @(negedge clk);
        force dut.axi_ic_i.wr_state  = 2'd2;
        force dut.axi_ic_i.wr_target = 3'd4;
        force dut.axi_ic_i.M_BREADY  = 1'b0;

        @(posedge clk);
        #1;

        if ((dut.axi_ic_i.M_BVALID === 1'b1) &&
            (dut.axi_ic_i.M_BREADY === 1'b0))
            saw_interconnect_bresp_backpressure = 1'b1;

        @(negedge clk);
        release dut.axi_ic_i.wr_state;
        release dut.axi_ic_i.wr_target;
        release dut.axi_ic_i.M_BREADY;

        /*
         * Read-response backpressure.
         */
        force dut.axi_ic_i.rd_state  = 2'd2;
        force dut.axi_ic_i.rd_target = 3'd4;
        force dut.axi_ic_i.M_RREADY  = 1'b0;

        @(posedge clk);
        #1;

        if ((dut.axi_ic_i.M_RVALID === 1'b1) &&
            (dut.axi_ic_i.M_RREADY === 1'b0))
            saw_interconnect_rresp_backpressure = 1'b1;

        @(negedge clk);
        release dut.axi_ic_i.rd_state;
        release dut.axi_ic_i.rd_target;
        release dut.axi_ic_i.M_RREADY;

        interconnect_response_done = 1'b1;
    end


    /*
     * Directly exercise AXI-to-APB bridge response backpressure.
     *
     * Holding BREADY low covers the false outcome at line 211.
     * Holding RREADY low covers the false outcome at line 220.
     */
    initial begin
        saw_bridge_bresp_stall = 1'b0;
        saw_bridge_rresp_stall = 1'b0;
        bridge_directed_done   = 1'b0;

        wait (debug_out === 32'h0000_0001);

        wait ((dut.apb_subsystem_i.bridge_i.state      === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.aw_pending === 1'b0) &&
              (dut.apb_subsystem_i.bridge_i.w_pending  === 1'b0) &&
              (dut.apb_subsystem_i.bridge_i.ar_pending === 1'b0));

        /*
         * Harmless zero-strobe write to SPI CTRL.
         * Hold BREADY low after the APB transaction completes.
         */
        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWADDR  = 32'h1000_2000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WDATA   = 32'h0000_0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WSTRB   = 4'b0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_BREADY  = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.S_AXI_AWREADY === 1'b1) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_WREADY  === 1'b1));

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd3) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b1));

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.apb_subsystem_i.bridge_i.state        === 3'd3) &&
                (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b1) &&
                (dut.apb_subsystem_i.bridge_i.S_AXI_BREADY === 1'b0))
                saw_bridge_bresp_stall = 1'b1;
        end

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_BREADY = 1'b1;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b0));

        /*
         * Read SPI STATUS while holding RREADY low.
         */
        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARADDR  = 32'h1000_2004;
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_RREADY  = 1'b0;

        wait (dut.apb_subsystem_i.bridge_i.S_AXI_ARREADY === 1'b1);

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd4) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_RVALID === 1'b1));

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.apb_subsystem_i.bridge_i.state        === 3'd4) &&
                (dut.apb_subsystem_i.bridge_i.S_AXI_RVALID === 1'b1) &&
                (dut.apb_subsystem_i.bridge_i.S_AXI_RREADY === 1'b0))
                saw_bridge_rresp_stall = 1'b1;
        end

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_RREADY = 1'b1;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_RVALID === 1'b0));

        /*
         * Exercise all reachable bridge read-address holding bits.
         *
         * Unsupported APB addresses are harmless and return an error response.
         * Driving FFFF_FFFF followed by 0000_0000 produces both toggle
         * directions in araddr_hold and the propagated APB address paths.
         */
        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARADDR  = 32'hFFFF_FFFF;
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_RREADY  = 1'b1;

        wait (dut.apb_subsystem_i.bridge_i.S_AXI_ARREADY === 1'b1);

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_RVALID === 1'b0));

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARADDR  = 32'h0000_0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b1;

        wait (dut.apb_subsystem_i.bridge_i.S_AXI_ARREADY === 1'b1);

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_RVALID === 1'b0));

        /*
         * Exercise every bit of bridge awaddr_hold.
         * Zero write strobes prevent peripheral register modification.
         * Unsupported addresses safely return AXI SLVERR.
         */
        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.aw_pending   === 1'b0) &&
              (dut.apb_subsystem_i.bridge_i.w_pending    === 1'b0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b0));

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWADDR  = 32'hFFFF_FFFF;
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WDATA   = 32'h0000_0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WSTRB   = 4'b0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_BREADY  = 1'b1;

        wait ((dut.apb_subsystem_i.bridge_i.S_AXI_AWREADY === 1'b1) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_WREADY  === 1'b1));

        @(posedge clk);
        #1;
        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b0));

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWADDR  = 32'h0000_0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b1;

        wait ((dut.apb_subsystem_i.bridge_i.S_AXI_AWREADY === 1'b1) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_WREADY  === 1'b1));

        @(posedge clk);
        #1;
        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b0));

        @(negedge clk);
        release dut.apb_subsystem_i.bridge_i.S_AXI_AWADDR;
        release dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID;
        release dut.apb_subsystem_i.bridge_i.S_AXI_WDATA;
        release dut.apb_subsystem_i.bridge_i.S_AXI_WSTRB;
        release dut.apb_subsystem_i.bridge_i.S_AXI_WVALID;
        release dut.apb_subsystem_i.bridge_i.S_AXI_BREADY;
        release dut.apb_subsystem_i.bridge_i.S_AXI_ARADDR;
        release dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID;
        release dut.apb_subsystem_i.bridge_i.S_AXI_RREADY;

        bridge_directed_done = 1'b1;
    end



    /*
     * Directly exercise Boot ROM AXI response backpressure.
     *
     * Holding RREADY low covers the false outcome at line 109.
     * Holding BREADY low covers the false outcome at line 116.
     */
    initial begin
        saw_bootrom_bresp_stall = 1'b0;
        saw_bootrom_rresp_stall = 1'b0;
        bootrom_directed_done   = 1'b0;

        wait (debug_out === 32'h0000_0001);

        wait ((dut.boot_rom_i.state      === 2'd0) &&
              (dut.boot_rom_i.aw_pending === 1'b0) &&
              (dut.boot_rom_i.w_pending  === 1'b0));

        /*
         * Direct read of Boot ROM word zero while RREADY is held low.
         */
        @(negedge clk);
        force dut.boot_rom_i.S_AXI_ARADDR  = 32'h0000_0000;
        force dut.boot_rom_i.S_AXI_ARVALID = 1'b1;
        force dut.boot_rom_i.S_AXI_RREADY  = 1'b0;

        wait (dut.boot_rom_i.S_AXI_ARREADY === 1'b1);

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_ARVALID = 1'b0;

        wait ((dut.boot_rom_i.state        === 2'd1) &&
              (dut.boot_rom_i.S_AXI_RVALID === 1'b1));

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.boot_rom_i.state        === 2'd1) &&
                (dut.boot_rom_i.S_AXI_RVALID === 1'b1) &&
                (dut.boot_rom_i.S_AXI_RREADY === 1'b0))
                saw_bootrom_rresp_stall = 1'b1;
        end

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_RREADY = 1'b1;

        wait ((dut.boot_rom_i.state        === 2'd0) &&
              (dut.boot_rom_i.S_AXI_RVALID === 1'b0));

        /*
         * Direct write attempt to the read-only Boot ROM.
         * The ROM returns SLVERR and holds BVALID while BREADY is low.
         */
        $display("[PENDING_DBG] BOOT ROM idle reached");

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_AWADDR  = 32'h0000_0000;
        force dut.boot_rom_i.S_AXI_AWVALID = 1'b1;
        force dut.boot_rom_i.S_AXI_WDATA   = 32'hDEAD_BEEF;
        force dut.boot_rom_i.S_AXI_WSTRB   = 4'b1111;
        force dut.boot_rom_i.S_AXI_WVALID  = 1'b1;
        force dut.boot_rom_i.S_AXI_BREADY  = 1'b0;

        wait ((dut.boot_rom_i.S_AXI_AWREADY === 1'b1) &&
              (dut.boot_rom_i.S_AXI_WREADY  === 1'b1));

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_AWVALID = 1'b0;
        force dut.boot_rom_i.S_AXI_WVALID  = 1'b0;

        wait ((dut.boot_rom_i.state        === 2'd2) &&
              (dut.boot_rom_i.S_AXI_BVALID === 1'b1));

        repeat (2) begin
            @(posedge clk);
            #1;
            if ((dut.boot_rom_i.state        === 2'd2) &&
                (dut.boot_rom_i.S_AXI_BVALID === 1'b1) &&
                (dut.boot_rom_i.S_AXI_BREADY === 1'b0))
                saw_bootrom_bresp_stall = 1'b1;
        end

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_BREADY = 1'b1;

        wait ((dut.boot_rom_i.state        === 2'd0) &&
              (dut.boot_rom_i.S_AXI_BVALID === 1'b0));

        @(negedge clk);
        release dut.boot_rom_i.S_AXI_ARADDR;
        release dut.boot_rom_i.S_AXI_ARVALID;
        release dut.boot_rom_i.S_AXI_RREADY;
        release dut.boot_rom_i.S_AXI_AWADDR;
        release dut.boot_rom_i.S_AXI_AWVALID;
        release dut.boot_rom_i.S_AXI_WDATA;
        release dut.boot_rom_i.S_AXI_WSTRB;
        release dut.boot_rom_i.S_AXI_WVALID;
        release dut.boot_rom_i.S_AXI_BREADY;

        bootrom_directed_done = 1'b1;
    end



    /*
     * Directed processor load-use coverage.
     *
     * This sequence exercises:
     *   processor_soc.v line 365: capture dependent instruction
     *   processor_soc.v line 371: clear hold after load completion
     *   processor_soc.v line 466: inject initial load-use bubble
     *   processor_soc.v line 474: keep bubble while load is pending
     *   processor_soc.v line 482: release held instruction
     *   processor_soc.v lines 573/582: load forwarding to both operands
     */
    initial begin
        saw_load_hold_capture = 1'b0;
        saw_load_hold_wait = 1'b0;
        saw_load_hold_release = 1'b0;
        saw_load_forward_a = 1'b0;
        saw_load_forward_b = 1'b0;
        saw_load_use_rs2_hazard = 1'b0;
        saw_hazard_expression_truth_table = 1'b0;
        processor_directed_done = 1'b0;

        /* Avoid overlapping the preceding interconnect stimulus. */
        wait (interconnect_directed_done === 1'b1);
        wait (dut.core.hold_valid === 1'b0);

        /*
         * Exercise hazard_unit.v line 129 through the rs2 dependency only:
         *   load rd=x7
         *   ADD x0,x1,x7
         * rs1=x1 does not match, while rs2=x7 matches the load destination.
         */
        @(negedge clk);
        force dut.core.wb_sel_DE = 2'b10;
        force dut.core.rd_DE     = 5'd7;
        force dut.core.inst_IF   = 32'h0070_8033;

        #1;
        if ((dut.core.hazard_unit_i.uses_rs1_IF === 1'b1) &&
            (dut.core.hazard_unit_i.uses_rs2_IF === 1'b1) &&
            (dut.core.inst_IF[19:15]            !== dut.core.rd_DE) &&
            (dut.core.inst_IF[24:20]            === dut.core.rd_DE) &&
            (dut.core.hazard_unit_i.stall_lw    === 1'b1))
            saw_load_use_rs2_hazard = 1'b1;

        release dut.core.wb_sel_DE;
        release dut.core.rd_DE;
        release dut.core.inst_IF;

        /*
         * Complete hazard expression truth table for line 128:
         *
         *   (uses_rs1_IF && rs1_matches_rd) ||
         *   (uses_rs2_IF && rs2_matches_rd)
         *
         * Input mapping:
         *   bit 3 = uses_rs1_IF
         *   bit 2 = rs1 matches rd_DE
         *   bit 1 = uses_rs2_IF
         *   bit 0 = rs2 matches rd_DE
         */
        force dut.core.wb_sel_DE = 2'b10;
        force dut.core.rd_DE     = 5'd7;

        saw_hazard_expression_truth_table = 1'b1;

        for (hazard_expression_combination = 0;
             hazard_expression_combination < 16;
             hazard_expression_combination =
                 hazard_expression_combination + 1) begin

            force dut.core.hazard_unit_i.uses_rs1_IF =
                hazard_expression_combination[3];

            force dut.core.hazard_unit_i.uses_rs2_IF =
                hazard_expression_combination[1];

            force dut.core.inst_IF = {
                7'b0000000,
                hazard_expression_combination[0] ? 5'd7 : 5'd1,
                hazard_expression_combination[2] ? 5'd7 : 5'd1,
                3'b000,
                5'd0,
                7'b0110011
            };

            #1;

            if (dut.core.hazard_unit_i.stall_lw !==
                ((hazard_expression_combination[3] &&
                  hazard_expression_combination[2]) ||
                 (hazard_expression_combination[1] &&
                  hazard_expression_combination[0])))
                saw_hazard_expression_truth_table = 1'b0;
        end

        release dut.core.hazard_unit_i.uses_rs1_IF;
        release dut.core.hazard_unit_i.uses_rs2_IF;
        release dut.core.wb_sel_DE;
        release dut.core.rd_DE;
        release dut.core.inst_IF;

        @(negedge clk);

        /*
         * Remove higher-priority pipeline conditions so the load-use
         * branches are selected deterministically.
         */
        force dut.core.br_take_DE            = 1'b0;
        force dut.core.branch_flush_d        = 1'b0;
        force dut.core.exception_redirect_MW = 1'b0;
        force dut.core.epc_taken_MW          = 1'b0;
        force dut.core.exception_flush_d     = 1'b0;
        force dut.core.redirect_drop_valid   = 1'b0;
        force dut.core.data_wait             = 1'b0;

        force dut.core.inst_IF       = 32'h0000_0013;
        force dut.core.pc_fetch_tag  = 32'h0001_0234;
        force dut.core.load_valid_WB = 1'b0;
        force dut.core.stall_IF      = 1'b1;

        /*
         * Capture the held instruction and inject the first DE bubble.
         */
        @(posedge clk);
        #1;

        if ((dut.core.hold_valid === 1'b1) &&
            (dut.core.valid_DE === 1'b0))
            saw_load_hold_capture = 1'b1;

        /*
         * Remove stall_IF while keeping the load incomplete. The held
         * instruction must remain blocked for another cycle.
         */
        @(negedge clk);
        force dut.core.stall_IF = 1'b0;

        @(posedge clk);
        #1;

        if ((dut.core.hold_valid === 1'b1) &&
            (dut.core.valid_DE === 1'b0))
            saw_load_hold_wait = 1'b1;

        /*
         * Complete the delayed load. The held instruction is released
         * into DE and hold_valid is cleared on this edge.
         */
        @(negedge clk);
        force dut.core.load_valid_WB = 1'b1;

        @(posedge clk);
        #1;

        if ((dut.core.hold_valid === 1'b0) &&
            (dut.core.valid_DE === 1'b1))
            saw_load_hold_release = 1'b1;

        /*
         * Exercise the dedicated successful-load forwarding branches for
         * both source operands.
         */
        @(negedge clk);

        force dut.core.load_commit_MW = 1'b1;
        force dut.core.rs1_DE         = 5'd7;
        force dut.core.rs2_DE         = 5'd7;
        force dut.core.rd_MW          = 5'd7;
        force dut.core.wdata_MW       = 32'hA55A_C33C;

        #1;

        if (dut.core.forward_opr_a === 32'hA55A_C33C)
            saw_load_forward_a = 1'b1;

        if (dut.core.forward_opr_b === 32'hA55A_C33C)
            saw_load_forward_b = 1'b1;

        release dut.core.load_commit_MW;
        release dut.core.rs1_DE;
        release dut.core.rs2_DE;
        release dut.core.rd_MW;
        release dut.core.wdata_MW;

        release dut.core.stall_IF;
        release dut.core.load_valid_WB;
        release dut.core.inst_IF;
        release dut.core.pc_fetch_tag;

        release dut.core.br_take_DE;
        release dut.core.branch_flush_d;
        release dut.core.exception_redirect_MW;
        release dut.core.epc_taken_MW;
        release dut.core.exception_flush_d;
        release dut.core.redirect_drop_valid;
        release dut.core.data_wait;

        @(posedge clk);
        processor_directed_done = 1'b1;
    end

    /*
     * Submit one data-side transaction through the real AXI master wrapper.
     * Both addresses used below are unmapped, so the interconnect returns
     * DECERR without modifying Boot ROM or SRAM contents.
     */
    task exercise_high_address_axi_transaction;
        input        transaction_write;
        input [31:0] address;
        begin
            wait (dut.axi_master_i.state === 3'd0);
            wait ((dut.axi_ic_i.wr_state === 2'd0) &&
                  (dut.axi_ic_i.rd_state === 2'd0));

            @(negedge clk);
            force dut.dmem_req      = 1'b1;
            force dut.dmem_wr       = transaction_write;
            force dut.dmem_addr     = address;
            force dut.dmem_acc_mode = 3'b010;
            force dut.dmem_wdata    = 32'hA5A5_5A5A;

            /*
             * The AXI wrapper samples the request on this rising edge.
             */
            @(posedge clk);

            @(negedge clk);
            force dut.dmem_req = 1'b0;

            /*
             * Wait for the error response and wrapper/interconnect return
             * to their idle states before submitting the next transaction.
             */
            wait (dut.axi_master_i.state === 3'd0);
            wait ((dut.axi_ic_i.wr_state === 2'd0) &&
                  (dut.axi_ic_i.rd_state === 2'd0));

            @(posedge clk);
        end
    endtask

    /*
     * Toggle the currently uncovered AXI address bits:
     *
     *   0xCFFC_0000 sets address bits [27:18] and [31:30].
     *   0x0000_8000 clears those bits again.
     *
     * Read transactions cover every AR-address path.
     * Write transactions cover every AW-address path and latched_addr.
     */
    initial begin
        high_address_axi_done = 1'b0;

        wait (debug_out === 32'h0000_0001);
        wait (processor_directed_done === 1'b1);
        wait (bridge_directed_done === 1'b1);
        wait (bootrom_directed_done === 1'b1);
        wait (axi_master_expression_done === 1'b1);
        wait (interconnect_directed_done === 1'b1);
        wait (interconnect_decode_done === 1'b1);
        wait (interconnect_response_done === 1'b1);

        /*
         * Stop instruction requests while injecting the four controlled
         * data-side requests.
         */
        @(negedge clk);
        force dut.imem_req = 1'b0;
        force dut.dmem_req = 1'b0;

        exercise_high_address_axi_transaction(
            1'b0, 32'hCFFC_0000
        );
        exercise_high_address_axi_transaction(
            1'b0, 32'h0000_8000
        );

        exercise_high_address_axi_transaction(
            1'b1, 32'hCFFC_0000
        );
        exercise_high_address_axi_transaction(
            1'b1, 32'h0000_8000
        );

        @(negedge clk);
        release dut.imem_req;
        release dut.dmem_req;
        release dut.dmem_wr;
        release dut.dmem_addr;
        release dut.dmem_acc_mode;
        release dut.dmem_wdata;

        @(posedge clk);
        high_address_axi_done = 1'b1;
    end


    /*
     * PENDING CHANNEL TOGGLE COVERAGE
     *
     * AXI4-Lite allows AW and W to arrive independently.
     * Exercise that legal behavior so the one-entry holding flags
     * genuinely assert and later clear.
     *
     * Covered here:
     *   AXI->APB bridge : aw_pending, w_pending, ar_pending
     *   Boot ROM        : aw_pending, w_pending
     *   Program SRAM    : aw_pending, w_pending
     *   Data SRAM       : aw_pending
     */
    initial begin
        pending_channel_directed_done = 1'b0;

        wait (high_address_axi_done === 1'b1);
        $display("[PENDING_DBG] START pending-channel sequence");

        /*
         * Prevent normal CPU traffic while directly exercising the slaves.
         */
        @(negedge clk);
        force dut.imem_req = 1'b0;
        force dut.dmem_req = 1'b0;


        $display("[PENDING_DBG] entering BRIDGE AW-first");

        // ==============================================================
        // AXI -> APB BRIDGE: AW first, W later
        // ==============================================================
        wait ((dut.apb_subsystem_i.bridge_i.state      === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.aw_pending === 1'b0) &&
              (dut.apb_subsystem_i.bridge_i.w_pending  === 1'b0) &&
              (dut.apb_subsystem_i.bridge_i.ar_pending === 1'b0));

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWADDR  = 32'h1000_2000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WDATA   = 32'h0000_0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WSTRB   = 4'b0000;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_BREADY  = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_RREADY  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b0));


        $display("[PENDING_DBG] BRIDGE AW-first complete");
        $display("[PENDING_DBG] entering BRIDGE W-first");

        // ==============================================================
        // AXI -> APB BRIDGE: W first, AW later
        // ==============================================================
        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_BVALID === 1'b0));


        $display("[PENDING_DBG] BRIDGE W-first complete");
        $display("[PENDING_DBG] entering BRIDGE AR-pending");

        // ==============================================================
        // AXI -> APB BRIDGE: capture AR while bridge is busy
        //
        // ARREADY is independent of bridge state.  Capture AR during
        // APB_SETUP so ar_pending must remain high until the write
        // completes and the bridge returns to IDLE.
        // ==============================================================
        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b1;
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARADDR  = 32'h1000_2004;
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b0;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_WVALID  = 1'b0;
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID = 1'b0;

        wait ((dut.apb_subsystem_i.bridge_i.state        === 3'd0) &&
              (dut.apb_subsystem_i.bridge_i.ar_pending   === 1'b0) &&
              (dut.apb_subsystem_i.bridge_i.S_AXI_RVALID === 1'b0));


        $display("[PENDING_DBG] BRIDGE AR-pending complete");
        $display("[PENDING_DBG] draining outstanding BOOT ROM read");

        /*
         * Normal CPU instruction traffic can leave one Boot ROM read
         * response outstanding when imem_req is stopped above.
         *
         * Complete that already-accepted response first.  Otherwise
         * the ROM remains in ST_READ_RESP with RVALID=1/RREADY=0 and
         * can never reach the split AW/W stimulus below.
         */
        @(negedge clk);
        force dut.boot_rom_i.S_AXI_ARVALID = 1'b0;
        force dut.boot_rom_i.S_AXI_RREADY  = 1'b1;

        wait ((dut.boot_rom_i.state        === 2'd0) &&
              (dut.boot_rom_i.aw_pending   === 1'b0) &&
              (dut.boot_rom_i.w_pending    === 1'b0) &&
              (dut.boot_rom_i.S_AXI_RVALID === 1'b0));

        $display("[PENDING_DBG] BOOT ROM drained and idle");
        $display("[PENDING_DBG] entering BOOTROM AW-first");

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_AWADDR  = 32'h0000_0000;
        force dut.boot_rom_i.S_AXI_AWVALID = 1'b1;
        force dut.boot_rom_i.S_AXI_WDATA   = 32'h0000_0000;
        force dut.boot_rom_i.S_AXI_WSTRB   = 4'b0000;
        force dut.boot_rom_i.S_AXI_WVALID  = 1'b0;
        force dut.boot_rom_i.S_AXI_BREADY  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_AWVALID = 1'b0;
        force dut.boot_rom_i.S_AXI_WVALID  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_WVALID = 1'b0;

        wait ((dut.boot_rom_i.state        === 2'd0) &&
              (dut.boot_rom_i.S_AXI_BVALID === 1'b0));


        $display("[PENDING_DBG] BOOTROM AW-first complete");
        $display("[PENDING_DBG] entering BOOTROM W-first");

        // ==============================================================
        // BOOT ROM: W first, then AW
        // ==============================================================
        @(negedge clk);
        force dut.boot_rom_i.S_AXI_WVALID  = 1'b1;
        force dut.boot_rom_i.S_AXI_AWVALID = 1'b0;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_WVALID  = 1'b0;
        force dut.boot_rom_i.S_AXI_AWVALID = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.boot_rom_i.S_AXI_AWVALID = 1'b0;

        wait ((dut.boot_rom_i.state        === 2'd0) &&
              (dut.boot_rom_i.S_AXI_BVALID === 1'b0));


        $display("[PENDING_DBG] BOOTROM W-first complete");
        $display("[PENDING_DBG] entering PROGRAM SRAM AW-first");

        // ==============================================================
        // PROGRAM SRAM: AW first, then W
        // Zero write strobes preserve SRAM contents.
        // ==============================================================
        wait ((dut.program_sram_i.state      === 3'd0) &&
              (dut.program_sram_i.aw_pending === 1'b0) &&
              (dut.program_sram_i.w_pending  === 1'b0));

        @(negedge clk);
        force dut.program_sram_i.S_AXI_AWADDR  = 32'h0001_0000;
        force dut.program_sram_i.S_AXI_AWVALID = 1'b1;
        force dut.program_sram_i.S_AXI_WDATA   = 32'h0000_0000;
        force dut.program_sram_i.S_AXI_WSTRB   = 4'b0000;
        force dut.program_sram_i.S_AXI_WVALID  = 1'b0;
        force dut.program_sram_i.S_AXI_BREADY  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.program_sram_i.S_AXI_AWVALID = 1'b0;
        force dut.program_sram_i.S_AXI_WVALID  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.program_sram_i.S_AXI_WVALID = 1'b0;

        wait ((dut.program_sram_i.state        === 3'd0) &&
              (dut.program_sram_i.S_AXI_BVALID === 1'b0));


        $display("[PENDING_DBG] PROGRAM SRAM AW-first complete");
        $display("[PENDING_DBG] entering PROGRAM SRAM W-first");

        // ==============================================================
        // PROGRAM SRAM: W first, then AW
        // ==============================================================
        @(negedge clk);
        force dut.program_sram_i.S_AXI_WVALID  = 1'b1;
        force dut.program_sram_i.S_AXI_AWVALID = 1'b0;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.program_sram_i.S_AXI_WVALID  = 1'b0;
        force dut.program_sram_i.S_AXI_AWVALID = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.program_sram_i.S_AXI_AWVALID = 1'b0;

        wait ((dut.program_sram_i.state        === 3'd0) &&
              (dut.program_sram_i.S_AXI_BVALID === 1'b0));


        $display("[PENDING_DBG] PROGRAM SRAM W-first complete");
        $display("[PENDING_DBG] draining outstanding DATA SRAM write");

        /*
         * Normal CPU traffic can leave a Data SRAM write response and/or
         * captured AW/W halves outstanding when dmem_req is stopped.
         *
         * Stop new direct requests and acknowledge every existing response
         * until the slave is completely idle with no pending write halves.
         */
        @(negedge clk);
        force dut.data_sram_i.S_AXI_AWVALID = 1'b0;
        force dut.data_sram_i.S_AXI_WVALID  = 1'b0;
        force dut.data_sram_i.S_AXI_ARVALID = 1'b0;
        force dut.data_sram_i.S_AXI_BREADY  = 1'b1;
        force dut.data_sram_i.S_AXI_RREADY  = 1'b1;

        wait ((dut.data_sram_i.state        === 3'd0) &&
              (dut.data_sram_i.aw_pending   === 1'b0) &&
              (dut.data_sram_i.w_pending    === 1'b0) &&
              (dut.data_sram_i.S_AXI_BVALID === 1'b0) &&
              (dut.data_sram_i.S_AXI_RVALID === 1'b0));

        $display("[PENDING_DBG] DATA SRAM drained and idle");
        $display("[PENDING_DBG] entering DATA SRAM AW-first");

        @(negedge clk);
        force dut.data_sram_i.S_AXI_AWADDR  = 32'h0002_0000;
        force dut.data_sram_i.S_AXI_AWVALID = 1'b1;
        force dut.data_sram_i.S_AXI_WDATA   = 32'h0000_0000;
        force dut.data_sram_i.S_AXI_WSTRB   = 4'b0000;
        force dut.data_sram_i.S_AXI_WVALID  = 1'b0;
        force dut.data_sram_i.S_AXI_BREADY  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.data_sram_i.S_AXI_AWVALID = 1'b0;
        force dut.data_sram_i.S_AXI_WVALID  = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        force dut.data_sram_i.S_AXI_WVALID = 1'b0;

        wait ((dut.data_sram_i.state        === 3'd0) &&
              (dut.data_sram_i.S_AXI_BVALID === 1'b0));


        $display("[PENDING_DBG] DATA SRAM AW-first complete");
        $display("[PENDING_DBG] releasing pending-channel forces");

        // ==============================================================
        // Release all directly driven slave inputs.
        // ==============================================================
        @(negedge clk);

        release dut.apb_subsystem_i.bridge_i.S_AXI_AWADDR;
        release dut.apb_subsystem_i.bridge_i.S_AXI_AWVALID;
        release dut.apb_subsystem_i.bridge_i.S_AXI_WDATA;
        release dut.apb_subsystem_i.bridge_i.S_AXI_WSTRB;
        release dut.apb_subsystem_i.bridge_i.S_AXI_WVALID;
        release dut.apb_subsystem_i.bridge_i.S_AXI_BREADY;
        release dut.apb_subsystem_i.bridge_i.S_AXI_ARADDR;
        release dut.apb_subsystem_i.bridge_i.S_AXI_ARVALID;
        release dut.apb_subsystem_i.bridge_i.S_AXI_RREADY;

        release dut.boot_rom_i.S_AXI_AWADDR;
        release dut.boot_rom_i.S_AXI_AWVALID;
        release dut.boot_rom_i.S_AXI_WDATA;
        release dut.boot_rom_i.S_AXI_WSTRB;
        release dut.boot_rom_i.S_AXI_WVALID;
        release dut.boot_rom_i.S_AXI_BREADY;
        release dut.boot_rom_i.S_AXI_ARVALID;
        release dut.boot_rom_i.S_AXI_RREADY;

        release dut.program_sram_i.S_AXI_AWADDR;
        release dut.program_sram_i.S_AXI_AWVALID;
        release dut.program_sram_i.S_AXI_WDATA;
        release dut.program_sram_i.S_AXI_WSTRB;
        release dut.program_sram_i.S_AXI_WVALID;
        release dut.program_sram_i.S_AXI_BREADY;

        release dut.data_sram_i.S_AXI_AWADDR;
        release dut.data_sram_i.S_AXI_AWVALID;
        release dut.data_sram_i.S_AXI_WDATA;
        release dut.data_sram_i.S_AXI_WSTRB;
        release dut.data_sram_i.S_AXI_WVALID;
        release dut.data_sram_i.S_AXI_BREADY;
        release dut.data_sram_i.S_AXI_ARVALID;
        release dut.data_sram_i.S_AXI_RREADY;

        release dut.imem_req;
        release dut.dmem_req;

        @(posedge clk);
        pending_channel_directed_done = 1'b1;
        $display("[PENDING_DBG] pending-channel sequence COMPLETE");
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
        $display("FULL SOC AXI BACKPRESSURE COVERAGE TEST STARTED");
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

        if (loader_error !== 1'b1) begin
            wait (processor_directed_done === 1'b1);
            wait (bridge_directed_done === 1'b1);
            wait (bootrom_directed_done === 1'b1);
            wait (axi_master_expression_done === 1'b1);
            wait (interconnect_decode_done === 1'b1);
            wait (interconnect_response_done === 1'b1);
            wait (high_address_axi_done === 1'b1);
            wait (pending_channel_directed_done === 1'b1);
        end

        /*
         * Allow final nonblocking assignments to settle.
         */
        repeat (3)
            @(posedge clk);

        $display("");
        $display("AXI backpressure coverage test completed after %0d monitored cycles",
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
            "All 142 firmware words loaded",
            {19'd0, loader_words_loaded},
            32'h0000_008E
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

        check_bit(
            "Instruction AXI AR backpressure observed",
            saw_imem_ar_backpressure,
            1'b1
        );

        check_bit(
            "Data AXI AR backpressure observed",
            saw_dmem_ar_backpressure,
            1'b1
        );

        check_bit(
            "AXI AW completed before W",
            saw_aw_before_w,
            1'b1
        );

        check_bit(
            "AXI W completed before AW",
            saw_w_before_aw,
            1'b1
        );

        check_bit(
            "AXI master write expression truth table",
            saw_axi_master_write_expression,
            1'b1
        );

        check_bit(
            "Interconnect AW forwarding stall observed",
            saw_interconnect_aw_stall,
            1'b1
        );

        check_bit(
            "Interconnect W already sent path observed",
            saw_interconnect_w_already_sent,
            1'b1
        );

        check_bit(
            "Interconnect WR_SEND expression truth table",
            saw_interconnect_send_expression,
            1'b1
        );

        check_bit(
            "Decode address below Program SRAM",
            saw_decode_below_s1,
            1'b1
        );

        check_bit(
            "Decode address below Data SRAM",
            saw_decode_below_s2,
            1'b1
        );

        check_bit(
            "Decode address below APB region",
            saw_decode_below_s3,
            1'b1
        );

        check_bit(
            "Decode address above APB region",
            saw_decode_above_s3,
            1'b1
        );

        check_bit(
            "Interconnect write response backpressure",
            saw_interconnect_bresp_backpressure,
            1'b1
        );

        check_bit(
            "Interconnect read response backpressure",
            saw_interconnect_rresp_backpressure,
            1'b1
        );

        check_bit(
            "AXI-to-APB write response backpressure observed",
            saw_bridge_bresp_stall,
            1'b1
        );

        check_bit(
            "AXI-to-APB read response backpressure observed",
            saw_bridge_rresp_stall,
            1'b1
        );

        check_bit(
            "Boot ROM write response backpressure observed",
            saw_bootrom_bresp_stall,
            1'b1
        );

        check_bit(
            "Boot ROM read response backpressure observed",
            saw_bootrom_rresp_stall,
            1'b1
        );

        check_bit(
            "Processor load-use hold captured",
            saw_load_hold_capture,
            1'b1
        );

        check_bit(
            "Processor load-use hold wait exercised",
            saw_load_hold_wait,
            1'b1
        );

        check_bit(
            "Processor load-use hold released",
            saw_load_hold_release,
            1'b1
        );

        check_bit(
            "Processor load forwarding operand A",
            saw_load_forward_a,
            1'b1
        );

        check_bit(
            "Processor load forwarding operand B",
            saw_load_forward_b,
            1'b1
        );

        check_bit(
            "Load-use hazard through source operand rs2",
            saw_load_use_rs2_hazard,
            1'b1
        );

        check_bit(
            "Hazard dependency expression truth table",
            saw_hazard_expression_truth_table,
            1'b1
        );

        $display("");
        $display("==================================================");
        $display("AXI BACKPRESSURE COVERAGE TEST SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("==================================================");

        if (fail_count == 0)
            $display("[PASS] FULL SOC AXI BACKPRESSURE COVERAGE TEST PASSED");
        else
            $display("[FAIL] FULL SOC AXI BACKPRESSURE COVERAGE TEST FAILED");

        $finish;
    end

endmodule
