`timescale 1ns/1fs

// ============================================================================
// Module : axi4lite_to_apb_bridge
// Purpose:
//   Single-clock AXI4-Lite slave to APB4 master bridge for the RV32I SoC.
//
// Clocking:
//   - Intended PCLK/ACLK: 25 MHz (40 ns period).
//   - AXI and APB use the same clk input; no clock divider or CDC is required.
//   - The RTL contains no frequency-dependent delay logic and remains portable.
//
// Supported behavior:
//   - One APB transaction is executed at a time.
//   - AXI AW and W channels are accepted independently and paired in order.
//   - One queued AW, W, and AR item can be buffered while another transaction
//     or AXI response is active.
//   - APB wait states are supported by holding all APB control/data signals
//     stable until PREADY is asserted.
//   - APB PSLVERR is converted to AXI SLVERR (2'b10).
//   - AXI bursts are not applicable to AXI4-Lite.
// ============================================================================

module axi4lite_to_apb_bridge (
    input             clk,
    input             rst,  // Active-high synchronous reset

    // ------------------------------------------------------------------------
    // AXI4-Lite slave interface: connect to one AXI interconnect slave port
    // ------------------------------------------------------------------------
    input      [31:0] S_AXI_AWADDR,
    input             S_AXI_AWVALID,
    output            S_AXI_AWREADY,

    input      [31:0] S_AXI_WDATA,
    input      [ 3:0] S_AXI_WSTRB,
    input             S_AXI_WVALID,
    output            S_AXI_WREADY,

    output reg [ 1:0] S_AXI_BRESP,
    output reg        S_AXI_BVALID,
    input             S_AXI_BREADY,

    input      [31:0] S_AXI_ARADDR,
    input             S_AXI_ARVALID,
    output            S_AXI_ARREADY,

    output reg [31:0] S_AXI_RDATA,
    output reg [ 1:0] S_AXI_RRESP,
    output reg        S_AXI_RVALID,
    input             S_AXI_RREADY,

    // ------------------------------------------------------------------------
    // APB4 master interface: connect to apb_peripheral_decoder
    // ------------------------------------------------------------------------
    output reg [31:0] PADDR,
    output reg        PSEL,
    output reg        PENABLE,
    output reg        PWRITE,
    output reg [31:0] PWDATA,
    output reg [ 3:0] PSTRB,

    input      [31:0] PRDATA,
    input             PREADY,
    input             PSLVERR
);

    localparam [2:0] ST_IDLE       = 3'd0;
    localparam [2:0] ST_APB_SETUP  = 3'd1;
    localparam [2:0] ST_APB_ACCESS = 3'd2;
    localparam [2:0] ST_AXI_BRESP  = 3'd3;
    localparam [2:0] ST_AXI_RRESP  = 3'd4;

    reg [2:0] state;

    // One-entry holding registers for independent AXI channels.
    reg [31:0] awaddr_hold;
    reg        aw_pending;

    reg [31:0] wdata_hold;
    reg [ 3:0] wstrb_hold;
    reg        w_pending;

    reg [31:0] araddr_hold;
    reg        ar_pending;

    // A channel can accept one new item whenever its holding register is free.
    // This remains true while an earlier APB operation or AXI response is active.
    assign S_AXI_AWREADY = !rst && !aw_pending;
    assign S_AXI_WREADY  = !rst && !w_pending;
    assign S_AXI_ARREADY = !rst && !ar_pending;

    wire aw_hs = S_AXI_AWVALID && S_AXI_AWREADY;
    wire w_hs  = S_AXI_WVALID  && S_AXI_WREADY;
    wire ar_hs = S_AXI_ARVALID && S_AXI_ARREADY;

    // Include a value accepted on the current edge when deciding whether a
    // complete request is available in ST_IDLE.
    wire aw_available = aw_pending || aw_hs;
    wire w_available  = w_pending  || w_hs;
    wire ar_available = ar_pending || ar_hs;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state          <= ST_IDLE;

            awaddr_hold    <= 32'h0000_0000;
            aw_pending     <= 1'b0;
            wdata_hold     <= 32'h0000_0000;
            wstrb_hold     <= 4'b0000;
            w_pending      <= 1'b0;
            araddr_hold    <= 32'h0000_0000;
            ar_pending     <= 1'b0;

            S_AXI_BRESP    <= 2'b00;
            S_AXI_BVALID   <= 1'b0;
            S_AXI_RDATA    <= 32'h0000_0000;
            S_AXI_RRESP    <= 2'b00;
            S_AXI_RVALID   <= 1'b0;

            PADDR          <= 32'h0000_0000;
            PSEL           <= 1'b0;
            PENABLE        <= 1'b0;
            PWRITE         <= 1'b0;
            PWDATA         <= 32'h0000_0000;
            PSTRB          <= 4'b0000;
        end else begin
            // ---------------------------------------------------------------
            // Capture independent AXI request channels.
            // ---------------------------------------------------------------
            if (aw_hs) begin
                awaddr_hold <= S_AXI_AWADDR;
                aw_pending  <= 1'b1;
            end

            if (w_hs) begin
                wdata_hold <= S_AXI_WDATA;
                wstrb_hold <= S_AXI_WSTRB;
                w_pending  <= 1'b1;
            end

            if (ar_hs) begin
                araddr_hold <= S_AXI_ARADDR;
                ar_pending  <= 1'b1;
            end

            case (state)
                // -----------------------------------------------------------
                // Select a complete AXI request. Writes have priority when a
                // complete write and a read are both waiting.
                // -----------------------------------------------------------
                ST_IDLE: begin
                    PSEL    <= 1'b0;
                    PENABLE <= 1'b0;

                    if (aw_available && w_available) begin
                        PADDR  <= aw_pending ? awaddr_hold : S_AXI_AWADDR;
                        PWRITE <= 1'b1;
                        PWDATA <= w_pending ? wdata_hold : S_AXI_WDATA;
                        PSTRB  <= w_pending ? wstrb_hold : S_AXI_WSTRB;
                        PSEL   <= 1'b1;

                        // The selected values are now copied into APB regs.
                        aw_pending <= 1'b0;
                        w_pending  <= 1'b0;
                        state      <= ST_APB_SETUP;
                    end else if (ar_available) begin
                        PADDR  <= ar_pending ? araddr_hold : S_AXI_ARADDR;
                        PWRITE <= 1'b0;
                        PWDATA <= 32'h0000_0000;
                        PSTRB  <= 4'b0000;
                        PSEL   <= 1'b1;

                        ar_pending <= 1'b0;
                        state      <= ST_APB_SETUP;
                    end
                end

                // APB setup phase: PSEL=1, PENABLE=0 for one full clock cycle.
                ST_APB_SETUP: begin
                    PSEL    <= 1'b1;
                    PENABLE <= 1'b1;
                    state   <= ST_APB_ACCESS;
                end

                // APB access phase: hold address/control/data stable until the
                // selected APB slave asserts PREADY.
                ST_APB_ACCESS: begin
                    PSEL    <= 1'b1;
                    PENABLE <= 1'b1;

                    if (PREADY) begin
                        PSEL    <= 1'b0;
                        PENABLE <= 1'b0;

                        if (PWRITE) begin
                            S_AXI_BRESP  <= PSLVERR ? 2'b10 : 2'b00;
                            S_AXI_BVALID <= 1'b1;
                            state        <= ST_AXI_BRESP;
                        end else begin
                            S_AXI_RDATA  <= PRDATA;
                            S_AXI_RRESP  <= PSLVERR ? 2'b10 : 2'b00;
                            S_AXI_RVALID <= 1'b1;
                            state        <= ST_AXI_RRESP;
                        end
                    end
                end

                // Hold AXI write response until the master accepts it.
                ST_AXI_BRESP: begin
                    if (S_AXI_BVALID && S_AXI_BREADY) begin
                        S_AXI_BVALID <= 1'b0;
                        S_AXI_BRESP  <= 2'b00;
                        state        <= ST_IDLE;
                    end
                end

                // Hold AXI read data/response until the master accepts it.
                ST_AXI_RRESP: begin
                    if (S_AXI_RVALID && S_AXI_RREADY) begin
                        S_AXI_RVALID <= 1'b0;
                        S_AXI_RRESP  <= 2'b00;
                        state        <= ST_IDLE;
                    end
                end

                default: begin
                    state        <= ST_IDLE;
                    PSEL         <= 1'b0;
                    PENABLE      <= 1'b0;
                    S_AXI_BVALID <= 1'b0;
                    S_AXI_RVALID <= 1'b0;
                end
            endcase
        end
    end

endmodule
