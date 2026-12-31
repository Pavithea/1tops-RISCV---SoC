`timescale 1ns/1fs

module tb_rv32i_axi_master_wrapper;

    reg         clk, rst;
    reg         imem_req;
    reg  [31:0] imem_addr;
    wire        imem_ready;
    wire [31:0] imem_rdata;
    wire        imem_error;
    wire [31:0] imem_resp_addr;

    reg         dmem_req, dmem_wr;
    reg  [31:0] dmem_addr, dmem_wdata;
    reg  [ 2:0] dmem_acc_mode;
    wire        dmem_ready, dmem_error;
    wire [31:0] dmem_rdata;

    wire [31:0] M_AXI_AWADDR, M_AXI_WDATA, M_AXI_ARADDR;
    wire [ 3:0] M_AXI_WSTRB;
    wire        M_AXI_AWVALID, M_AXI_WVALID, M_AXI_BREADY, M_AXI_ARVALID, M_AXI_RREADY;
    reg         M_AXI_AWREADY, M_AXI_WREADY, M_AXI_BVALID, M_AXI_ARREADY, M_AXI_RVALID;
    reg  [ 1:0] M_AXI_BRESP, M_AXI_RRESP;
    reg  [31:0] M_AXI_RDATA;

    reg  [31:0] cap_awaddr, cap_wdata;
    reg  [ 3:0] cap_wstrb;
    reg         inject_err;
    reg         split_w_later;
    reg  [31:0] mock_read_word;

    integer pass_cnt, fail_cnt;

    rv32i_axi_master_wrapper dut (
        .clk            (clk),
        .rst            (rst),
        .imem_req       (imem_req),
        .imem_addr      (imem_addr),
        .imem_ready     (imem_ready),
        .imem_rdata     (imem_rdata),
        .imem_error     (imem_error),
        .imem_resp_addr (imem_resp_addr),
        .dmem_req       (dmem_req),
        .dmem_wr        (dmem_wr),
        .dmem_addr      (dmem_addr),
        .dmem_acc_mode  (dmem_acc_mode),
        .dmem_wdata     (dmem_wdata),
        .dmem_ready     (dmem_ready),
        .dmem_rdata     (dmem_rdata),
        .dmem_error     (dmem_error),
        .M_AXI_AWADDR   (M_AXI_AWADDR),
        .M_AXI_AWVALID  (M_AXI_AWVALID),
        .M_AXI_AWREADY  (M_AXI_AWREADY),
        .M_AXI_WDATA    (M_AXI_WDATA),
        .M_AXI_WSTRB    (M_AXI_WSTRB),
        .M_AXI_WVALID   (M_AXI_WVALID),
        .M_AXI_WREADY   (M_AXI_WREADY),
        .M_AXI_BRESP    (M_AXI_BRESP),
        .M_AXI_BVALID   (M_AXI_BVALID),
        .M_AXI_BREADY   (M_AXI_BREADY),
        .M_AXI_ARADDR   (M_AXI_ARADDR),
        .M_AXI_ARVALID  (M_AXI_ARVALID),
        .M_AXI_ARREADY  (M_AXI_ARREADY),
        .M_AXI_RDATA    (M_AXI_RDATA),
        .M_AXI_RRESP    (M_AXI_RRESP),
        .M_AXI_RVALID   (M_AXI_RVALID),
        .M_AXI_RREADY   (M_AXI_RREADY)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    reg aw_got, w_got;
    reg [1:0] w_delay_cnt;

    always @(posedge clk) begin
        if (rst) begin
            M_AXI_AWREADY <= 1'b0;
            M_AXI_WREADY  <= 1'b0;
            M_AXI_BVALID  <= 1'b0;
            M_AXI_BRESP   <= 2'b00;
            M_AXI_ARREADY <= 1'b0;
            M_AXI_RVALID  <= 1'b0;
            M_AXI_RDATA   <= 32'd0;
            M_AXI_RRESP   <= 2'b00;
            aw_got        <= 1'b0;
            w_got         <= 1'b0;
            w_delay_cnt   <= 2'd0;
        end else begin
            M_AXI_AWREADY <= !M_AXI_BVALID && !aw_got;
            if (split_w_later && M_AXI_WVALID && !w_got && (w_delay_cnt < 2'd2)) begin
                M_AXI_WREADY <= 1'b0;
                w_delay_cnt  <= w_delay_cnt + 2'd1;
            end else begin
                M_AXI_WREADY <= !M_AXI_BVALID && !w_got;
            end
            M_AXI_ARREADY <= !M_AXI_RVALID;

            if (M_AXI_AWVALID && M_AXI_AWREADY) begin
                aw_got        <= 1'b1;
                cap_awaddr    <= M_AXI_AWADDR;
                M_AXI_AWREADY <= 1'b0;
            end
            if (M_AXI_WVALID && M_AXI_WREADY) begin
                w_got        <= 1'b1;
                cap_wdata    <= M_AXI_WDATA;
                cap_wstrb    <= M_AXI_WSTRB;
                M_AXI_WREADY <= 1'b0;
            end

            if ((aw_got || (M_AXI_AWVALID && M_AXI_AWREADY)) &&
                (w_got  || (M_AXI_WVALID  && M_AXI_WREADY)) && !M_AXI_BVALID) begin
                M_AXI_BVALID <= 1'b1;
                M_AXI_BRESP  <= inject_err ? 2'b10 : 2'b00;
                aw_got       <= 1'b0;
                w_got        <= 1'b0;
                w_delay_cnt  <= 2'd0;
            end else if (M_AXI_BVALID && M_AXI_BREADY) begin
                M_AXI_BVALID <= 1'b0;
            end

            if (M_AXI_ARVALID && M_AXI_ARREADY) begin
                M_AXI_RVALID  <= 1'b1;
                M_AXI_RDATA   <= mock_read_word;
                M_AXI_RRESP   <= inject_err ? 2'b10 : 2'b00;
                M_AXI_ARREADY <= 1'b0;
            end else if (M_AXI_RVALID && M_AXI_RREADY) begin
                M_AXI_RVALID <= 1'b0;
            end
        end
    end

    task do_store_check;
        input [31:0] addr;
        input [ 2:0] mode;
        input [31:0] wdata;
        input [31:0] exp_axi_wdata;
        input [ 3:0] exp_wstrb;
        input        exp_err;
        input [8*32-1:0] label;
        begin
            @(negedge clk);
            dmem_req      = 1'b1;
            dmem_wr       = 1'b1;
            dmem_addr     = addr;
            dmem_acc_mode = mode;
            dmem_wdata    = wdata;
            while (!dmem_ready) @(negedge clk);
            if (cap_wdata === exp_axi_wdata && cap_wstrb === exp_wstrb && dmem_error === exp_err) begin
                $display("[PASS] %0s | wdata=0x%08h wstrb=%b err=%b", label, cap_wdata, cap_wstrb, dmem_error);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | exp=(0x%08h,%b,%b) got=(0x%08h,%b,%b)",
                         label, exp_axi_wdata, exp_wstrb, exp_err, cap_wdata, cap_wstrb, dmem_error);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk); // DMEM_DONE -> IDLE
            @(negedge clk);
            dmem_req = 1'b0;
            dmem_wr  = 1'b0;
        end
    endtask

    task do_load_check;
        input [31:0] addr;
        input [ 2:0] mode;
        input [31:0] raw_word;
        input [31:0] exp_rdata;
        input        exp_err;
        input [8*32-1:0] label;
        begin
            mock_read_word = raw_word;
            @(negedge clk);
            dmem_req      = 1'b1;
            dmem_wr       = 1'b0;
            dmem_addr     = addr;
            dmem_acc_mode = mode;
            while (!dmem_ready) @(negedge clk);
            if (dmem_rdata === exp_rdata && dmem_error === exp_err) begin
                $display("[PASS] %0s | rdata=0x%08h err=%b", label, dmem_rdata, dmem_error);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | exp=(0x%08h,%b) got=(0x%08h,%b)",
                         label, exp_rdata, exp_err, dmem_rdata, dmem_error);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk); // DMEM_DONE -> IDLE
            @(negedge clk);
            dmem_req = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("tb_rv32i_axi_master_wrapper.vcd");
        $dumpvars(0, tb_rv32i_axi_master_wrapper);

        pass_cnt = 0; fail_cnt = 0;
        rst = 1'b1;
        imem_req = 0; imem_addr = 0;
        dmem_req = 0; dmem_wr = 0; dmem_addr = 0; dmem_acc_mode = 0; dmem_wdata = 0;
        inject_err = 0; split_w_later = 0; mock_read_word = 32'h0;

        $display("============================================================");
        $display(" TB: rv32i_axi_master_wrapper (Core -> AXI4-Lite Master)");
        $display("============================================================");

        repeat (3) @(posedge clk);
        @(negedge clk); rst = 1'b0; @(posedge clk);

        // 1. Instruction fetch
        mock_read_word = 32'h0002_4137;
        @(negedge clk);
        imem_req  = 1'b1;
        imem_addr = 32'h0000_0000;
        while (!imem_ready) @(negedge clk);
        if (imem_rdata === 32'h0002_4137 && imem_resp_addr === 32'h0000_0000 && !imem_error) begin
            $display("[PASS] IMEM_FETCH | rdata=0x%08h resp_addr=0x%08h", imem_rdata, imem_resp_addr);
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] IMEM_FETCH | got rdata=0x%08h addr=0x%08h err=%b", imem_rdata, imem_resp_addr, imem_error);
            fail_cnt = fail_cnt + 1;
        end
        imem_req = 1'b0; // drop imem_req before next posedge (matches processor_soc ~imem_ready)
        @(posedge clk);

        // 2. Store alignment & WSTRB (SB, SH, SW + split AW/W)
        do_store_check(32'h0002_0000, 3'b010, 32'h1234_5678, 32'h1234_5678, 4'b1111, 1'b0, "SW");
        do_store_check(32'h0002_0000, 3'b001, 32'h0000_ABCD, 32'h0000_ABCD, 4'b0011, 1'b0, "SH_LO");
        do_store_check(32'h0002_0002, 3'b001, 32'h0000_ABCD, 32'hABCD_0000, 4'b1100, 1'b0, "SH_HI");
        split_w_later = 1'b1;
        do_store_check(32'h0002_0000, 3'b000, 32'h0000_005A, 32'h0000_005A, 4'b0001, 1'b0, "SB_LANE0_SPLIT");
        do_store_check(32'h0002_0001, 3'b000, 32'h0000_005A, 32'h0000_5A00, 4'b0010, 1'b0, "SB_LANE1_SPLIT");
        do_store_check(32'h0002_0002, 3'b000, 32'h0000_005A, 32'h005A_0000, 4'b0100, 1'b0, "SB_LANE2_SPLIT");
        do_store_check(32'h0002_0003, 3'b000, 32'h0000_005A, 32'h5A00_0000, 4'b1000, 1'b0, "SB_LANE3_SPLIT");
        split_w_later = 1'b0;

        // 3. Load formatting (LW, LH, LHU, LB, LBU)
        do_load_check(32'h0002_0000, 3'b010, 32'h80F1_7E92, 32'h80F1_7E92, 1'b0, "LW");
        do_load_check(32'h0002_0000, 3'b001, 32'h80F1_7E92, 32'h0000_7E92, 1'b0, "LH_POS");
        do_load_check(32'h0002_0002, 3'b001, 32'h80F1_7E92, 32'hFFFF_80F1, 1'b0, "LH_NEG");
        do_load_check(32'h0002_0002, 3'b100, 32'h80F1_7E92, 32'h0000_80F1, 1'b0, "LHU");
        do_load_check(32'h0002_0000, 3'b000, 32'h80F1_7E92, 32'hFFFF_FF92, 1'b0, "LB_LANE0_NEG");
        do_load_check(32'h0002_0001, 3'b000, 32'h80F1_7E92, 32'h0000_007E, 1'b0, "LB_LANE1_POS");
        do_load_check(32'h0002_0003, 3'b011, 32'h80F1_7E92, 32'h0000_0080, 1'b0, "LBU_LANE3");

        // 4. Error propagation (SLVERR -> dmem_error)
        inject_err = 1'b1;
        do_store_check(32'h0000_0000, 3'b010, 32'h1111_2222, 32'h1111_2222, 4'b1111, 1'b1, "STORE_SLVERR");
        do_load_check (32'hDEAD_0000, 3'b010, 32'h0000_0000, 32'h0000_0000, 1'b1, "LOAD_SLVERR");
        inject_err = 1'b0;

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_rv32i_axi_master_wrapper: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_rv32i_axi_master_wrapper FAILED");
        $finish;
    end
endmodule
