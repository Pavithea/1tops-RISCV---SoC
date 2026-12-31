`timescale 1ns/1fs

module tb_axi4lite_boot_rom;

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

    axi4lite_boot_rom dut (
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

    task axi_read_check;
        input [31:0] addr;
        input [31:0] exp_data;
        input [ 1:0] exp_resp;
        input integer rready_delay;
        input [8*32-1:0] label;
        integer d;
        begin
            @(negedge clk);
            S_AXI_ARADDR  = addr;
            S_AXI_ARVALID = 1'b1;
            S_AXI_RREADY  = 1'b0;
            #1;
            while (!S_AXI_ARREADY) begin
                @(negedge clk);
                #1;
            end
            @(posedge clk);
            @(negedge clk);
            S_AXI_ARVALID = 1'b0;

            while (!S_AXI_RVALID) @(negedge clk);
            for (d = 0; d < rready_delay; d = d + 1) @(negedge clk);

            S_AXI_RREADY = 1'b1;
            if (S_AXI_RDATA === exp_data && S_AXI_RRESP === exp_resp) begin
                $display("[PASS] %0s | addr=0x%08h rdata=0x%08h rresp=%b", label, addr, S_AXI_RDATA, S_AXI_RRESP);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | addr=0x%08h exp=(0x%08h,%b) got=(0x%08h,%b)",
                         label, addr, exp_data, exp_resp, S_AXI_RDATA, S_AXI_RRESP);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            @(negedge clk);
            S_AXI_RREADY = 1'b0;
        end
    endtask

    // mode: 0=simultaneous, 1=AW-first, 2=W-first
    task axi_write_expect_slverr;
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
            if (S_AXI_BRESP === 2'b10) begin
                $display("[PASS] %0s | write rejected with SLVERR (bresp=%b)", label, S_AXI_BRESP);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | exp bresp=10 got=%b", label, S_AXI_BRESP);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            @(negedge clk);
            S_AXI_BREADY = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("tb_axi4lite_boot_rom.vcd");
        $dumpvars(0, tb_axi4lite_boot_rom);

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

        $display("============================================================");
        $display(" TB: axi4lite_boot_rom (4 KiB Read-Only AXI4-Lite Boot ROM)");
        $display("============================================================");

        repeat (3) @(posedge clk);
        @(negedge clk);
        if (!S_AXI_AWREADY && !S_AXI_WREADY && !S_AXI_ARREADY) begin
            $display("[PASS] RESET_READY_LOW");
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] RESET_READY_LOW | AW=%b W=%b AR=%b", S_AXI_AWREADY, S_AXI_WREADY, S_AXI_ARREADY);
            fail_cnt = fail_cnt + 1;
        end

        rst = 1'b0;
        @(posedge clk);

        // 1. Verify boot vector words + NOP fill
        axi_read_check(32'h0000_0000, 32'h0002_4137, 2'b00, 0, "ROM_WORD_0_LUI_SP");
        axi_read_check(32'h0000_0004, 32'h0001_02B7, 2'b00, 0, "ROM_WORD_1_LUI_T0");
        axi_read_check(32'h0000_0008, 32'h0002_8067, 2'b00, 2, "ROM_WORD_2_JALR_STALL");
        axi_read_check(32'h0000_000C, 32'h0000_0013, 2'b00, 0, "ROM_WORD_3_NOP");
        axi_read_check(32'h0000_0FFC, 32'h0000_0013, 2'b00, 0, "ROM_WORD_TOP_NOP");

        // 2. Verify write rejection (simultaneous, AW-first, W-first + BREADY stall)
        axi_write_expect_slverr(32'h0000_0000, 32'hDEAD_BEEF, 4'hF, 0, 0, "WR_SIMUL_SLVERR");
        axi_write_expect_slverr(32'h0000_0004, 32'h1234_5678, 4'hF, 1, 2, "WR_AW_FIRST_SLVERR");
        axi_write_expect_slverr(32'h0000_0008, 32'hAABB_CCDD, 4'hF, 2, 1, "WR_W_FIRST_SLVERR");

        // 3. Verify ROM contents unchanged after write attempts
        axi_read_check(32'h0000_0000, 32'h0002_4137, 2'b00, 0, "ROM_UNCHANGED_0");

        // 4. Simultaneous AW+W+AR: write takes priority, AR waits until IDLE
        @(negedge clk);
        S_AXI_AWADDR  = 32'h0000_0000;
        S_AXI_AWVALID = 1'b1;
        S_AXI_WDATA   = 32'hCAFE_0000;
        S_AXI_WSTRB   = 4'hF;
        S_AXI_WVALID  = 1'b1;
        S_AXI_ARADDR  = 32'h0000_0004;
        S_AXI_ARVALID = 1'b1;
        S_AXI_BREADY  = 1'b1;
        S_AXI_RREADY  = 1'b1;
        #1;
        if (S_AXI_ARREADY === 1'b0) begin
            $display("[PASS] SIMUL_WR_PRIO | ARREADY blocked while AW/W valid");
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] SIMUL_WR_PRIO | ARREADY=%b should be 0", S_AXI_ARREADY);
            fail_cnt = fail_cnt + 1;
        end
        @(posedge clk); // AW+W handshake
        @(negedge clk);
        S_AXI_AWVALID = 1'b0;
        S_AXI_WVALID  = 1'b0;

        while (!S_AXI_BVALID) @(negedge clk);
        @(posedge clk); // B handshake
        @(negedge clk);
        S_AXI_BREADY = 1'b0;

        #1;
        while (!S_AXI_ARREADY) begin @(negedge clk); #1; end
        @(posedge clk); // AR handshake
        @(negedge clk);
        S_AXI_ARVALID = 1'b0;

        while (!S_AXI_RVALID) @(negedge clk);
        if (S_AXI_RDATA === 32'h0001_02B7 && S_AXI_RRESP === 2'b00) begin
            $display("[PASS] SIMUL_AR_AFTER_WR | rdata=0x%08h", S_AXI_RDATA);
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] SIMUL_AR_AFTER_WR | got 0x%08h resp=%b", S_AXI_RDATA, S_AXI_RRESP);
            fail_cnt = fail_cnt + 1;
        end
        @(posedge clk);
        @(negedge clk);
        S_AXI_RREADY = 1'b0;

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_axi4lite_boot_rom: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_axi4lite_boot_rom FAILED");
        $finish;
    end
endmodule
