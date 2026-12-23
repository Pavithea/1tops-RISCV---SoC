`timescale 1ns/1fs

// ============================================================================
// Module : axi4lite_boot_rom
// Purpose:
//   Read-only 4 KiB AXI4-Lite Boot ROM.
//
// AXI correctness:
//   - AW and W channels are captured independently.
//   - A write response is generated only after both halves are received.
//   - Writes return SLVERR.
//   - Read acceptance is blocked when a write half is pending, preventing an
//     acknowledged request from being lost during simultaneous activity.
// ============================================================================
module axi4lite_boot_rom (
    input             clk,
    input             rst,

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
    input             S_AXI_RREADY
);
    localparam [1:0] ST_IDLE       = 2'd0;
    localparam [1:0] ST_READ_RESP  = 2'd1;
    localparam [1:0] ST_WRITE_RESP = 2'd2;

    reg [1:0] state;
    reg [1:0] next_state;
    reg        aw_pending;
    reg        w_pending;

    wire idle = (state == ST_IDLE);
    assign S_AXI_AWREADY = !rst && idle && !aw_pending;
    assign S_AXI_WREADY  = !rst && idle && !w_pending;
    assign S_AXI_ARREADY = !rst && idle && !aw_pending && !w_pending &&
                           !S_AXI_AWVALID && !S_AXI_WVALID;

    wire aw_hs = S_AXI_AWVALID && S_AXI_AWREADY;
    wire w_hs  = S_AXI_WVALID  && S_AXI_WREADY;
    wire ar_hs = S_AXI_ARVALID && S_AXI_ARREADY;
    wire complete_write = (aw_pending || aw_hs) && (w_pending || w_hs);

    // Pending-bit next values. A completed write clears both pending bits;
    // otherwise each accepted AXI channel sets its own pending bit.
    // Invalid FSM encodings retain the original default-branch clear behavior.
    wire aw_pending_next =
        (state == ST_IDLE && complete_write) ? 1'b0 :
        aw_hs ? 1'b1 :
        ((state != ST_IDLE &&
          state != ST_READ_RESP &&
          state != ST_WRITE_RESP) ? 1'b0 : aw_pending);

    wire w_pending_next =
        (state == ST_IDLE && complete_write) ? 1'b0 :
        w_hs ? 1'b1 :
        ((state != ST_IDLE &&
          state != ST_READ_RESP &&
          state != ST_WRITE_RESP) ? 1'b0 : w_pending);


    function [31:0] rom_word;
        input [9:0] word_addr;
        begin
            case (word_addr)
                10'd0: rom_word = 32'h0002_4137; // lui sp, 0x00024
                10'd1: rom_word = 32'h0001_02b7; // lui t0, 0x00010
                10'd2: rom_word = 32'h0002_8067; // jalr x0, 0(t0)
                default: rom_word = 32'h0000_0013; // nop
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // FSM combinational next-state logic.
    // ------------------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            ST_IDLE: begin
                // Preserve write-over-read priority when both are eligible.
                if (complete_write)
                    next_state = ST_WRITE_RESP;
                else if (ar_hs)
                    next_state = ST_READ_RESP;
                else
                    next_state = ST_IDLE;
            end

            ST_READ_RESP: begin
                if (S_AXI_RVALID && S_AXI_RREADY)
                    next_state = ST_IDLE;
            end

            ST_WRITE_RESP: begin
                if (S_AXI_BVALID && S_AXI_BREADY)
                    next_state = ST_IDLE;
            end

            default: begin
                next_state = ST_IDLE;
            end
        endcase
    end

    // ------------------------------------------------------------------------
    // Dedicated sequential FSM state register.
    // Synchronous active-high reset is preserved.
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst)
            state <= ST_IDLE;
        else
            state <= next_state;
    end

    always @(posedge clk) begin
        if (rst) begin
            aw_pending     <= 1'b0;
            w_pending      <= 1'b0;
            S_AXI_BRESP    <= 2'b00;
            S_AXI_BVALID   <= 1'b0;
            S_AXI_RDATA    <= 32'd0;
            S_AXI_RRESP    <= 2'b00;
            S_AXI_RVALID   <= 1'b0;
        end else begin
            aw_pending <= aw_pending_next;
            w_pending  <= w_pending_next;

            case (state)
                ST_IDLE: begin
                    S_AXI_BVALID <= 1'b0;
                    S_AXI_RVALID <= 1'b0;

                    if (complete_write) begin
                        // Both independent write-channel handshakes have completed;
                        // the ROM now returns the required write error response.
                        S_AXI_BRESP  <= 2'b10;
                        S_AXI_BVALID <= 1'b1;
                    end else if (ar_hs) begin
                        S_AXI_RDATA  <= rom_word(S_AXI_ARADDR[11:2]);
                        S_AXI_RRESP  <= 2'b00;
                        S_AXI_RVALID <= 1'b1;
                    end
                end

                ST_READ_RESP: begin
                    if (S_AXI_RVALID && S_AXI_RREADY) begin
                        S_AXI_RVALID <= 1'b0;
                    end
                end

                ST_WRITE_RESP: begin
                    if (S_AXI_BVALID && S_AXI_BREADY) begin
                        S_AXI_BVALID <= 1'b0;
                        S_AXI_BRESP  <= 2'b00;
                    end
                end

                default: begin
                    S_AXI_BVALID <= 1'b0;
                    S_AXI_RVALID <= 1'b0;
                end
            endcase
        end
    end

endmodule
