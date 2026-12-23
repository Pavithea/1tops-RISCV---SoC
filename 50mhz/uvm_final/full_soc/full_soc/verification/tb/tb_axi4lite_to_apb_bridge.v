`timescale 1ns/1ps

module tb_axi4lite_to_apb_bridge;

    reg clk;
    reg rst;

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

    integer pass_count;
    integer fail_count;
    integer index;

    localparam integer ORDER_TOGETHER = 0;
    localparam integer ORDER_AW_FIRST = 1;
    localparam integer ORDER_W_FIRST  = 2;

    axi4lite_to_apb_bridge dut (
        .clk(clk),
        .rst(rst),

        .S_AXI_AWADDR(S_AXI_AWADDR),
        .S_AXI_AWVALID(S_AXI_AWVALID),
        .S_AXI_AWREADY(S_AXI_AWREADY),

        .S_AXI_WDATA(S_AXI_WDATA),
        .S_AXI_WSTRB(S_AXI_WSTRB),
        .S_AXI_WVALID(S_AXI_WVALID),
        .S_AXI_WREADY(S_AXI_WREADY),

        .S_AXI_BRESP(S_AXI_BRESP),
        .S_AXI_BVALID(S_AXI_BVALID),
        .S_AXI_BREADY(S_AXI_BREADY),

        .S_AXI_ARADDR(S_AXI_ARADDR),
        .S_AXI_ARVALID(S_AXI_ARVALID),
        .S_AXI_ARREADY(S_AXI_ARREADY),

        .S_AXI_RDATA(S_AXI_RDATA),
        .S_AXI_RRESP(S_AXI_RRESP),
        .S_AXI_RVALID(S_AXI_RVALID),
        .S_AXI_RREADY(S_AXI_RREADY),

        .PADDR(PADDR),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PWDATA(PWDATA),
        .PSTRB(PSTRB),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task report_check;
        input condition;
        input [8*96-1:0] description;
        begin
            if (condition) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s", description);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0s", description);
            end
        end
    endtask

    task send_write_request;
        input [31:0] address;
        input [31:0] data;
        input [ 3:0] strobe;
        input integer channel_order;
        begin
            case (channel_order)
                ORDER_AW_FIRST: begin
                    while (!S_AXI_AWREADY)
                        @(negedge clk);

                    @(negedge clk);
                    S_AXI_AWADDR  = address;
                    S_AXI_AWVALID = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    S_AXI_AWVALID = 1'b0;

                    while (!S_AXI_WREADY)
                        @(negedge clk);

                    S_AXI_WDATA  = data;
                    S_AXI_WSTRB  = strobe;
                    S_AXI_WVALID = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    S_AXI_WVALID = 1'b0;
                end

                ORDER_W_FIRST: begin
                    while (!S_AXI_WREADY)
                        @(negedge clk);

                    @(negedge clk);
                    S_AXI_WDATA  = data;
                    S_AXI_WSTRB  = strobe;
                    S_AXI_WVALID = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    S_AXI_WVALID = 1'b0;

                    while (!S_AXI_AWREADY)
                        @(negedge clk);

                    S_AXI_AWADDR  = address;
                    S_AXI_AWVALID = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    S_AXI_AWVALID = 1'b0;
                end

                default: begin
                    while (!(S_AXI_AWREADY && S_AXI_WREADY))
                        @(negedge clk);

                    @(negedge clk);
                    S_AXI_AWADDR  = address;
                    S_AXI_AWVALID = 1'b1;
                    S_AXI_WDATA   = data;
                    S_AXI_WSTRB   = strobe;
                    S_AXI_WVALID  = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    S_AXI_AWVALID = 1'b0;
                    S_AXI_WVALID  = 1'b0;
                end
            endcase
        end
    endtask

    task send_read_request;
        input [31:0] address;
        begin
            while (!S_AXI_ARREADY)
                @(negedge clk);

            @(negedge clk);
            S_AXI_ARADDR  = address;
            S_AXI_ARVALID = 1'b1;

            @(posedge clk);

            @(negedge clk);
            S_AXI_ARVALID = 1'b0;
        end
    endtask

    task axi_write_case;
        input [31:0] address;
        input [31:0] data;
        input [ 3:0] strobe;
        input integer channel_order;
        input integer wait_cycles;
        input error_response;
        input [8*48-1:0] test_name;
        begin
            PREADY      = 1'b0;
            PSLVERR     = 1'b0;
            S_AXI_BREADY = 1'b0;

            send_write_request(
                address,
                data,
                strobe,
                channel_order
            );

            #1;

            report_check(
                PSEL && !PENABLE && PWRITE,
                {test_name, " APB write setup phase"}
            );

            report_check(
                (PADDR == address) &&
                (PWDATA == data) &&
                (PSTRB == strobe),
                {test_name, " APB write information"}
            );

            @(posedge clk);
            #1;

            report_check(
                PSEL && PENABLE && PWRITE,
                {test_name, " APB write access phase"}
            );

            for (index = 0; index < wait_cycles; index = index + 1) begin
                @(posedge clk);
                #1;

                report_check(
                    PSEL && PENABLE && PWRITE &&
                    (PADDR == address) &&
                    (PWDATA == data) &&
                    (PSTRB == strobe) &&
                    !S_AXI_BVALID,
                    {test_name, " APB write held during wait state"}
                );
            end

            @(negedge clk);
            PSLVERR = error_response;
            PREADY  = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                S_AXI_BVALID,
                {test_name, " AXI write response valid"}
            );

            report_check(
                S_AXI_BRESP ==
                (error_response ? 2'b10 : 2'b00),
                {test_name, " AXI write response value"}
            );

            report_check(
                !PSEL && !PENABLE,
                {test_name, " APB write completed"}
            );

            @(posedge clk);
            #1;

            report_check(
                S_AXI_BVALID &&
                (S_AXI_BRESP ==
                 (error_response ? 2'b10 : 2'b00)),
                {test_name, " write response held under backpressure"}
            );

            @(negedge clk);
            S_AXI_BREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                !S_AXI_BVALID,
                {test_name, " write response accepted"}
            );

            @(negedge clk);
            S_AXI_BREADY = 1'b0;
            PREADY       = 1'b0;
            PSLVERR      = 1'b0;
        end
    endtask

    task axi_read_case;
        input [31:0] address;
        input [31:0] read_data;
        input integer wait_cycles;
        input error_response;
        input [8*48-1:0] test_name;
        begin
            PRDATA       = read_data;
            PREADY       = 1'b0;
            PSLVERR      = 1'b0;
            S_AXI_RREADY = 1'b0;

            send_read_request(address);

            #1;

            report_check(
                PSEL && !PENABLE && !PWRITE,
                {test_name, " APB read setup phase"}
            );

            report_check(
                PADDR == address,
                {test_name, " APB read address"}
            );

            @(posedge clk);
            #1;

            report_check(
                PSEL && PENABLE && !PWRITE,
                {test_name, " APB read access phase"}
            );

            for (index = 0; index < wait_cycles; index = index + 1) begin
                @(posedge clk);
                #1;

                report_check(
                    PSEL && PENABLE && !PWRITE &&
                    (PADDR == address) &&
                    !S_AXI_RVALID,
                    {test_name, " APB read held during wait state"}
                );
            end

            @(negedge clk);
            PSLVERR = error_response;
            PREADY  = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                S_AXI_RVALID,
                {test_name, " AXI read response valid"}
            );

            report_check(
                S_AXI_RRESP ==
                (error_response ? 2'b10 : 2'b00),
                {test_name, " AXI read response value"}
            );

            report_check(
                S_AXI_RDATA == read_data,
                {test_name, " AXI read data value"}
            );

            report_check(
                !PSEL && !PENABLE,
                {test_name, " APB read completed"}
            );

            @(posedge clk);
            #1;

            report_check(
                S_AXI_RVALID &&
                (S_AXI_RDATA == read_data) &&
                (S_AXI_RRESP ==
                 (error_response ? 2'b10 : 2'b00)),
                {test_name, " read response held under backpressure"}
            );

            @(negedge clk);
            S_AXI_RREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                !S_AXI_RVALID,
                {test_name, " read response accepted"}
            );

            @(negedge clk);
            S_AXI_RREADY = 1'b0;
            PREADY       = 1'b0;
            PSLVERR      = 1'b0;
        end
    endtask

    task test_write_priority_and_queued_read;
        begin
            PREADY       = 1'b0;
            PSLVERR      = 1'b0;
            S_AXI_BREADY = 1'b0;
            S_AXI_RREADY = 1'b0;
            PRDATA       = 32'h1234ABCD;

            while (!(S_AXI_AWREADY &&
                     S_AXI_WREADY &&
                     S_AXI_ARREADY))
                @(negedge clk);

            @(negedge clk);
            S_AXI_AWADDR  = 32'h10001000;
            S_AXI_AWVALID = 1'b1;
            S_AXI_WDATA   = 32'h55AA33CC;
            S_AXI_WSTRB   = 4'b1111;
            S_AXI_WVALID  = 1'b1;
            S_AXI_ARADDR  = 32'h10002000;
            S_AXI_ARVALID = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                PSEL && !PENABLE && PWRITE &&
                (PADDR == 32'h10001000),
                "Simultaneous read/write gives write priority"
            );

            report_check(
                !S_AXI_ARREADY,
                "Simultaneous read request stored in queue"
            );

            @(negedge clk);
            S_AXI_AWVALID = 1'b0;
            S_AXI_WVALID  = 1'b0;
            S_AXI_ARVALID = 1'b0;

            @(posedge clk);
            #1;

            report_check(
                PSEL && PENABLE && PWRITE,
                "Priority write enters APB access phase"
            );

            @(negedge clk);
            PREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                S_AXI_BVALID && (S_AXI_BRESP == 2'b00),
                "Priority write completes successfully"
            );

            @(negedge clk);
            S_AXI_BREADY = 1'b1;
            PREADY       = 1'b0;

            @(posedge clk);

            @(negedge clk);
            S_AXI_BREADY = 1'b0;

            @(posedge clk);
            #1;

            report_check(
                PSEL && !PENABLE && !PWRITE &&
                (PADDR == 32'h10002000),
                "Queued read starts after write response"
            );

            @(posedge clk);
            #1;

            report_check(
                PSEL && PENABLE && !PWRITE,
                "Queued read enters APB access phase"
            );

            @(negedge clk);
            PREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                S_AXI_RVALID &&
                (S_AXI_RRESP == 2'b00) &&
                (S_AXI_RDATA == 32'h1234ABCD),
                "Queued read returns correct AXI response"
            );

            @(negedge clk);
            S_AXI_RREADY = 1'b1;

            @(posedge clk);

            @(negedge clk);
            S_AXI_RREADY = 1'b0;
            PREADY       = 1'b0;
        end
    endtask

    task test_queued_write_during_read_response;
        begin
            PRDATA       = 32'hCAFED00D;
            PREADY       = 1'b0;
            PSLVERR      = 1'b0;
            S_AXI_RREADY = 1'b0;
            S_AXI_BREADY = 1'b0;

            send_read_request(32'h10003000);

            @(posedge clk);

            @(negedge clk);
            PREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                S_AXI_RVALID &&
                (S_AXI_RDATA == 32'hCAFED00D),
                "Initial read response is active"
            );

            @(negedge clk);
            PREADY       = 1'b0;
            S_AXI_AWADDR = 32'h10004000;
            S_AXI_AWVALID = 1'b1;
            S_AXI_WDATA   = 32'h87654321;
            S_AXI_WSTRB   = 4'b1010;
            S_AXI_WVALID  = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                S_AXI_RVALID,
                "Read response remains active while write is queued"
            );

            report_check(
                !S_AXI_AWREADY && !S_AXI_WREADY,
                "Queued write fills AW and W holding registers"
            );

            @(negedge clk);
            S_AXI_AWVALID = 1'b0;
            S_AXI_WVALID  = 1'b0;
            S_AXI_RREADY  = 1'b1;

            @(posedge clk);

            @(negedge clk);
            S_AXI_RREADY = 1'b0;

            @(posedge clk);
            #1;

            report_check(
                PSEL && !PENABLE && PWRITE &&
                (PADDR == 32'h10004000) &&
                (PWDATA == 32'h87654321) &&
                (PSTRB == 4'b1010),
                "Queued write starts after read response"
            );

            @(posedge clk);
            #1;

            report_check(
                PSEL && PENABLE && PWRITE,
                "Queued write enters APB access phase"
            );

            @(negedge clk);
            PREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                S_AXI_BVALID && (S_AXI_BRESP == 2'b00),
                "Queued write completes successfully"
            );

            @(negedge clk);
            S_AXI_BREADY = 1'b1;

            @(posedge clk);

            @(negedge clk);
            S_AXI_BREADY = 1'b0;
            PREADY       = 1'b0;
        end
    endtask

    initial begin
        rst = 1'b1;

        S_AXI_AWADDR  = 32'h00000000;
        S_AXI_AWVALID = 1'b0;
        S_AXI_WDATA   = 32'h00000000;
        S_AXI_WSTRB   = 4'b0000;
        S_AXI_WVALID  = 1'b0;
        S_AXI_BREADY  = 1'b0;

        S_AXI_ARADDR  = 32'h00000000;
        S_AXI_ARVALID = 1'b0;
        S_AXI_RREADY  = 1'b0;

        PRDATA  = 32'h00000000;
        PREADY  = 1'b0;
        PSLVERR = 1'b0;

        pass_count = 0;
        fail_count = 0;

        repeat (4) @(posedge clk);
        #1;

        report_check(
            !S_AXI_AWREADY &&
            !S_AXI_WREADY &&
            !S_AXI_ARREADY,
            "AXI ready signals low during reset"
        );

        report_check(
            !PSEL && !PENABLE &&
            !S_AXI_BVALID && !S_AXI_RVALID,
            "Bridge outputs idle during reset"
        );

        @(negedge clk);
        rst = 1'b0;

        @(posedge clk);
        #1;

        report_check(
            S_AXI_AWREADY &&
            S_AXI_WREADY &&
            S_AXI_ARREADY,
            "AXI channels ready after reset"
        );

        $display("");
        $display("============================================================");
        $display("AXI4-LITE TO APB BRIDGE TEST STARTED");
        $display("============================================================");

        axi_write_case(
            32'h10000000,
            32'h11223344,
            4'b1111,
            ORDER_TOGETHER,
            0,
            1'b0,
            "Write channels together"
        );

        axi_write_case(
            32'h10001004,
            32'hA5A55A5A,
            4'b0011,
            ORDER_AW_FIRST,
            3,
            1'b0,
            "AW channel before W"
        );

        axi_write_case(
            32'h10002008,
            32'hDEADBEEF,
            4'b1100,
            ORDER_W_FIRST,
            2,
            1'b1,
            "W channel before AW with error"
        );

        axi_read_case(
            32'h10003000,
            32'h13579BDF,
            0,
            1'b0,
            "Read without wait state"
        );

        axi_read_case(
            32'h10004004,
            32'h2468ACE0,
            3,
            1'b0,
            "Read with APB wait states"
        );

        axi_read_case(
            32'h1000A000,
            32'h00000000,
            1,
            1'b1,
            "Read with APB slave error"
        );

        test_write_priority_and_queued_read;
        test_queued_write_during_read_response;

        $display("");
        $display("============================================================");
        $display("AXI-APB BRIDGE SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("============================================================");

        if (fail_count == 0)
            $display("[PASS] AXI4-LITE TO APB BRIDGE TEST PASSED");
        else
            $display("[FAIL] AXI4-LITE TO APB BRIDGE TEST FAILED");

        $finish(1);
    end

    initial begin
        #500000;
        $display("[FAIL] AXI4-LITE TO APB BRIDGE TEST TIMEOUT");
        $finish(1);
    end

endmodule
