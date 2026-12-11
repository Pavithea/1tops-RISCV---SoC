`timescale 1ns/1fs

// ============================================================================
// Module : axi4lite_soc_interconnect
// Purpose:
//   Single-master AXI4-Lite interconnect for the RV32I SoC.
//
// Address map:
//   S0 Boot ROM      : 0x0000_0000 - 0x0000_0FFF
//   S1 Program SRAM  : 0x0001_0000 - 0x0001_3FFF
//   S2 Data SRAM     : 0x0002_0000 - 0x0002_3FFF
//   S3 APB subsystem : Timer, GPIO, SPI, UART, CLINT and PLIC windows
//
// APB-routed windows on S3:
//
//   0x1000_0000 - 0x1000_AFFF
//       Timer, GPIO, SPI, UART, CLINT,
//       PLIC priority/pending/enable and status
//
//   0x1020_6000 - 0x1020_6007
//       PLIC context-0 threshold and claim/complete
//
// PLIC standard offsets relative to PLIC base 0x1000_6000:
//   +0x000004  source 1 priority
//   +0x001000  pending
//   +0x002000  context-0 enable
//   +0x200000  context-0 threshold
//   +0x200004  context-0 claim/complete
//
// Notes:
//   - AXI AW and W channels are accepted independently.
//   - The selected target is held until the complete B or R response finishes.
//   - One outstanding write and one outstanding read are supported.
//   - Unsupported addresses return AXI SLVERR.
// ============================================================================

module axi4lite_soc_interconnect (
    input             clk,
    input             rst,

    input      [31:0] M_AWADDR,
    input             M_AWVALID,
    output            M_AWREADY,
    input      [31:0] M_WDATA,
    input      [ 3:0] M_WSTRB,
    input             M_WVALID,
    output            M_WREADY,
    output reg [ 1:0] M_BRESP,
    output reg        M_BVALID,
    input             M_BREADY,

    input      [31:0] M_ARADDR,
    input             M_ARVALID,
    output            M_ARREADY,
    output reg [31:0] M_RDATA,
    output reg [ 1:0] M_RRESP,
    output reg        M_RVALID,
    input             M_RREADY,

    output reg [31:0] S0_AWADDR,
    output reg        S0_AWVALID,
    input             S0_AWREADY,
    output reg [31:0] S0_WDATA,
    output reg [ 3:0] S0_WSTRB,
    output reg        S0_WVALID,
    input             S0_WREADY,
    input      [ 1:0] S0_BRESP,
    input             S0_BVALID,
    output reg        S0_BREADY,
    output reg [31:0] S0_ARADDR,
    output reg        S0_ARVALID,
    input             S0_ARREADY,
    input      [31:0] S0_RDATA,
    input      [ 1:0] S0_RRESP,
    input             S0_RVALID,
    output reg        S0_RREADY,

    output reg [31:0] S1_AWADDR,
    output reg        S1_AWVALID,
    input             S1_AWREADY,
    output reg [31:0] S1_WDATA,
    output reg [ 3:0] S1_WSTRB,
    output reg        S1_WVALID,
    input             S1_WREADY,
    input      [ 1:0] S1_BRESP,
    input             S1_BVALID,
    output reg        S1_BREADY,
    output reg [31:0] S1_ARADDR,
    output reg        S1_ARVALID,
    input             S1_ARREADY,
    input      [31:0] S1_RDATA,
    input      [ 1:0] S1_RRESP,
    input             S1_RVALID,
    output reg        S1_RREADY,

    output reg [31:0] S2_AWADDR,
    output reg        S2_AWVALID,
    input             S2_AWREADY,
    output reg [31:0] S2_WDATA,
    output reg [ 3:0] S2_WSTRB,
    output reg        S2_WVALID,
    input             S2_WREADY,
    input      [ 1:0] S2_BRESP,
    input             S2_BVALID,
    output reg        S2_BREADY,
    output reg [31:0] S2_ARADDR,
    output reg        S2_ARVALID,
    input             S2_ARREADY,
    input      [31:0] S2_RDATA,
    input      [ 1:0] S2_RRESP,
    input             S2_RVALID,
    output reg        S2_RREADY,

    output reg [31:0] S3_AWADDR,
    output reg        S3_AWVALID,
    input             S3_AWREADY,
    output reg [31:0] S3_WDATA,
    output reg [ 3:0] S3_WSTRB,
    output reg        S3_WVALID,
    input             S3_WREADY,
    input      [ 1:0] S3_BRESP,
    input             S3_BVALID,
    output reg        S3_BREADY,
    output reg [31:0] S3_ARADDR,
    output reg        S3_ARVALID,
    input             S3_ARREADY,
    input      [31:0] S3_RDATA,
    input      [ 1:0] S3_RRESP,
    input             S3_RVALID,
    output reg        S3_RREADY
);

    localparam [2:0] TGT_S0  = 3'd0;
    localparam [2:0] TGT_S1  = 3'd1;
    localparam [2:0] TGT_S2  = 3'd2;
    localparam [2:0] TGT_S3  = 3'd3;
    localparam [2:0] TGT_ERR = 3'd4;

    function [2:0] decode_target;
    input [31:0] addr;
    begin
        if ((addr >= 32'h0000_0000) &&
            (addr <  32'h0000_1000))

            decode_target = TGT_S0;


        else if ((addr >= 32'h0001_0000) &&
                 (addr <  32'h0001_4000))

            decode_target = TGT_S1;


        else if ((addr >= 32'h0002_0000) &&
                 (addr <  32'h0002_4000))

            decode_target = TGT_S2;


        else if (
            ((addr >= 32'h1000_0000) &&
             (addr <  32'h1000_B000))
            ||
            ((addr >= 32'h1020_6000) &&
             (addr <  32'h1020_6008))
        )

            decode_target = TGT_S3;


        else
            decode_target = TGT_ERR;
    end
endfunction
    localparam [1:0] WR_COLLECT = 2'd0;
    localparam [1:0] WR_SEND    = 2'd1;
    localparam [1:0] WR_RESP    = 2'd2;

    reg [1:0]  wr_state;
    reg [1:0]  next_wr_state;
    reg [31:0] wr_awaddr;
    reg [31:0] wr_wdata;
    reg [ 3:0] wr_wstrb;
    reg [ 2:0] wr_target;
    reg        wr_aw_captured;
    reg        wr_w_captured;
    reg        wr_aw_sent;
    reg        wr_w_sent;

    wire m_aw_hs = M_AWVALID && M_AWREADY;
    wire m_w_hs  = M_WVALID  && M_WREADY;

    assign M_AWREADY = !rst && (wr_state == WR_COLLECT) && !wr_aw_captured;
    assign M_WREADY  = !rst && (wr_state == WR_COLLECT) && !wr_w_captured;

    wire selected_awready = (wr_target == TGT_S0) ? S0_AWREADY :
                            (wr_target == TGT_S1) ? S1_AWREADY :
                            (wr_target == TGT_S2) ? S2_AWREADY :
                            (wr_target == TGT_S3) ? S3_AWREADY : 1'b0;

    wire selected_wready = (wr_target == TGT_S0) ? S0_WREADY :
                           (wr_target == TGT_S1) ? S1_WREADY :
                           (wr_target == TGT_S2) ? S2_WREADY :
                           (wr_target == TGT_S3) ? S3_WREADY : 1'b0;

    // Write FSM next-state logic (combinational).
    always @(*) begin
        next_wr_state = wr_state;

        case (wr_state)
            WR_COLLECT: begin
                if ((wr_aw_captured || m_aw_hs) &&
                    (wr_w_captured  || m_w_hs)) begin
                    if ((wr_aw_captured ? wr_target :
                         decode_target(M_AWADDR)) == TGT_ERR)
                        next_wr_state = WR_RESP;
                    else
                        next_wr_state = WR_SEND;
                end
            end

            WR_SEND: begin
                if ((wr_aw_sent || selected_awready) &&
                    (wr_w_sent  || selected_wready))
                    next_wr_state = WR_RESP;
            end

            WR_RESP: begin
                if (M_BVALID && M_BREADY)
                    next_wr_state = WR_COLLECT;
            end

            default: begin
                next_wr_state = WR_COLLECT;
            end
        endcase
    end

    // Write FSM state register and write-channel datapath registers.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wr_state       <= WR_COLLECT;
            wr_awaddr      <= 32'h0000_0000;
            wr_wdata       <= 32'h0000_0000;
            wr_wstrb       <= 4'b0000;
            wr_target      <= TGT_ERR;
            wr_aw_captured <= 1'b0;
            wr_w_captured  <= 1'b0;
            wr_aw_sent     <= 1'b0;
            wr_w_sent      <= 1'b0;
        end else begin
            wr_state <= next_wr_state;

            case (wr_state)
                WR_COLLECT: begin
                    if (m_aw_hs) begin
                        wr_awaddr      <= M_AWADDR;
                        wr_target      <= decode_target(M_AWADDR);
                        wr_aw_captured <= 1'b1;
                    end
                    if (m_w_hs) begin
                        wr_wdata      <= M_WDATA;
                        wr_wstrb      <= M_WSTRB;
                        wr_w_captured <= 1'b1;
                    end

                    if ((wr_aw_captured || m_aw_hs) &&
                        (wr_w_captured  || m_w_hs)) begin
                        wr_aw_sent <= 1'b0;
                        wr_w_sent  <= 1'b0;
                    end
                end

                WR_SEND: begin
                    if (!wr_aw_sent && selected_awready)
                        wr_aw_sent <= 1'b1;
                    if (!wr_w_sent && selected_wready)
                        wr_w_sent <= 1'b1;

                end

                WR_RESP: begin
                    if (M_BVALID && M_BREADY) begin
                        wr_aw_captured <= 1'b0;
                        wr_w_captured  <= 1'b0;
                        wr_aw_sent     <= 1'b0;
                        wr_w_sent      <= 1'b0;
                        wr_target      <= TGT_ERR;
                    end
                end

                default: begin
                    wr_aw_captured <= 1'b0;
                    wr_w_captured  <= 1'b0;
                    wr_aw_sent     <= 1'b0;
                    wr_w_sent      <= 1'b0;
                    wr_target      <= TGT_ERR;
                end
            endcase
        end
    end

    localparam [1:0] RD_IDLE = 2'd0;
    localparam [1:0] RD_SEND = 2'd1;
    localparam [1:0] RD_RESP = 2'd2;

    reg [1:0]  rd_state;
    reg [1:0]  next_rd_state;
    reg [31:0] rd_araddr;
    reg [ 2:0] rd_target;

    wire m_ar_hs = M_ARVALID && M_ARREADY;
    assign M_ARREADY = !rst && (rd_state == RD_IDLE);

    wire selected_arready = (rd_target == TGT_S0) ? S0_ARREADY :
                            (rd_target == TGT_S1) ? S1_ARREADY :
                            (rd_target == TGT_S2) ? S2_ARREADY :
                            (rd_target == TGT_S3) ? S3_ARREADY : 1'b0;

    // Read FSM next-state logic (combinational).
    always @(*) begin
        next_rd_state = rd_state;

        case (rd_state)
            RD_IDLE: begin
                if (m_ar_hs) begin
                    if (decode_target(M_ARADDR) == TGT_ERR)
                        next_rd_state = RD_RESP;
                    else
                        next_rd_state = RD_SEND;
                end
            end

            RD_SEND: begin
                if (selected_arready)
                    next_rd_state = RD_RESP;
            end

            RD_RESP: begin
                if (M_RVALID && M_RREADY)
                    next_rd_state = RD_IDLE;
            end

            default: begin
                next_rd_state = RD_IDLE;
            end
        endcase
    end

    // Read FSM state register and read-channel datapath registers.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rd_state  <= RD_IDLE;
            rd_araddr <= 32'h0000_0000;
            rd_target <= TGT_ERR;
        end else begin
            rd_state <= next_rd_state;

            case (rd_state)
                RD_IDLE: begin
                    if (m_ar_hs) begin
                        rd_araddr <= M_ARADDR;
                        rd_target <= decode_target(M_ARADDR);
                    end
                end

                RD_SEND: begin
                end

                RD_RESP: begin
                    if (M_RVALID && M_RREADY) begin
                        rd_target <= TGT_ERR;
                    end
                end

                default: begin
                    rd_target <= TGT_ERR;
                end
            endcase
        end
    end

    always @(*) begin
        S0_AWADDR = wr_awaddr; S0_AWVALID = 1'b0;
        S0_WDATA  = wr_wdata;  S0_WSTRB   = wr_wstrb; S0_WVALID = 1'b0;
        S0_BREADY = 1'b0;
        S1_AWADDR = wr_awaddr; S1_AWVALID = 1'b0;
        S1_WDATA  = wr_wdata;  S1_WSTRB   = wr_wstrb; S1_WVALID = 1'b0;
        S1_BREADY = 1'b0;
        S2_AWADDR = wr_awaddr; S2_AWVALID = 1'b0;
        S2_WDATA  = wr_wdata;  S2_WSTRB   = wr_wstrb; S2_WVALID = 1'b0;
        S2_BREADY = 1'b0;
        S3_AWADDR = wr_awaddr; S3_AWVALID = 1'b0;
        S3_WDATA  = wr_wdata;  S3_WSTRB   = wr_wstrb; S3_WVALID = 1'b0;
        S3_BREADY = 1'b0;

        M_BRESP  = 2'b00;
        M_BVALID = 1'b0;

        if (wr_state == WR_SEND) begin
            case (wr_target)
                TGT_S0: begin S0_AWVALID = !wr_aw_sent; S0_WVALID = !wr_w_sent; end
                TGT_S1: begin S1_AWVALID = !wr_aw_sent; S1_WVALID = !wr_w_sent; end
                TGT_S2: begin S2_AWVALID = !wr_aw_sent; S2_WVALID = !wr_w_sent; end
                TGT_S3: begin S3_AWVALID = !wr_aw_sent; S3_WVALID = !wr_w_sent; end
                default: begin end
            endcase
        end

        if (wr_state == WR_RESP) begin
            case (wr_target)
                TGT_S0: begin M_BRESP = S0_BRESP; M_BVALID = S0_BVALID; S0_BREADY = M_BREADY; end
                TGT_S1: begin M_BRESP = S1_BRESP; M_BVALID = S1_BVALID; S1_BREADY = M_BREADY; end
                TGT_S2: begin M_BRESP = S2_BRESP; M_BVALID = S2_BVALID; S2_BREADY = M_BREADY; end
                TGT_S3: begin M_BRESP = S3_BRESP; M_BVALID = S3_BVALID; S3_BREADY = M_BREADY; end
                default: begin M_BRESP = 2'b10; M_BVALID = 1'b1; end
            endcase
        end

        S0_ARADDR  = rd_araddr; S0_ARVALID = 1'b0; S0_RREADY = 1'b0;
        S1_ARADDR  = rd_araddr; S1_ARVALID = 1'b0; S1_RREADY = 1'b0;
        S2_ARADDR  = rd_araddr; S2_ARVALID = 1'b0; S2_RREADY = 1'b0;
        S3_ARADDR  = rd_araddr; S3_ARVALID = 1'b0; S3_RREADY = 1'b0;

        M_RDATA  = 32'h0000_0000;
        M_RRESP  = 2'b00;
        M_RVALID = 1'b0;

        if (rd_state == RD_SEND) begin
            case (rd_target)
                TGT_S0: S0_ARVALID = 1'b1;
                TGT_S1: S1_ARVALID = 1'b1;
                TGT_S2: S2_ARVALID = 1'b1;
                TGT_S3: S3_ARVALID = 1'b1;
                default: begin end
            endcase
        end

        if (rd_state == RD_RESP) begin
            case (rd_target)
                TGT_S0: begin M_RDATA = S0_RDATA; M_RRESP = S0_RRESP; M_RVALID = S0_RVALID; S0_RREADY = M_RREADY; end
                TGT_S1: begin M_RDATA = S1_RDATA; M_RRESP = S1_RRESP; M_RVALID = S1_RVALID; S1_RREADY = M_RREADY; end
                TGT_S2: begin M_RDATA = S2_RDATA; M_RRESP = S2_RRESP; M_RVALID = S2_RVALID; S2_RREADY = M_RREADY; end
                TGT_S3: begin M_RDATA = S3_RDATA; M_RRESP = S3_RRESP; M_RVALID = S3_RVALID; S3_RREADY = M_RREADY; end
                default: begin M_RDATA = 32'h0000_0000; M_RRESP = 2'b10; M_RVALID = 1'b1; end
            endcase
        end
    end

endmodule
