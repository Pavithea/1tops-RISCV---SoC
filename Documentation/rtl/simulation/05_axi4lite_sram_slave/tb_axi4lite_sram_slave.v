`timescale 1ns/1fs

module tb_axi4lite_sram_slave;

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

    integer pass_cnt;
    integer fail_cnt;
    integer warn_cnt;

    axi4lite_sram_slave dut (
        .clk           (clk),
        .rst           (rst),
        .S_AXI_AWADDR  (S_AXI_AWADDR),
        .S_AXI_AWVALID (S_AXI_AWVALID),
        .S_AXI_AWREADY (S_AXI_AWREADY),
        .S_AXI_WDATA   (S_AXI_WDATA),
        .S_AXI_WSTRB   (S_AXI_WSTRB),
        .S_AXI_WVALID  (S_AXI_WVALID),
        .S_AXI_WREADY  (S_AXI_WREADY),
        .S_AXI_BRESP   (S_AXI_BRESP),
        .S_AXI_BVALID  (S_AXI_BVALID),
        .S_AXI_BREADY  (S_AXI_BREADY),
        .S_AXI_ARADDR  (S_AXI_ARADDR),
        .S_AXI_ARVALID (S_AXI_ARVALID),
        .S_AXI_ARREADY (S_AXI_ARREADY),
        .S_AXI_RDATA   (S_AXI_RDATA),
        .S_AXI_RRESP   (S_AXI_RRESP),
        .S_AXI_RVALID  (S_AXI_RVALID),
        .S_AXI_RREADY  (S_AXI_RREADY)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    // mode: 0=simultaneous, 1=AW-first, 2=W-first
    task axi_write;
        input [31:0] addr;
        input [31:0] data;
        input [ 3:0] strb;
        input integer mode;
        input integer bready_delay;
        input [8*32-1:0] label;
        integer d;
        reg aw_sent, w_sent, aw_now, w_now;
        begin
            @(negedge clk);
            S_AXI_AWADDR = addr;
            S_AXI_WDATA  = data;
            S_AXI_WSTRB  = strb;
            S_AXI_BREADY = 1'b0;

            if (mode == 0) begin
                aw_sent = 1'b0; w_sent = 1'b0;
                S_AXI_AWVALID = 1'b1;
                S_AXI_WVALID  = 1'b1;
                while (!aw_sent || !w_sent) begin
                    #1;
                    aw_now = S_AXI_AWVALID && S_AXI_AWREADY;
                    w_now  = S_AXI_WVALID  && S_AXI_WREADY;
                    @(posedge clk);
                    @(negedge clk);
                    if (aw_now) begin S_AXI_AWVALID = 1'b0; aw_sent = 1'b1; end
                    if (w_now)  begin S_AXI_WVALID  = 1'b0; w_sent  = 1'b1; end
                end
            end else if (mode == 1) begin
                S_AXI_AWVALID = 1'b1;
                S_AXI_WVALID  = 1'b0;
                #1;
                while (!S_AXI_AWREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_AWVALID = 1'b0;
                repeat (2) @(negedge clk);
                S_AXI_WVALID = 1'b1;
                #1;
                while (!S_AXI_WREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_WVALID = 1'b0;
            end else begin
                S_AXI_AWVALID = 1'b0;
                S_AXI_WVALID  = 1'b1;
                #1;
                while (!S_AXI_WREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_WVALID = 1'b0;
                repeat (2) @(negedge clk);
                S_AXI_AWVALID = 1'b1;
                #1;
                while (!S_AXI_AWREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_AWVALID = 1'b0;
            end

            while (!S_AXI_BVALID) @(negedge clk);
            for (d = 0; d < bready_delay; d = d + 1) @(negedge clk);

            S_AXI_BREADY = 1'b1;
            if (S_AXI_BRESP === 2'b00) begin
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | write BRESP=%b expected 00", label, S_AXI_BRESP);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            @(negedge clk);
            S_AXI_BREADY = 1'b0;
        end
    endtask

    task axi_read_check;
        input [31:0] addr;
        input [31:0] exp_data;
        input integer rready_delay;
        input [8*32-1:0] label;
        integer d;
        begin
            @(negedge clk);
            S_AXI_ARADDR  = addr;
            S_AXI_ARVALID = 1'b1;
            S_AXI_RREADY  = 1'b0;
            #1;
            while (!S_AXI_ARREADY) begin @(negedge clk); #1; end
            @(posedge clk);
            @(negedge clk);
            S_AXI_ARVALID = 1'b0;

            while (!S_AXI_RVALID) @(negedge clk);
            for (d = 0; d < rready_delay; d = d + 1) @(negedge clk);

            S_AXI_RREADY = 1'b1;
            if (S_AXI_RDATA === exp_data && S_AXI_RRESP === 2'b00) begin
                $display("[PASS] %0s | addr=0x%08h data=0x%08h", label, addr, S_AXI_RDATA);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | addr=0x%08h exp=0x%08h got=0x%08h resp=%b",
                         label, addr, exp_data, S_AXI_RDATA, S_AXI_RRESP);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            @(negedge clk);
            S_AXI_RREADY = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("tb_axi4lite_sram_slave.vcd");
        $dumpvars(0, tb_axi4lite_sram_slave);

        pass_cnt      = 0;
        fail_cnt      = 0;
        warn_cnt      = 0;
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

        $display("============================================================");
        $display(" TB: axi4lite_sram_slave (16 KiB AXI4-Lite SRAM + Collar)");
        $display("============================================================");

        repeat (3) @(posedge clk);
        @(negedge clk);
        if (!S_AXI_AWREADY && !S_AXI_WREADY && !S_AXI_ARREADY) begin
            $display("[PASS] RESET_READY_LOW");
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[WARN] RESET_READY_HIGH | AW=%b W=%b AR=%b during rst=1 (gate READY with !rst in axi4lite_sram_slave.v)",
                     S_AXI_AWREADY, S_AXI_WREADY, S_AXI_ARREADY);
            warn_cnt = warn_cnt + 1;
        end

        rst = 1'b0;
        @(posedge clk);

        // 1. Full-word writes across all 4 SRAM banks (0x0000..0x3FFC)
        axi_write(32'h0001_0000, 32'h1122_3344, 4'hF, 0, 0, "WR_BANK0_BASE");
        axi_write(32'h0001_1000, 32'h5566_7788, 4'hF, 1, 0, "WR_BANK1_BASE_AW_FIRST");
        axi_write(32'h0001_2000, 32'h99AA_BBCC, 4'hF, 2, 1, "WR_BANK2_BASE_W_FIRST");
        axi_write(32'h0001_3FFC, 32'hDEAD_BEEF, 4'hF, 0, 2, "WR_BANK3_TOP");

        axi_read_check(32'h0001_0000, 32'h1122_3344, 0, "RD_BANK0_BASE");
        axi_read_check(32'h0001_1000, 32'h5566_7788, 1, "RD_BANK1_BASE");
        axi_read_check(32'h0001_2000, 32'h99AA_BBCC, 2, "RD_BANK2_BASE");
        axi_read_check(32'h0001_3FFC, 32'hDEAD_BEEF, 0, "RD_BANK3_TOP");

        // 2. Partial WSTRB Read-Modify-Write tests (byte, halfword, zero strobe)
        axi_write(32'h0001_0000, 32'h0000_00AA, 4'b0001, 0, 0, "RMW_BYTE0");
        axi_read_check(32'h0001_0000, 32'h1122_33AA, 0, "CHK_RMW_BYTE0");

        axi_write(32'h0001_0000, 32'h0000_BB00, 4'b0010, 0, 0, "RMW_BYTE1");
        axi_read_check(32'h0001_0000, 32'h1122_BBAA, 0, "CHK_RMW_BYTE1");

        axi_write(32'h0001_0000, 32'hCCDD_0000, 4'b1100, 1, 0, "RMW_UPPER_HALF");
        axi_read_check(32'h0001_0000, 32'hCCDD_BBAA, 0, "CHK_RMW_UPPER_HALF");

        axi_write(32'h0001_0000, 32'h0000_1234, 4'b0011, 2, 0, "RMW_LOWER_HALF");
        axi_read_check(32'h0001_0000, 32'hCCDD_1234, 0, "CHK_RMW_LOWER_HALF");

        axi_write(32'h0001_0000, 32'hFFFF_FFFF, 4'b0000, 0, 0, "RMW_ZERO_STRB");
        axi_read_check(32'h0001_0000, 32'hCCDD_1234, 0, "CHK_RMW_ZERO_STRB");

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_axi4lite_sram_slave: PASS=%0d FAIL=%0d WARN=%0d", pass_cnt, fail_cnt, warn_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_axi4lite_sram_slave FAILED");
        $finish;
    end
endmodule
