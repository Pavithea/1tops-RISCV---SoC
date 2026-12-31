`timescale 1ns/1fs

module tb_axi4lite_to_apb_bridge;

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

    wire [31:0] PADDR;
    wire        PSEL;
    wire        PENABLE;
    wire        PWRITE;
    wire [31:0] PWDATA;
    wire [ 3:0] PSTRB;
    reg  [31:0] PRDATA;
    reg         PREADY;
    reg         PSLVERR;

    integer pass_cnt;
    integer fail_cnt;

    reg [31:0] apb_regs [0:3];
    integer    wait_states_cfg;
    integer    wait_cnt;

    reg        prev_psel;
    reg        prev_penable;
    reg        prev_pready;
    reg [31:0] prev_paddr;
    reg        prev_pwrite;
    reg [31:0] prev_pwdata;
    reg [ 3:0] prev_pstrb;

    axi4lite_to_apb_bridge dut (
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
        .S_AXI_RREADY  (S_AXI_RREADY),
        .PADDR         (PADDR),
        .PSEL          (PSEL),
        .PENABLE       (PENABLE),
        .PWRITE        (PWRITE),
        .PWDATA        (PWDATA),
        .PSTRB         (PSTRB),
        .PRDATA        (PRDATA),
        .PREADY        (PREADY),
        .PSLVERR       (PSLVERR)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    always @(posedge clk) begin
        if (rst) begin
            wait_cnt    <= 0;
            apb_regs[0] <= 32'h0;
            apb_regs[1] <= 32'h0;
            apb_regs[2] <= 32'h0;
            apb_regs[3] <= 32'h0;
        end else begin
            if (PSEL && !PENABLE) begin
                wait_cnt <= 0;
            end else if (PSEL && PENABLE) begin
                if (wait_cnt < wait_states_cfg) begin
                    wait_cnt <= wait_cnt + 1;
                end else begin
                    if (PWRITE && (PADDR[7:4] == 4'h0)) begin
                        if (PSTRB[0]) apb_regs[PADDR[3:2]][ 7: 0] <= PWDATA[ 7: 0];
                        if (PSTRB[1]) apb_regs[PADDR[3:2]][15: 8] <= PWDATA[15: 8];
                        if (PSTRB[2]) apb_regs[PADDR[3:2]][23:16] <= PWDATA[23:16];
                        if (PSTRB[3]) apb_regs[PADDR[3:2]][31:24] <= PWDATA[31:24];
                    end
                end
            end
        end
    end

    always @(*) begin
        PREADY  = (PSEL && PENABLE) ? (wait_cnt >= wait_states_cfg) : 1'b1;
        PSLVERR = (PSEL && PENABLE && PREADY && (PADDR == 32'h1000_00F0));
        if (PSEL && !PWRITE && (PADDR[7:4] == 4'h0))
            PRDATA = apb_regs[PADDR[3:2]];
        else
            PRDATA = 32'h0000_0000;
    end

    // APB4 Protocol Assertion Monitor
    always @(posedge clk) begin
        if (rst) begin
            prev_psel    <= 1'b0;
            prev_penable <= 1'b0;
            prev_pready  <= 1'b1;
            prev_paddr   <= 32'd0;
            prev_pwrite  <= 1'b0;
            prev_pwdata  <= 32'd0;
            prev_pstrb   <= 4'h0;
        end else begin
            if (PENABLE && !PSEL) begin
                $display("[FAIL] APB_PROTO | PENABLE asserted while PSEL=0");
                fail_cnt = fail_cnt + 1;
            end
            if (PSEL && PENABLE && !prev_psel) begin
                $display("[FAIL] APB_PROTO | PENABLE asserted without SETUP cycle");
                fail_cnt = fail_cnt + 1;
            end
            if (PSEL && !PWRITE && (PSTRB !== 4'b0000)) begin
                $display("[FAIL] APB_PROTO | PSTRB=%b non-zero during read", PSTRB);
                fail_cnt = fail_cnt + 1;
            end
            if (prev_psel && (!prev_penable || (prev_penable && !prev_pready))) begin
                if (PADDR !== prev_paddr || PWRITE !== prev_pwrite ||
                    PWDATA !== prev_pwdata || PSTRB !== prev_pstrb) begin
                    $display("[FAIL] APB_PROTO | APB signals changed during active/stalled transfer");
                    fail_cnt = fail_cnt + 1;
                end
            end

            prev_psel    <= PSEL;
            prev_penable <= PENABLE;
            prev_pready  <= PREADY;
            prev_paddr   <= PADDR;
            prev_pwrite  <= PWRITE;
            prev_pwdata  <= PWDATA;
            prev_pstrb   <= PSTRB;
        end
    end

    task axi_write_check;
        input [31:0] addr;
        input [31:0] data;
        input [ 3:0] strb;
        input [ 1:0] exp_resp;
        input integer mode; // 0=simul, 1=AW-first, 2=W-first
        input [8*32-1:0] label;
        reg aw_sent, w_sent, aw_now, w_now;
        begin
            @(negedge clk);
            S_AXI_AWADDR = addr;
            S_AXI_WDATA  = data;
            S_AXI_WSTRB  = strb;
            S_AXI_BREADY = 1'b1;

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
                #1;
                while (!S_AXI_AWREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_AWVALID = 1'b0;
                @(negedge clk);
                S_AXI_WVALID = 1'b1;
                #1;
                while (!S_AXI_WREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_WVALID = 1'b0;
            end else begin
                S_AXI_WVALID = 1'b1;
                #1;
                while (!S_AXI_WREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_WVALID = 1'b0;
                @(negedge clk);
                S_AXI_AWVALID = 1'b1;
                #1;
                while (!S_AXI_AWREADY) begin @(negedge clk); #1; end
                @(posedge clk); @(negedge clk);
                S_AXI_AWVALID = 1'b0;
            end

            while (!S_AXI_BVALID) @(negedge clk);
            if (S_AXI_BRESP === exp_resp) begin
                $display("[PASS] %0s | addr=0x%08h bresp=%b", label, addr, S_AXI_BRESP);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | addr=0x%08h exp=%b got=%b", label, addr, exp_resp, S_AXI_BRESP);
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
        input [ 1:0] exp_resp;
        input [8*32-1:0] label;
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

    initial begin
        $dumpfile("tb_axi4lite_to_apb_bridge.vcd");
        $dumpvars(0, tb_axi4lite_to_apb_bridge);

        pass_cnt        = 0;
        fail_cnt        = 0;
        wait_states_cfg = 0;
        rst             = 1'b1;
        S_AXI_AWADDR    = 32'd0;
        S_AXI_AWVALID   = 1'b0;
        S_AXI_WDATA     = 32'd0;
        S_AXI_WSTRB     = 4'h0;
        S_AXI_WVALID    = 1'b0;
        S_AXI_BREADY    = 1'b0;
        S_AXI_ARADDR    = 32'd0;
        S_AXI_ARVALID   = 1'b0;
        S_AXI_RREADY    = 1'b0;

        $display("============================================================");
        $display(" TB: axi4lite_to_apb_bridge (AXI4-Lite -> APB4 Bridge)");
        $display("============================================================");

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        @(posedge clk);

        wait_states_cfg = 0;
        axi_write_check(32'h1000_0000, 32'hCAFE_BABE, 4'hF, 2'b00, 0, "WR_0WS_SIMUL");
        axi_read_check (32'h1000_0000, 32'hCAFE_BABE, 2'b00, "RD_0WS");
        axi_write_check(32'h1000_0000, 32'h0000_1234, 4'b0011, 2'b00, 1, "WR_0WS_PSTRB_AW1ST");
        axi_read_check (32'h1000_0000, 32'hCAFE_1234, 2'b00, "RD_0WS_AFTER_PSTRB");

        wait_states_cfg = 3;
        axi_write_check(32'h1000_0004, 32'h1357_2468, 4'hF, 2'b00, 2, "WR_3WS_W1ST");
        axi_read_check (32'h1000_0004, 32'h1357_2468, 2'b00, "RD_3WS");

        wait_states_cfg = 1;
        axi_write_check(32'h1000_00F0, 32'hDEAD_0000, 4'hF, 2'b10, 0, "WR_PSLVERR");
        axi_read_check (32'h1000_00F0, 32'h0000_0000, 2'b10, "RD_PSLVERR");

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_axi4lite_to_apb_bridge: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_axi4lite_to_apb_bridge FAILED");
        $finish;
    end
endmodule
