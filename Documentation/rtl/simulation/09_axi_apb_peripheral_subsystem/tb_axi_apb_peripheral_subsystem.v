`timescale 1ns/1fs

module tb_axi_apb_peripheral_subsystem;

    reg         clk;
    reg         rst;

    reg  [31:0] S_AXI_AWADDR;
    reg         S_AXI_AWVALID;
    wire        S_AXI_AWREADY;
    reg  [31:0] S_AXI_WDATA;
    reg  [ 3:0] S_AXI_WSTRB;
    reg         S_AXI_WVALID;
    wire        S_AXI_WREADY;
    wire [ 1:0] S_AXI_BRESP;
    wire        S_AXI_BVALID;
    reg         S_AXI_BREADY;
    reg  [31:0] S_AXI_ARADDR;
    reg         S_AXI_ARVALID;
    wire        S_AXI_ARREADY;
    wire [31:0] S_AXI_RDATA;
    wire [ 1:0] S_AXI_RRESP;
    wire        S_AXI_RVALID;
    reg         S_AXI_RREADY;

    reg  [31:0] gpio_in;
    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;
    wire [31:0] debug_out;
    wire        uart0_tx;
    wire        uart1_tx;
    wire        spi_sclk;
    wire        spi_mosi;
    wire        spi_cs_n;
    wire        software_irq;
    wire        clint_timer_irq;
    wire        machine_external_irq;

    integer pass_cnt;
    integer fail_cnt;
    reg [31:0] rd_val;
    reg [ 1:0] rd_resp;
    reg [ 1:0] wr_resp;
    integer    poll_i;

    axi_apb_peripheral_subsystem #(
        .SYS_CLK_HZ(25_000_000)
    ) dut (
        .clk                  (clk),
        .rst                  (rst),
        .S_AXI_AWADDR         (S_AXI_AWADDR),
        .S_AXI_AWVALID        (S_AXI_AWVALID),
        .S_AXI_AWREADY        (S_AXI_AWREADY),
        .S_AXI_WDATA          (S_AXI_WDATA),
        .S_AXI_WSTRB          (S_AXI_WSTRB),
        .S_AXI_WVALID         (S_AXI_WVALID),
        .S_AXI_WREADY         (S_AXI_WREADY),
        .S_AXI_BRESP          (S_AXI_BRESP),
        .S_AXI_BVALID         (S_AXI_BVALID),
        .S_AXI_BREADY         (S_AXI_BREADY),
        .S_AXI_ARADDR         (S_AXI_ARADDR),
        .S_AXI_ARVALID        (S_AXI_ARVALID),
        .S_AXI_ARREADY        (S_AXI_ARREADY),
        .S_AXI_RDATA          (S_AXI_RDATA),
        .S_AXI_RRESP          (S_AXI_RRESP),
        .S_AXI_RVALID         (S_AXI_RVALID),
        .S_AXI_RREADY         (S_AXI_RREADY),
        .gpio_in              (gpio_in),
        .gpio_out             (gpio_out),
        .gpio_oe              (gpio_oe),
        .debug_out            (debug_out),
        .uart0_rx             (uart0_tx),
        .uart0_tx             (uart0_tx),
        .uart1_rx             (uart1_tx),
        .uart1_tx             (uart1_tx),
        .spi_miso             (spi_mosi),
        .spi_sclk             (spi_sclk),
        .spi_mosi             (spi_mosi),
        .spi_cs_n             (spi_cs_n),
        .software_irq         (software_irq),
        .clint_timer_irq      (clint_timer_irq),
        .machine_external_irq (machine_external_irq)
    );

    initial clk = 1'b0;
    always #20 clk = ~clk; // 25 MHz

    task axi_write;
        input  [31:0] addr;
        input  [31:0] data;
        input  [ 3:0] strb;
        output [ 1:0] resp;
        reg aw_sent, w_sent, aw_now, w_now;
        begin
            @(negedge clk);
            S_AXI_AWADDR  = addr;
            S_AXI_AWVALID = 1'b1;
            S_AXI_WDATA   = data;
            S_AXI_WSTRB   = strb;
            S_AXI_WVALID  = 1'b1;
            S_AXI_BREADY  = 1'b1;
            aw_sent = 1'b0; w_sent = 1'b0;
            while (!aw_sent || !w_sent) begin
                #1;
                aw_now = S_AXI_AWVALID && S_AXI_AWREADY;
                w_now  = S_AXI_WVALID  && S_AXI_WREADY;
                @(posedge clk);
                @(negedge clk);
                if (aw_now) begin S_AXI_AWVALID = 1'b0; aw_sent = 1'b1; end
                if (w_now)  begin S_AXI_WVALID  = 1'b0; w_sent  = 1'b1; end
            end

            while (!S_AXI_BVALID) @(negedge clk);
            resp = S_AXI_BRESP;
            @(posedge clk);
            @(negedge clk);
            S_AXI_BREADY = 1'b0;
        end
    endtask

    task axi_read;
        input  [31:0] addr;
        output [31:0] data;
        output [ 1:0] resp;
        begin
            @(negedge clk);
            S_AXI_ARADDR  = addr;
            S_AXI_ARVALID = 1'b1;
            S_AXI_RREADY  = 1'b1;
            #1;
            while (!S_AXI_ARREADY) begin @(negedge clk); #1; end
            @(posedge clk);
            @(negedge clk);
            S_AXI_ARVALID = 1'b0;

            while (!S_AXI_RVALID) @(negedge clk);
            data = S_AXI_RDATA;
            resp = S_AXI_RRESP;
            @(posedge clk);
            @(negedge clk);
            S_AXI_RREADY = 1'b0;
        end
    endtask

    task check_eq;
        input [31:0] got;
        input [31:0] exp;
        input [8*32-1:0] label;
        begin
            if (got === exp) begin
                $display("[PASS] %0s | val=0x%08h", label, got);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | exp=0x%08h got=0x%08h", label, exp, got);
                fail_cnt = fail_cnt + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_axi_apb_peripheral_subsystem.vcd");
        $dumpvars(0, tb_axi_apb_peripheral_subsystem);

        pass_cnt      = 0;
        fail_cnt      = 0;
        rst           = 1'b1;
        S_AXI_AWADDR  = 32'd0;
        S_AXI_AWVALID = 1'b0;
        S_AXI_WDATA   = 32'd0;
        S_AXI_WSTRB   = 4'h0;
        S_AXI_WVALID  = 1'b0;
        S_AXI_BREADY  = 1'b0;
        S_AXI_ARADDR  = 32'd0;
        S_AXI_ARVALID = 1'b0;
        S_AXI_RREADY  = 1'b0;
        gpio_in       = 32'h0000_0000;

        $display("============================================================");
        $display(" TB: axi_apb_peripheral_subsystem (All APB Peripherals)");
        $display("============================================================");

        repeat (4) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        @(posedge clk);

        // 1. GPIO (0x1000_1000)
        axi_write(32'h1000_1000, 32'hA5A5_1234, 4'hF, wr_resp);
        axi_write(32'h1000_1004, 32'hFFFF_000F, 4'hF, wr_resp);
        axi_write(32'h1000_100C, 32'hCAFE_0001, 4'hF, wr_resp);
        check_eq(gpio_out,  32'hA5A5_1234, "GPIO_OUT");
        check_eq(gpio_oe,   32'hFFFF_000F, "GPIO_OE");
        check_eq(debug_out, 32'hCAFE_0001, "GPIO_DEBUG_OUT");

        // GPIO input sync + rising-edge IRQ -> PLIC ID 1
        axi_write(32'h1000_1018, 32'h0000_0001, 4'hF, wr_resp);
        axi_write(32'h1000_1010, 32'h0000_0001, 4'hF, wr_resp);
        gpio_in = 32'h0000_0001;
        repeat (4) @(posedge clk);
        axi_read(32'h1000_1008, rd_val, rd_resp);
        check_eq(rd_val, 32'h0000_0001, "GPIO_IN_SYNC");

        // 2. Timer (0x1000_0000) -> PLIC ID 2
        axi_write(32'h1000_0008, 32'd8, 4'hF, wr_resp);
        axi_write(32'h1000_0000, 32'd3, 4'hF, wr_resp);
        repeat (12) @(posedge clk);
        axi_read(32'h1000_000C, rd_val, rd_resp);
        check_eq(rd_val, 32'd1, "TIMER_EXPIRE_STATUS");

        // 3. PLIC (0x1000_6000 low & 0x1020_6000 context-0)
        axi_write(32'h1000_6004, 32'd3, 4'hF, wr_resp);
        axi_write(32'h1000_6008, 32'd5, 4'hF, wr_resp);
        axi_write(32'h1000_8000, 32'h0000_0006, 4'hF, wr_resp);
        axi_write(32'h1020_6000, 32'd2, 4'hF, wr_resp);
        repeat (2) @(posedge clk);
        check_eq({31'd0, machine_external_irq}, 32'd1, "PLIC_MEIP_ASSERT");

        axi_read(32'h1020_6004, rd_val, rd_resp);
        check_eq(rd_val, 32'd2, "PLIC_CLAIM_TIMER_ID2");
        axi_write(32'h1000_0000, 32'd0, 4'hF, wr_resp);
        axi_write(32'h1000_000C, 32'd1, 4'hF, wr_resp);
        axi_write(32'h1020_6004, 32'd2, 4'hF, wr_resp);

        axi_read(32'h1020_6004, rd_val, rd_resp);
        check_eq(rd_val, 32'd1, "PLIC_CLAIM_GPIO_ID1");
        axi_write(32'h1000_1014, 32'd1, 4'hF, wr_resp);
        axi_write(32'h1020_6004, 32'd1, 4'hF, wr_resp);
        repeat (2) @(posedge clk);
        check_eq({31'd0, machine_external_irq}, 32'd0, "PLIC_MEIP_CLEAR");

        // 4. SPI Master Loopback (0x1000_2000)
        axi_write(32'h1000_2010, 32'd2, 4'hF, wr_resp);
        axi_write(32'h1000_2008, 32'h0000_00A5, 4'hF, wr_resp);
        axi_write(32'h1000_2000, 32'd1, 4'hF, wr_resp);
        rd_val = 32'd0;
        for (poll_i = 0; poll_i < 60 && !rd_val[1]; poll_i = poll_i + 1) begin
            axi_read(32'h1000_2004, rd_val, rd_resp);
        end
        check_eq({31'd0, rd_val[1]}, 32'd1, "SPI_DONE");
        axi_read(32'h1000_200C, rd_val, rd_resp);
        check_eq(rd_val, 32'h0000_00A5, "SPI_LOOPBACK_RX");

        // 5. UART0 (0x1000_3000) & UART1 (0x1000_4000)
        axi_write(32'h1000_301C, 32'h0000_005A, 4'hF, wr_resp);
        axi_read (32'h1000_301C, rd_val, rd_resp);
        check_eq(rd_val, 32'h0000_005A, "UART0_SCR");

        axi_write(32'h1000_401C, 32'h0000_00C3, 4'hF, wr_resp);
        axi_read (32'h1000_401C, rd_val, rd_resp);
        check_eq(rd_val, 32'h0000_00C3, "UART1_SCR");

        axi_write(32'h1000_301C, 32'h0000_9900, 4'b0010, wr_resp);
        check_eq({30'd0, wr_resp}, 32'd2, "UART0_NO_LANE0_SLVERR");

        // 6. CLINT (0x1000_5000)
        axi_read(32'h1000_5018, rd_val, rd_resp);
        check_eq(rd_val, 32'd25_000_000, "CLINT_FREQ_HZ");

        axi_write(32'h1000_5000, 32'd1, 4'hF, wr_resp);
        check_eq({31'd0, software_irq}, 32'd1, "CLINT_MSIP_SET");
        axi_write(32'h1000_5000, 32'd0, 4'hF, wr_resp);
        check_eq({31'd0, software_irq}, 32'd0, "CLINT_MSIP_CLR");

        axi_write(32'h1000_500C, 32'd0, 4'hF, wr_resp);
        axi_write(32'h1000_5008, 32'd1, 4'hF, wr_resp);
        repeat (2) @(posedge clk);
        check_eq({31'd0, clint_timer_irq}, 32'd1, "CLINT_MTIP_SET");
        axi_write(32'h1000_500C, 32'hFFFF_FFFF, 4'hF, wr_resp);
        repeat (2) @(posedge clk);
        check_eq({31'd0, clint_timer_irq}, 32'd0, "CLINT_MTIP_CLR");

        // 7. Unmapped APB address returns SLVERR
        axi_read(32'h1000_9000, rd_val, rd_resp);
        check_eq({30'd0, rd_resp}, 32'd2, "APB_UNMAPPED_SLVERR");

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_axi_apb_peripheral_subsystem: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_axi_apb_peripheral_subsystem FAILED");
        $finish;
    end
endmodule
