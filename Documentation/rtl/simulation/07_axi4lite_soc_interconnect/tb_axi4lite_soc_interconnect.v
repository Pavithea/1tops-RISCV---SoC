`timescale 1ns/1fs

module mock_axi_slave #(
    parameter [31:0] TAG = 32'h0000_0000
)(
    input             clk,
    input             rst,
    input      [31:0] AWADDR,
    input             AWVALID,
    output reg        AWREADY,
    input      [31:0] WDATA,
    input      [ 3:0] WSTRB,
    input             WVALID,
    output reg        WREADY,
    output reg [ 1:0] BRESP,
    output reg        BVALID,
    input             BREADY,
    input      [31:0] ARADDR,
    input             ARVALID,
    output reg        ARREADY,
    output reg [31:0] RDATA,
    output reg [ 1:0] RRESP,
    output reg        RVALID,
    input             RREADY
);
    reg [31:0] last_wr_data;
    reg [31:0] last_wr_addr;
    reg        aw_seen, w_seen;

    always @(posedge clk) begin
        if (rst) begin
            AWREADY      <= 1'b0;
            WREADY       <= 1'b0;
            BVALID       <= 1'b0;
            BRESP        <= 2'b00;
            ARREADY      <= 1'b0;
            RVALID       <= 1'b0;
            RDATA        <= 32'd0;
            RRESP        <= 2'b00;
            aw_seen      <= 1'b0;
            w_seen       <= 1'b0;
            last_wr_data <= 32'd0;
            last_wr_addr <= 32'd0;
        end else begin
            AWREADY <= !BVALID && !aw_seen;
            WREADY  <= !BVALID && !w_seen;
            ARREADY <= !RVALID;

            if (AWVALID && AWREADY) begin
                aw_seen      <= 1'b1;
                last_wr_addr <= AWADDR;
                AWREADY      <= 1'b0;
            end
            if (WVALID && WREADY) begin
                w_seen       <= 1'b1;
                last_wr_data <= WDATA;
                WREADY       <= 1'b0;
            end
            if ((aw_seen || (AWVALID && AWREADY)) && (w_seen || (WVALID && WREADY)) && !BVALID) begin
                BVALID  <= 1'b1;
                BRESP   <= 2'b00;
                aw_seen <= 1'b0;
                w_seen  <= 1'b0;
            end else if (BVALID && BREADY) begin
                BVALID <= 1'b0;
            end

            if (ARVALID && ARREADY) begin
                RVALID  <= 1'b1;
                RRESP   <= 2'b00;
                RDATA   <= TAG | (ARADDR & 32'h0000_FFFF);
                ARREADY <= 1'b0;
            end else if (RVALID && RREADY) begin
                RVALID <= 1'b0;
            end
        end
    end
endmodule

module tb_axi4lite_soc_interconnect;

    reg         clk, rst;
    reg  [31:0] M_AWADDR, M_WDATA, M_ARADDR;
    reg  [ 3:0] M_WSTRB;
    reg         M_AWVALID, M_WVALID, M_BREADY, M_ARVALID, M_RREADY;
    wire        M_AWREADY, M_WREADY, M_BVALID, M_ARREADY, M_RVALID;
    wire [ 1:0] M_BRESP, M_RRESP;
    wire [31:0] M_RDATA;

    wire [31:0] S0_AWADDR, S0_WDATA, S0_ARADDR, S0_RDATA;
    wire [ 3:0] S0_WSTRB;
    wire [ 1:0] S0_BRESP, S0_RRESP;
    wire S0_AWVALID, S0_AWREADY, S0_WVALID, S0_WREADY, S0_BVALID, S0_BREADY, S0_ARVALID, S0_ARREADY, S0_RVALID, S0_RREADY;

    wire [31:0] S1_AWADDR, S1_WDATA, S1_ARADDR, S1_RDATA;
    wire [ 3:0] S1_WSTRB;
    wire [ 1:0] S1_BRESP, S1_RRESP;
    wire S1_AWVALID, S1_AWREADY, S1_WVALID, S1_WREADY, S1_BVALID, S1_BREADY, S1_ARVALID, S1_ARREADY, S1_RVALID, S1_RREADY;

    wire [31:0] S2_AWADDR, S2_WDATA, S2_ARADDR, S2_RDATA;
    wire [ 3:0] S2_WSTRB;
    wire [ 1:0] S2_BRESP, S2_RRESP;
    wire S2_AWVALID, S2_AWREADY, S2_WVALID, S2_WREADY, S2_BVALID, S2_BREADY, S2_ARVALID, S2_ARREADY, S2_RVALID, S2_RREADY;

    wire [31:0] S3_AWADDR, S3_WDATA, S3_ARADDR, S3_RDATA;
    wire [ 3:0] S3_WSTRB;
    wire [ 1:0] S3_BRESP, S3_RRESP;
    wire S3_AWVALID, S3_AWREADY, S3_WVALID, S3_WREADY, S3_BVALID, S3_BREADY, S3_ARVALID, S3_ARREADY, S3_RVALID, S3_RREADY;

    integer pass_cnt, fail_cnt;

    axi4lite_soc_interconnect dut (
        .clk(clk), .rst(rst),
        .M_AWADDR(M_AWADDR), .M_AWVALID(M_AWVALID), .M_AWREADY(M_AWREADY),
        .M_WDATA(M_WDATA), .M_WSTRB(M_WSTRB), .M_WVALID(M_WVALID), .M_WREADY(M_WREADY),
        .M_BRESP(M_BRESP), .M_BVALID(M_BVALID), .M_BREADY(M_BREADY),
        .M_ARADDR(M_ARADDR), .M_ARVALID(M_ARVALID), .M_ARREADY(M_ARREADY),
        .M_RDATA(M_RDATA), .M_RRESP(M_RRESP), .M_RVALID(M_RVALID), .M_RREADY(M_RREADY),
        .S0_AWADDR(S0_AWADDR), .S0_AWVALID(S0_AWVALID), .S0_AWREADY(S0_AWREADY),
        .S0_WDATA(S0_WDATA), .S0_WSTRB(S0_WSTRB), .S0_WVALID(S0_WVALID), .S0_WREADY(S0_WREADY),
        .S0_BRESP(S0_BRESP), .S0_BVALID(S0_BVALID), .S0_BREADY(S0_BREADY),
        .S0_ARADDR(S0_ARADDR), .S0_ARVALID(S0_ARVALID), .S0_ARREADY(S0_ARREADY),
        .S0_RDATA(S0_RDATA), .S0_RRESP(S0_RRESP), .S0_RVALID(S0_RVALID), .S0_RREADY(S0_RREADY),
        .S1_AWADDR(S1_AWADDR), .S1_AWVALID(S1_AWVALID), .S1_AWREADY(S1_AWREADY),
        .S1_WDATA(S1_WDATA), .S1_WSTRB(S1_WSTRB), .S1_WVALID(S1_WVALID), .S1_WREADY(S1_WREADY),
        .S1_BRESP(S1_BRESP), .S1_BVALID(S1_BVALID), .S1_BREADY(S1_BREADY),
        .S1_ARADDR(S1_ARADDR), .S1_ARVALID(S1_ARVALID), .S1_ARREADY(S1_ARREADY),
        .S1_RDATA(S1_RDATA), .S1_RRESP(S1_RRESP), .S1_RVALID(S1_RVALID), .S1_RREADY(S1_RREADY),
        .S2_AWADDR(S2_AWADDR), .S2_AWVALID(S2_AWVALID), .S2_AWREADY(S2_AWREADY),
        .S2_WDATA(S2_WDATA), .S2_WSTRB(S2_WSTRB), .S2_WVALID(S2_WVALID), .S2_WREADY(S2_WREADY),
        .S2_BRESP(S2_BRESP), .S2_BVALID(S2_BVALID), .S2_BREADY(S2_BREADY),
        .S2_ARADDR(S2_ARADDR), .S2_ARVALID(S2_ARVALID), .S2_ARREADY(S2_ARREADY),
        .S2_RDATA(S2_RDATA), .S2_RRESP(S2_RRESP), .S2_RVALID(S2_RVALID), .S2_RREADY(S2_RREADY),
        .S3_AWADDR(S3_AWADDR), .S3_AWVALID(S3_AWVALID), .S3_AWREADY(S3_AWREADY),
        .S3_WDATA(S3_WDATA), .S3_WSTRB(S3_WSTRB), .S3_WVALID(S3_WVALID), .S3_WREADY(S3_WREADY),
        .S3_BRESP(S3_BRESP), .S3_BVALID(S3_BVALID), .S3_BREADY(S3_BREADY),
        .S3_ARADDR(S3_ARADDR), .S3_ARVALID(S3_ARVALID), .S3_ARREADY(S3_ARREADY),
        .S3_RDATA(S3_RDATA), .S3_RRESP(S3_RRESP), .S3_RVALID(S3_RVALID), .S3_RREADY(S3_RREADY)
    );

    mock_axi_slave #(.TAG(32'hA000_0000)) u_s0 (clk,rst,S0_AWADDR,S0_AWVALID,S0_AWREADY,S0_WDATA,S0_WSTRB,S0_WVALID,S0_WREADY,S0_BRESP,S0_BVALID,S0_BREADY,S0_ARADDR,S0_ARVALID,S0_ARREADY,S0_RDATA,S0_RRESP,S0_RVALID,S0_RREADY);
    mock_axi_slave #(.TAG(32'hB100_0000)) u_s1 (clk,rst,S1_AWADDR,S1_AWVALID,S1_AWREADY,S1_WDATA,S1_WSTRB,S1_WVALID,S1_WREADY,S1_BRESP,S1_BVALID,S1_BREADY,S1_ARADDR,S1_ARVALID,S1_ARREADY,S1_RDATA,S1_RRESP,S1_RVALID,S1_RREADY);
    mock_axi_slave #(.TAG(32'hC200_0000)) u_s2 (clk,rst,S2_AWADDR,S2_AWVALID,S2_AWREADY,S2_WDATA,S2_WSTRB,S2_WVALID,S2_WREADY,S2_BRESP,S2_BVALID,S2_BREADY,S2_ARADDR,S2_ARVALID,S2_ARREADY,S2_RDATA,S2_RRESP,S2_RVALID,S2_RREADY);
    mock_axi_slave #(.TAG(32'hD300_0000)) u_s3 (clk,rst,S3_AWADDR,S3_AWVALID,S3_AWREADY,S3_WDATA,S3_WSTRB,S3_WVALID,S3_WREADY,S3_BRESP,S3_BVALID,S3_BREADY,S3_ARADDR,S3_ARVALID,S3_ARREADY,S3_RDATA,S3_RRESP,S3_RVALID,S3_RREADY);

    initial clk = 1'b0;
    always #10 clk = ~clk;

    task check_read;
        input [31:0] addr;
        input [31:0] exp_data;
        input [ 1:0] exp_resp;
        input [8*32-1:0] label;
        begin
            @(negedge clk);
            M_ARADDR  = addr;
            M_ARVALID = 1'b1;
            M_RREADY  = 1'b1;
            #1;
            while (!M_ARREADY) begin @(negedge clk); #1; end
            @(posedge clk);
            @(negedge clk);
            M_ARVALID = 1'b0;

            while (!M_RVALID) @(negedge clk);
            if (M_RDATA === exp_data && M_RRESP === exp_resp) begin
                $display("[PASS] %0s | addr=0x%08h rdata=0x%08h rresp=%b", label, addr, M_RDATA, M_RRESP);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | addr=0x%08h exp=(0x%08h,%b) got=(0x%08h,%b)",
                         label, addr, exp_data, exp_resp, M_RDATA, M_RRESP);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            @(negedge clk);
            M_RREADY = 1'b0;
        end
    endtask

    task check_write;
        input [31:0] addr;
        input [31:0] data;
        input [ 1:0] exp_resp;
        input [8*32-1:0] label;
        reg aw_sent, w_sent, aw_now, w_now;
        begin
            @(negedge clk);
            M_AWADDR  = addr;
            M_AWVALID = 1'b1;
            M_WDATA   = data;
            M_WSTRB   = 4'hF;
            M_WVALID  = 1'b1;
            M_BREADY  = 1'b1;
            aw_sent = 1'b0; w_sent = 1'b0;
            while (!aw_sent || !w_sent) begin
                #1;
                aw_now = M_AWVALID && M_AWREADY;
                w_now  = M_WVALID  && M_WREADY;
                @(posedge clk);
                @(negedge clk);
                if (aw_now) begin M_AWVALID = 1'b0; aw_sent = 1'b1; end
                if (w_now)  begin M_WVALID  = 1'b0; w_sent  = 1'b1; end
            end

            while (!M_BVALID) @(negedge clk);
            if (M_BRESP === exp_resp) begin
                $display("[PASS] %0s | addr=0x%08h bresp=%b", label, addr, M_BRESP);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | addr=0x%08h exp=%b got=%b", label, addr, exp_resp, M_BRESP);
                fail_cnt = fail_cnt + 1;
            end
            @(posedge clk);
            @(negedge clk);
            M_BREADY = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("tb_axi4lite_soc_interconnect.vcd");
        $dumpvars(0, tb_axi4lite_soc_interconnect);

        pass_cnt = 0; fail_cnt = 0;
        rst = 1'b1;
        M_AWADDR = 0; M_AWVALID = 0; M_WDATA = 0; M_WSTRB = 0; M_WVALID = 0; M_BREADY = 0;
        M_ARADDR = 0; M_ARVALID = 0; M_RREADY = 0;

        $display("============================================================");
        $display(" TB: axi4lite_soc_interconnect (1M x 4S Address Decode)");
        $display("============================================================");

        repeat (3) @(posedge clk);
        @(negedge clk); rst = 1'b0; @(posedge clk);

        check_read (32'h0000_0000, 32'hA000_0000, 2'b00, "S0_BASE");
        check_read (32'h0000_0FFC, 32'hA000_0FFC, 2'b00, "S0_TOP");
        check_read (32'h0000_1000, 32'h0000_0000, 2'b10, "S0_OOB_ERR");

        check_read (32'h0001_0000, 32'hB100_0000, 2'b00, "S1_BASE");
        check_read (32'h0001_3FFC, 32'hB100_3FFC, 2'b00, "S1_TOP");
        check_write(32'h0001_1234, 32'h5555_AAAA, 2'b00, "S1_WR_OK");
        check_write(32'h0001_4000, 32'h5555_AAAA, 2'b10, "S1_OOB_WR_ERR");

        check_read (32'h0002_0000, 32'hC200_0000, 2'b00, "S2_BASE");
        check_read (32'h0002_3FFC, 32'hC200_3FFC, 2'b00, "S2_TOP");
        check_write(32'h0002_2000, 32'h1234_5678, 2'b00, "S2_WR_OK");
        check_read (32'h0002_4000, 32'h0000_0000, 2'b10, "S2_OOB_ERR");

        check_read (32'h1000_0000, 32'hD300_0000, 2'b00, "S3_LOW_BASE");
        check_read (32'h1000_AFFC, 32'hD300_AFFC, 2'b00, "S3_LOW_TOP");
        check_read (32'h1000_B000, 32'h0000_0000, 2'b10, "S3_GAP_ERR");
        check_read (32'h1020_6000, 32'hD300_6000, 2'b00, "S3_PLIC_THRESH");
        check_read (32'h1020_6004, 32'hD300_6004, 2'b00, "S3_PLIC_CLAIM");
        check_write(32'h1020_6004, 32'd1,         2'b00, "S3_PLIC_COMPLETE");
        check_read (32'h1020_6008, 32'h0000_0000, 2'b10, "S3_PLIC_OOB_ERR");

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_axi4lite_soc_interconnect: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_axi4lite_soc_interconnect FAILED");
        $finish;
    end
endmodule
