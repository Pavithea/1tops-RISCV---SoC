`timescale 1ns/1ps

module tb_axi4lite_soc_interconnect_random;

    reg clk;
    reg rst;

    reg  [31:0] M_AWADDR;
    reg         M_AWVALID;
    wire        M_AWREADY;
    reg  [31:0] M_WDATA;
    reg  [ 3:0] M_WSTRB;
    reg         M_WVALID;
    wire        M_WREADY;
    wire [ 1:0] M_BRESP;
    wire        M_BVALID;
    reg         M_BREADY;

    reg  [31:0] M_ARADDR;
    reg         M_ARVALID;
    wire        M_ARREADY;
    wire [31:0] M_RDATA;
    wire [ 1:0] M_RRESP;
    wire        M_RVALID;
    reg         M_RREADY;

    wire [31:0] S0_AWADDR;
    wire        S0_AWVALID;
    reg         S0_AWREADY;
    wire [31:0] S0_WDATA;
    wire [ 3:0] S0_WSTRB;
    wire        S0_WVALID;
    reg         S0_WREADY;
    reg  [ 1:0] S0_BRESP;
    reg         S0_BVALID;
    wire        S0_BREADY;
    wire [31:0] S0_ARADDR;
    wire        S0_ARVALID;
    reg         S0_ARREADY;
    reg  [31:0] S0_RDATA;
    reg  [ 1:0] S0_RRESP;
    reg         S0_RVALID;
    wire        S0_RREADY;

    wire [31:0] S1_AWADDR;
    wire        S1_AWVALID;
    reg         S1_AWREADY;
    wire [31:0] S1_WDATA;
    wire [ 3:0] S1_WSTRB;
    wire        S1_WVALID;
    reg         S1_WREADY;
    reg  [ 1:0] S1_BRESP;
    reg         S1_BVALID;
    wire        S1_BREADY;
    wire [31:0] S1_ARADDR;
    wire        S1_ARVALID;
    reg         S1_ARREADY;
    reg  [31:0] S1_RDATA;
    reg  [ 1:0] S1_RRESP;
    reg         S1_RVALID;
    wire        S1_RREADY;

    wire [31:0] S2_AWADDR;
    wire        S2_AWVALID;
    reg         S2_AWREADY;
    wire [31:0] S2_WDATA;
    wire [ 3:0] S2_WSTRB;
    wire        S2_WVALID;
    reg         S2_WREADY;
    reg  [ 1:0] S2_BRESP;
    reg         S2_BVALID;
    wire        S2_BREADY;
    wire [31:0] S2_ARADDR;
    wire        S2_ARVALID;
    reg         S2_ARREADY;
    reg  [31:0] S2_RDATA;
    reg  [ 1:0] S2_RRESP;
    reg         S2_RVALID;
    wire        S2_RREADY;

    wire [31:0] S3_AWADDR;
    wire        S3_AWVALID;
    reg         S3_AWREADY;
    wire [31:0] S3_WDATA;
    wire [ 3:0] S3_WSTRB;
    wire        S3_WVALID;
    reg         S3_WREADY;
    reg  [ 1:0] S3_BRESP;
    reg         S3_BVALID;
    wire        S3_BREADY;
    wire [31:0] S3_ARADDR;
    wire        S3_ARVALID;
    reg         S3_ARREADY;
    reg  [31:0] S3_RDATA;
    reg  [ 1:0] S3_RRESP;
    reg         S3_RVALID;
    wire        S3_RREADY;

    integer pass_count;
    integer fail_count;

    integer random_index;
    integer random_seed;
    integer random_value;
    integer random_choice;
    integer random_order;
    integer random_target;
    reg [31:0] random_address;
    reg [31:0] random_data;
    reg [ 3:0] random_strobe;
    reg [ 1:0] random_response;

    localparam integer TGT_S0  = 0;
    localparam integer TGT_S1  = 1;
    localparam integer TGT_S2  = 2;
    localparam integer TGT_S3  = 3;
    localparam integer TGT_ERR = 4;

    localparam integer ORDER_TOGETHER = 0;
    localparam integer ORDER_AW_FIRST = 1;
    localparam integer ORDER_W_FIRST  = 2;

    axi4lite_soc_interconnect dut (
        .clk(clk),
        .rst(rst),

        .M_AWADDR(M_AWADDR),
        .M_AWVALID(M_AWVALID),
        .M_AWREADY(M_AWREADY),
        .M_WDATA(M_WDATA),
        .M_WSTRB(M_WSTRB),
        .M_WVALID(M_WVALID),
        .M_WREADY(M_WREADY),
        .M_BRESP(M_BRESP),
        .M_BVALID(M_BVALID),
        .M_BREADY(M_BREADY),

        .M_ARADDR(M_ARADDR),
        .M_ARVALID(M_ARVALID),
        .M_ARREADY(M_ARREADY),
        .M_RDATA(M_RDATA),
        .M_RRESP(M_RRESP),
        .M_RVALID(M_RVALID),
        .M_RREADY(M_RREADY),

        .S0_AWADDR(S0_AWADDR),
        .S0_AWVALID(S0_AWVALID),
        .S0_AWREADY(S0_AWREADY),
        .S0_WDATA(S0_WDATA),
        .S0_WSTRB(S0_WSTRB),
        .S0_WVALID(S0_WVALID),
        .S0_WREADY(S0_WREADY),
        .S0_BRESP(S0_BRESP),
        .S0_BVALID(S0_BVALID),
        .S0_BREADY(S0_BREADY),
        .S0_ARADDR(S0_ARADDR),
        .S0_ARVALID(S0_ARVALID),
        .S0_ARREADY(S0_ARREADY),
        .S0_RDATA(S0_RDATA),
        .S0_RRESP(S0_RRESP),
        .S0_RVALID(S0_RVALID),
        .S0_RREADY(S0_RREADY),

        .S1_AWADDR(S1_AWADDR),
        .S1_AWVALID(S1_AWVALID),
        .S1_AWREADY(S1_AWREADY),
        .S1_WDATA(S1_WDATA),
        .S1_WSTRB(S1_WSTRB),
        .S1_WVALID(S1_WVALID),
        .S1_WREADY(S1_WREADY),
        .S1_BRESP(S1_BRESP),
        .S1_BVALID(S1_BVALID),
        .S1_BREADY(S1_BREADY),
        .S1_ARADDR(S1_ARADDR),
        .S1_ARVALID(S1_ARVALID),
        .S1_ARREADY(S1_ARREADY),
        .S1_RDATA(S1_RDATA),
        .S1_RRESP(S1_RRESP),
        .S1_RVALID(S1_RVALID),
        .S1_RREADY(S1_RREADY),

        .S2_AWADDR(S2_AWADDR),
        .S2_AWVALID(S2_AWVALID),
        .S2_AWREADY(S2_AWREADY),
        .S2_WDATA(S2_WDATA),
        .S2_WSTRB(S2_WSTRB),
        .S2_WVALID(S2_WVALID),
        .S2_WREADY(S2_WREADY),
        .S2_BRESP(S2_BRESP),
        .S2_BVALID(S2_BVALID),
        .S2_BREADY(S2_BREADY),
        .S2_ARADDR(S2_ARADDR),
        .S2_ARVALID(S2_ARVALID),
        .S2_ARREADY(S2_ARREADY),
        .S2_RDATA(S2_RDATA),
        .S2_RRESP(S2_RRESP),
        .S2_RVALID(S2_RVALID),
        .S2_RREADY(S2_RREADY),

        .S3_AWADDR(S3_AWADDR),
        .S3_AWVALID(S3_AWVALID),
        .S3_AWREADY(S3_AWREADY),
        .S3_WDATA(S3_WDATA),
        .S3_WSTRB(S3_WSTRB),
        .S3_WVALID(S3_WVALID),
        .S3_WREADY(S3_WREADY),
        .S3_BRESP(S3_BRESP),
        .S3_BVALID(S3_BVALID),
        .S3_BREADY(S3_BREADY),
        .S3_ARADDR(S3_ARADDR),
        .S3_ARVALID(S3_ARVALID),
        .S3_ARREADY(S3_ARREADY),
        .S3_RDATA(S3_RDATA),
        .S3_RRESP(S3_RRESP),
        .S3_RVALID(S3_RVALID),
        .S3_RREADY(S3_RREADY)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    function write_route_correct;
        input integer target;
        begin
            case (target)
                TGT_S0:
                    write_route_correct =
                        S0_AWVALID && S0_WVALID &&
                        !S1_AWVALID && !S1_WVALID &&
                        !S2_AWVALID && !S2_WVALID &&
                        !S3_AWVALID && !S3_WVALID;

                TGT_S1:
                    write_route_correct =
                        S1_AWVALID && S1_WVALID &&
                        !S0_AWVALID && !S0_WVALID &&
                        !S2_AWVALID && !S2_WVALID &&
                        !S3_AWVALID && !S3_WVALID;

                TGT_S2:
                    write_route_correct =
                        S2_AWVALID && S2_WVALID &&
                        !S0_AWVALID && !S0_WVALID &&
                        !S1_AWVALID && !S1_WVALID &&
                        !S3_AWVALID && !S3_WVALID;

                TGT_S3:
                    write_route_correct =
                        S3_AWVALID && S3_WVALID &&
                        !S0_AWVALID && !S0_WVALID &&
                        !S1_AWVALID && !S1_WVALID &&
                        !S2_AWVALID && !S2_WVALID;

                default:
                    write_route_correct =
                        !S0_AWVALID && !S0_WVALID &&
                        !S1_AWVALID && !S1_WVALID &&
                        !S2_AWVALID && !S2_WVALID &&
                        !S3_AWVALID && !S3_WVALID;
            endcase
        end
    endfunction

    function read_route_correct;
        input integer target;
        begin
            case (target)
                TGT_S0:
                    read_route_correct =
                        S0_ARVALID &&
                        !S1_ARVALID && !S2_ARVALID && !S3_ARVALID;

                TGT_S1:
                    read_route_correct =
                        S1_ARVALID &&
                        !S0_ARVALID && !S2_ARVALID && !S3_ARVALID;

                TGT_S2:
                    read_route_correct =
                        S2_ARVALID &&
                        !S0_ARVALID && !S1_ARVALID && !S3_ARVALID;

                TGT_S3:
                    read_route_correct =
                        S3_ARVALID &&
                        !S0_ARVALID && !S1_ARVALID && !S2_ARVALID;

                default:
                    read_route_correct =
                        !S0_ARVALID && !S1_ARVALID &&
                        !S2_ARVALID && !S3_ARVALID;
            endcase
        end
    endfunction

    function [31:0] expected_read_data;
        input integer target;
        begin
            case (target)
                TGT_S0: expected_read_data = 32'hA0A0_0000;
                TGT_S1: expected_read_data = 32'hB1B1_1111;
                TGT_S2: expected_read_data = 32'hC2C2_2222;
                TGT_S3: expected_read_data = 32'hD3D3_3333;
                default: expected_read_data = 32'h0000_0000;
            endcase
        end
    endfunction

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

    task axi_write;
        input [31:0] address;
        input [31:0] data;
        input [ 3:0] strobe;
        input integer expected_target;
        input [1:0] expected_response;
        input integer channel_order;
        input [8*48-1:0] test_name;
        begin
            while (!(M_AWREADY && M_WREADY))
                @(negedge clk);

            M_BREADY = 1'b0;

            case (channel_order)
                ORDER_AW_FIRST: begin
                    @(negedge clk);
                    M_AWADDR  = address;
                    M_AWVALID = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    M_AWVALID = 1'b0;
                    M_WDATA   = data;
                    M_WSTRB   = strobe;
                    M_WVALID  = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    M_WVALID = 1'b0;
                end

                ORDER_W_FIRST: begin
                    @(negedge clk);
                    M_WDATA  = data;
                    M_WSTRB  = strobe;
                    M_WVALID = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    M_WVALID  = 1'b0;
                    M_AWADDR  = address;
                    M_AWVALID = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    M_AWVALID = 1'b0;
                end

                default: begin
                    @(negedge clk);
                    M_AWADDR  = address;
                    M_AWVALID = 1'b1;
                    M_WDATA   = data;
                    M_WSTRB   = strobe;
                    M_WVALID  = 1'b1;

                    @(posedge clk);

                    @(negedge clk);
                    M_AWVALID = 1'b0;
                    M_WVALID  = 1'b0;
                end
            endcase

            report_check(
                write_route_correct(expected_target),
                {test_name, " write target routing"}
            );

            @(posedge clk);
            #1;

            report_check(
                M_BVALID === 1'b1,
                {test_name, " write response valid"}
            );

            report_check(
                M_BRESP === expected_response,
                {test_name, " write response value"}
            );

            @(posedge clk);
            #1;

            report_check(
                M_BVALID === 1'b1,
                {test_name, " write response held under backpressure"}
            );

            @(negedge clk);
            M_BREADY = 1'b1;

            @(posedge clk);

            @(negedge clk);
            M_BREADY = 1'b0;
        end
    endtask

    task axi_read;
        input [31:0] address;
        input integer expected_target;
        input [1:0] expected_response;
        input [8*48-1:0] test_name;
        begin
            while (!M_ARREADY)
                @(negedge clk);

            M_RREADY = 1'b0;

            @(negedge clk);
            M_ARADDR  = address;
            M_ARVALID = 1'b1;

            @(posedge clk);

            @(negedge clk);
            M_ARVALID = 1'b0;

            report_check(
                read_route_correct(expected_target),
                {test_name, " read target routing"}
            );

            @(posedge clk);
            #1;

            report_check(
                M_RVALID === 1'b1,
                {test_name, " read response valid"}
            );

            report_check(
                M_RRESP === expected_response,
                {test_name, " read response value"}
            );

            report_check(
                M_RDATA === expected_read_data(expected_target),
                {test_name, " read data selection"}
            );

            @(posedge clk);
            #1;

            report_check(
                M_RVALID === 1'b1,
                {test_name, " read response held under backpressure"}
            );

            @(negedge clk);
            M_RREADY = 1'b1;

            @(posedge clk);

            @(negedge clk);
            M_RREADY = 1'b0;
        end
    endtask

    task test_write_slave_backpressure;
        begin
            while (!(M_AWREADY && M_WREADY))
                @(negedge clk);

            S1_AWREADY = 1'b0;
            S1_WREADY  = 1'b0;
            M_BREADY   = 1'b0;

            @(negedge clk);
            M_AWADDR  = 32'h0001_0010;
            M_AWVALID = 1'b1;
            M_WDATA   = 32'h5566_7788;
            M_WSTRB   = 4'b1111;
            M_WVALID  = 1'b1;

            @(posedge clk);

            @(negedge clk);
            M_AWVALID = 1'b0;
            M_WVALID  = 1'b0;

            report_check(
                S1_AWVALID && S1_WVALID,
                "S1 AWVALID and WVALID asserted during slave stall"
            );

            repeat (3) begin
                @(posedge clk);
                #1;
                report_check(
                    S1_AWVALID && S1_WVALID && !M_BVALID,
                    "S1 write request held while both ready signals are low"
                );
            end

            @(negedge clk);
            S1_AWREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                !S1_AWVALID && S1_WVALID,
                "S1 AW completed independently before W"
            );

            @(negedge clk);
            S1_WREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                M_BVALID && (M_BRESP == 2'b00),
                "S1 write response generated after both channels complete"
            );

            @(negedge clk);
            M_BREADY = 1'b1;

            @(posedge clk);

            @(negedge clk);
            M_BREADY   = 1'b0;
            S1_AWREADY = 1'b1;
            S1_WREADY  = 1'b1;
        end
    endtask

    task test_read_slave_backpressure;
        begin
            while (!M_ARREADY)
                @(negedge clk);

            S2_ARREADY = 1'b0;
            M_RREADY   = 1'b0;

            @(negedge clk);
            M_ARADDR  = 32'h0002_0020;
            M_ARVALID = 1'b1;

            @(posedge clk);

            @(negedge clk);
            M_ARVALID = 1'b0;

            report_check(
                S2_ARVALID,
                "S2 ARVALID asserted during slave stall"
            );

            repeat (3) begin
                @(posedge clk);
                #1;
                report_check(
                    S2_ARVALID && !M_RVALID,
                    "S2 read request held while ARREADY is low"
                );
            end

            @(negedge clk);
            S2_ARREADY = 1'b1;

            @(posedge clk);
            #1;

            report_check(
                M_RVALID &&
                (M_RRESP == 2'b00) &&
                (M_RDATA == 32'hC2C2_2222),
                "S2 read response generated after AR channel completes"
            );

            @(negedge clk);
            M_RREADY = 1'b1;

            @(posedge clk);

            @(negedge clk);
            M_RREADY   = 1'b0;
            S2_ARREADY = 1'b1;
        end
    endtask


    task run_random_stress;
        begin
            random_seed = 32'h1A2B3C4D;

            if ($value$plusargs("SEED=%h", random_seed))
                $display("Using command-line random seed");

            $display("");
            $display("------------------------------------------------------------");
            $display("Starting deterministic randomized traffic");
            $display("SEED=0x%08h WRITES=100 READS=50", random_seed);
            $display("------------------------------------------------------------");

            for (random_index = 0;
                 random_index < 100;
                 random_index = random_index + 1) begin

                random_value  = $random(random_seed);
                random_value  = random_value & 32'h7FFF_FFFF;
                random_choice = random_value % 9;

                case (random_choice)
                    0: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h0000_0FFC;
                        random_address = 32'h0000_0000 + random_value;
                        random_target  = TGT_S0;
                        random_response = 2'b00;
                    end

                    1: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h0000_3FFC;
                        random_address = 32'h0001_0000 + random_value;
                        random_target  = TGT_S1;
                        random_response = 2'b00;
                    end

                    2: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h0000_3FFC;
                        random_address = 32'h0002_0000 + random_value;
                        random_target  = TGT_S2;
                        random_response = 2'b00;
                    end

                    3: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h7FFF_FFFF;
                        random_address =
                            32'h1000_0000 +
                            ((random_value % 32'h0000_B000) &
                             32'hFFFF_FFFC);
                        random_target  = TGT_S3;
                        random_response = 2'b00;
                    end

                    4: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h7FFF_FFFF;
                        random_address =
                            32'h0000_1000 +
                            ((random_value % 32'h0000_F000) &
                             32'hFFFF_FFFC);
                        random_target  = TGT_ERR;
                        random_response = 2'b10;
                    end

                    5: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h7FFF_FFFF;
                        random_address =
                            32'h0001_4000 +
                            ((random_value % 32'h0000_C000) &
                             32'hFFFF_FFFC);
                        random_target  = TGT_ERR;
                        random_response = 2'b10;
                    end

                    6: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h000F_FFFC;
                        random_address = 32'h0100_0000 + random_value;
                        random_target  = TGT_ERR;
                        random_response = 2'b10;
                    end

                    7: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h0000_FFFC;
                        random_address = 32'h1000_B000 + random_value;
                        random_target  = TGT_ERR;
                        random_response = 2'b10;
                    end

                    default: begin
                        random_value   = $random(random_seed);
                        random_value   = random_value & 32'h0000_FFFC;
                        random_address = 32'hDEAD_0000 + random_value;
                        random_target  = TGT_ERR;
                        random_response = 2'b10;
                    end
                endcase

                random_data = $random(random_seed);

                random_value  = $random(random_seed);
                random_value  = random_value & 32'h7FFF_FFFF;
                random_strobe = random_value[3:0];

                if (random_strobe == 4'b0000)
                    random_strobe = 4'b1111;

                random_value = $random(random_seed);
                random_value = random_value & 32'h7FFF_FFFF;
                random_order = random_value % 3;

                axi_write(
                    random_address,
                    random_data,
                    random_strobe,
                    random_target,
                    random_response,
                    random_order,
                    "Random stress write"
                );

                if ((random_index % 2) == 0) begin
                    axi_read(
                        random_address,
                        random_target,
                        random_response,
                        "Random stress read"
                    );
                end
            end

            $display("------------------------------------------------------------");
            $display("Randomized traffic completed");
            $display("------------------------------------------------------------");
        end
    endtask

    initial begin
        rst = 1'b1;

        M_AWADDR  = 32'd0;
        M_AWVALID = 1'b0;
        M_WDATA   = 32'd0;
        M_WSTRB   = 4'd0;
        M_WVALID  = 1'b0;
        M_BREADY  = 1'b0;

        M_ARADDR  = 32'd0;
        M_ARVALID = 1'b0;
        M_RREADY  = 1'b0;

        S0_AWREADY = 1'b1;
        S0_WREADY  = 1'b1;
        S0_BRESP   = 2'b00;
        S0_BVALID  = 1'b1;
        S0_ARREADY = 1'b1;
        S0_RDATA   = 32'hA0A0_0000;
        S0_RRESP   = 2'b00;
        S0_RVALID  = 1'b1;

        S1_AWREADY = 1'b1;
        S1_WREADY  = 1'b1;
        S1_BRESP   = 2'b00;
        S1_BVALID  = 1'b1;
        S1_ARREADY = 1'b1;
        S1_RDATA   = 32'hB1B1_1111;
        S1_RRESP   = 2'b00;
        S1_RVALID  = 1'b1;

        S2_AWREADY = 1'b1;
        S2_WREADY  = 1'b1;
        S2_BRESP   = 2'b00;
        S2_BVALID  = 1'b1;
        S2_ARREADY = 1'b1;
        S2_RDATA   = 32'hC2C2_2222;
        S2_RRESP   = 2'b00;
        S2_RVALID  = 1'b1;

        S3_AWREADY = 1'b1;
        S3_WREADY  = 1'b1;
        S3_BRESP   = 2'b00;
        S3_BVALID  = 1'b1;
        S3_ARREADY = 1'b1;
        S3_RDATA   = 32'hD3D3_3333;
        S3_RRESP   = 2'b00;
        S3_RVALID  = 1'b1;

        pass_count = 0;
        fail_count = 0;

        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (2) @(posedge clk);

        $display("");
        $display("============================================================");
        $display("AXI4-LITE SOC INTERCONNECT RANDOM STRESS TEST STARTED");
        $display("============================================================");

        axi_write(32'h0000_0000, 32'h1111_0000, 4'hF,
                  TGT_S0, 2'b00, ORDER_TOGETHER, "S0 lower boundary");

        axi_write(32'h0000_0FFF, 32'h1111_0FFF, 4'hF,
                  TGT_S0, 2'b00, ORDER_AW_FIRST, "S0 upper boundary");

        axi_write(32'h0001_0000, 32'h2222_0000, 4'hF,
                  TGT_S1, 2'b00, ORDER_W_FIRST, "S1 lower boundary");

        axi_write(32'h0001_3FFF, 32'h2222_3FFF, 4'hF,
                  TGT_S1, 2'b00, ORDER_TOGETHER, "S1 upper boundary");

        axi_write(32'h0002_0000, 32'h3333_0000, 4'hF,
                  TGT_S2, 2'b00, ORDER_AW_FIRST, "S2 lower boundary");

        axi_write(32'h0002_3FFF, 32'h3333_3FFF, 4'hF,
                  TGT_S2, 2'b00, ORDER_W_FIRST, "S2 upper boundary");

        axi_write(32'h1000_0000, 32'h4444_0000, 4'hF,
                  TGT_S3, 2'b00, ORDER_TOGETHER, "S3 lower boundary");

        axi_write(32'h1000_AFFF, 32'h4444_AFFF, 4'hF,
                  TGT_S3, 2'b00, ORDER_AW_FIRST, "S3 upper boundary");

        axi_write(32'h0000_1000, 32'hDEAD_1000, 4'hF,
                  TGT_ERR, 2'b10, ORDER_TOGETHER, "Unmapped after S0");

        axi_write(32'h0001_4000, 32'hDEAD_1400, 4'hF,
                  TGT_ERR, 2'b10, ORDER_AW_FIRST, "Unmapped after S1");

        axi_write(32'h0002_4000, 32'hDEAD_2400, 4'hF,
                  TGT_ERR, 2'b10, ORDER_W_FIRST, "Unmapped after S2");

        axi_write(32'h1000_B000, 32'hDEAD_B000, 4'hF,
                  TGT_ERR, 2'b10, ORDER_TOGETHER, "Unmapped after S3");

        axi_write(32'hDEAD_BEEF, 32'hCAFE_BABE, 4'hF,
                  TGT_ERR, 2'b10, ORDER_AW_FIRST, "Random unmapped address");

        axi_read(32'h0000_0000,
                 TGT_S0, 2'b00, "S0 lower boundary");

        axi_read(32'h0000_0FFF,
                 TGT_S0, 2'b00, "S0 upper boundary");

        axi_read(32'h0001_0000,
                 TGT_S1, 2'b00, "S1 lower boundary");

        axi_read(32'h0001_3FFF,
                 TGT_S1, 2'b00, "S1 upper boundary");

        axi_read(32'h0002_0000,
                 TGT_S2, 2'b00, "S2 lower boundary");

        axi_read(32'h0002_3FFF,
                 TGT_S2, 2'b00, "S2 upper boundary");

        axi_read(32'h1000_0000,
                 TGT_S3, 2'b00, "S3 lower boundary");

        axi_read(32'h1000_AFFF,
                 TGT_S3, 2'b00, "S3 upper boundary");

        axi_read(32'h0000_1000,
                 TGT_ERR, 2'b10, "Unmapped after S0");

        axi_read(32'h0001_4000,
                 TGT_ERR, 2'b10, "Unmapped after S1");

        axi_read(32'h0002_4000,
                 TGT_ERR, 2'b10, "Unmapped after S2");

        axi_read(32'h1000_B000,
                 TGT_ERR, 2'b10, "Unmapped after S3");

        axi_read(32'hDEAD_BEEF,
                 TGT_ERR, 2'b10, "Random unmapped address");

        test_write_slave_backpressure;
        test_read_slave_backpressure;

        run_random_stress;

        $display("");
        $display("============================================================");
        $display("AXI4-LITE INTERCONNECT RANDOM SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("============================================================");

        if (fail_count == 0)
            $display("[PASS] AXI4-LITE SOC INTERCONNECT RANDOM STRESS TEST PASSED");
        else
            $display("[FAIL] AXI4-LITE SOC INTERCONNECT RANDOM STRESS TEST FAILED");

        $finish(1);
    end

    initial begin
        #500000;
        $display("[FAIL] AXI4-LITE SOC INTERCONNECT RANDOM STRESS TEST TIMEOUT");
        $finish(1);
    end

endmodule
