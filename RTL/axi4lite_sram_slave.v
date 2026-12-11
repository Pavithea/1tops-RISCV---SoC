`timescale 1ns/1fs

// ============================================================================
// Module : axi4lite_sram_slave
// Purpose:
//   AXI4-Lite slave for one 16 KiB SRAM region.
//
// AXI behavior:
//   - AW and W are captured independently.
//   - A write begins only after both channels complete their handshakes.
//   - Read and write acceptance is arbitrated.
//   - Partial writes use read-modify-write.
//
// SRAM timing:
//   - Commands are presented before the macro active edge.
//   - Read data is captured one full cycle after the macro read edge.
// ============================================================================

module axi4lite_sram_slave (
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

    // ========================================================================
    // FSM STATE ENCODING
    // ========================================================================

    localparam [2:0] ST_IDLE               = 3'd0;
    localparam [2:0] ST_READ_ISSUE         = 3'd1;
    localparam [2:0] ST_READ_CAPTURE       = 3'd2;
    localparam [2:0] ST_READ_RESP          = 3'd3;
    localparam [2:0] ST_WRITE_READ_ISSUE   = 3'd4;
    localparam [2:0] ST_WRITE_READ_CAPTURE = 3'd5;
    localparam [2:0] ST_WRITE_ISSUE        = 3'd6;
    localparam [2:0] ST_WRITE_RESP         = 3'd7;

    reg [2:0] state;
    reg [2:0] next_state;

    // ========================================================================
    // INTERNAL REGISTERS
    // ========================================================================

    reg [31:0] awaddr_hold;
    reg        aw_pending;

    reg [31:0] wdata_hold;
    reg [ 3:0] wstrb_hold;
    reg        w_pending;

    reg [31:0] read_addr_q;
    reg [31:0] write_addr_q;
    reg [31:0] write_data_q;
    reg [ 3:0] write_strb_q;
    reg [31:0] merged_write_q;

    // SRAM interface signals
    reg  [ 9:0] sram_addr;
    reg  [ 1:0] sram_bank;
    reg  [35:0] sram_i;
    reg         sram_csb;
    reg         sram_web;

    wire [35:0] sram_o_sel;

    wire axi_idle = (state == ST_IDLE);

    // ========================================================================
    // AXI HANDSHAKE LOGIC
    // ========================================================================

    assign S_AXI_AWREADY = axi_idle && !aw_pending;

    assign S_AXI_WREADY = axi_idle && !w_pending;

    assign S_AXI_ARREADY = axi_idle &&
                           !aw_pending &&
                           !w_pending &&
                           !S_AXI_AWVALID &&
                           !S_AXI_WVALID;

    wire aw_hs = S_AXI_AWVALID && S_AXI_AWREADY;
    wire w_hs  = S_AXI_WVALID  && S_AXI_WREADY;
    wire ar_hs = S_AXI_ARVALID && S_AXI_ARREADY;

    wire aw_available = aw_pending || aw_hs;
    wire w_available  = w_pending  || w_hs;

    // Next-state logic for independently captured AXI write channels.
    // A completed write in ST_IDLE clears both pending flags, taking priority
    // over a same-cycle channel handshake. Invalid FSM states clear both flags.
    reg aw_pending_next;
    reg w_pending_next;

    always @(*) begin
        aw_pending_next =
            (state == ST_IDLE ||
             state == ST_READ_ISSUE ||
             state == ST_READ_CAPTURE ||
             state == ST_READ_RESP ||
             state == ST_WRITE_READ_ISSUE ||
             state == ST_WRITE_READ_CAPTURE ||
             state == ST_WRITE_ISSUE ||
             state == ST_WRITE_RESP) &&
            !(state == ST_IDLE && aw_available && w_available) &&
            (aw_pending || aw_hs);

        w_pending_next =
            (state == ST_IDLE ||
             state == ST_READ_ISSUE ||
             state == ST_READ_CAPTURE ||
             state == ST_READ_RESP ||
             state == ST_WRITE_READ_ISSUE ||
             state == ST_WRITE_READ_CAPTURE ||
             state == ST_WRITE_ISSUE ||
             state == ST_WRITE_RESP) &&
            !(state == ST_IDLE && aw_available && w_available) &&
            (w_pending || w_hs);
    end

    // ========================================================================
    // BYTE WRITE-MASK MERGE FUNCTION
    // ========================================================================

    function [31:0] merge_wstrb;
        input [31:0] old_word;
        input [31:0] new_word;
        input [ 3:0] strb;

        begin
            merge_wstrb = old_word;

            if (strb[0])
                merge_wstrb[7:0] = new_word[7:0];

            if (strb[1])
                merge_wstrb[15:8] = new_word[15:8];

            if (strb[2])
                merge_wstrb[23:16] = new_word[23:16];

            if (strb[3])
                merge_wstrb[31:24] = new_word[31:24];
        end
    endfunction

    // ========================================================================
    // SRAM COLLAR INSTANTIATION
    // ========================================================================

    sram_16kb_collar u_sram_16kb_collar (
        .clk       (clk),
        .mem_addr  (sram_addr),
        .mem_bank  (sram_bank),
        .mem_wdata (sram_i),
        .mem_csb   (sram_csb),
        .mem_web   (sram_web),
        .mem_rdata (sram_o_sel)
    );

    // ========================================================================
    // SRAM COMMAND GENERATION
    // ========================================================================

    always @(*) begin

        sram_addr = 10'd0;
        sram_bank = 2'd0;
        sram_i    = 36'd0;
        sram_csb  = 1'b1;
        sram_web  = 1'b1;

        case (state)

            ST_READ_ISSUE: begin
                sram_bank = read_addr_q[13:12];
                sram_addr = read_addr_q[11:2];
                sram_csb  = 1'b0;
                sram_web  = 1'b1;
            end

            ST_READ_CAPTURE: begin
                sram_bank = read_addr_q[13:12];
                sram_addr = read_addr_q[11:2];
            end

            ST_WRITE_READ_ISSUE: begin
                sram_bank = write_addr_q[13:12];
                sram_addr = write_addr_q[11:2];
                sram_csb  = 1'b0;
                sram_web  = 1'b1;
            end

            ST_WRITE_READ_CAPTURE: begin
                sram_bank = write_addr_q[13:12];
                sram_addr = write_addr_q[11:2];
            end

            ST_WRITE_ISSUE: begin
                sram_bank     = write_addr_q[13:12];
                sram_addr     = write_addr_q[11:2];
                sram_i[31:0]  = merged_write_q;
                sram_i[35:32] = 4'b0000;
                sram_csb      = 1'b0;
                sram_web      = 1'b0;
            end

            default: begin
            end

        endcase
    end

    // ========================================================================
    // FSM COMBINATIONAL NEXT-STATE LOGIC
    // ========================================================================

    always @(*) begin

        next_state = state;

        case (state)

            ST_IDLE: begin
                if (aw_available && w_available)
                    next_state = ST_WRITE_READ_ISSUE;

                else if (ar_hs)
                    next_state = ST_READ_ISSUE;
            end

            ST_READ_ISSUE: begin
                next_state = ST_READ_CAPTURE;
            end

            ST_READ_CAPTURE: begin
                next_state = ST_READ_RESP;
            end

            ST_READ_RESP: begin
                if (S_AXI_RVALID && S_AXI_RREADY)
                    next_state = ST_IDLE;
            end

            ST_WRITE_READ_ISSUE: begin
                next_state = ST_WRITE_READ_CAPTURE;
            end

            ST_WRITE_READ_CAPTURE: begin
                next_state = ST_WRITE_ISSUE;
            end

            ST_WRITE_ISSUE: begin
                next_state = ST_WRITE_RESP;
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

    // ========================================================================
    // FSM SEQUENTIAL STATE REGISTER
    // ========================================================================

    always @(posedge clk) begin

        if (rst)
            state <= ST_IDLE;

        else
            state <= next_state;

    end

    // ========================================================================
    // DATAPATH AND AXI CONTROL REGISTERS
    // ========================================================================

    always @(posedge clk) begin

        if (rst) begin

            awaddr_hold    <= 32'd0;
            aw_pending     <= 1'b0;

            wdata_hold     <= 32'd0;
            wstrb_hold     <= 4'd0;
            w_pending      <= 1'b0;

            read_addr_q    <= 32'd0;
            write_addr_q   <= 32'd0;
            write_data_q   <= 32'd0;
            write_strb_q   <= 4'd0;
            merged_write_q <= 32'd0;

            S_AXI_BRESP    <= 2'b00;
            S_AXI_BVALID   <= 1'b0;

            S_AXI_RDATA    <= 32'd0;
            S_AXI_RRESP    <= 2'b00;
            S_AXI_RVALID   <= 1'b0;

        end
        else begin

            // Single sequential update point for the pending registers.
            aw_pending <= aw_pending_next;
            w_pending  <= w_pending_next;

            // ------------------------------------------------------------
            // Capture AXI write address channel
            // ------------------------------------------------------------

            if (aw_hs) begin
                awaddr_hold <= S_AXI_AWADDR;
            end

            // ------------------------------------------------------------
            // Capture AXI write data channel
            // ------------------------------------------------------------

            if (w_hs) begin
                wdata_hold <= S_AXI_WDATA;
                wstrb_hold <= S_AXI_WSTRB;
            end

            // ------------------------------------------------------------
            // State-dependent datapath operations
            // ------------------------------------------------------------

            case (state)

                // --------------------------------------------------------
                // IDLE
                // --------------------------------------------------------

                ST_IDLE: begin

                    S_AXI_BVALID <= 1'b0;
                    S_AXI_RVALID <= 1'b0;

                    if (aw_available && w_available) begin

                        write_addr_q <= aw_pending ?
                                        awaddr_hold : S_AXI_AWADDR;

                        write_data_q <= w_pending ?
                                        wdata_hold : S_AXI_WDATA;

                        write_strb_q <= w_pending ?
                                        wstrb_hold : S_AXI_WSTRB;

                    end
                    else if (ar_hs) begin

                        read_addr_q <= S_AXI_ARADDR;

                    end

                end

                // --------------------------------------------------------
                // READ ISSUE
                // --------------------------------------------------------

                ST_READ_ISSUE: begin
                    // State transition handled by next_state logic.
                end

                // --------------------------------------------------------
                // READ CAPTURE
                // --------------------------------------------------------

                ST_READ_CAPTURE: begin

                    S_AXI_RDATA  <= sram_o_sel[31:0];
                    S_AXI_RRESP  <= 2'b00;
                    S_AXI_RVALID <= 1'b1;

                end

                // --------------------------------------------------------
                // READ RESPONSE
                // --------------------------------------------------------

                ST_READ_RESP: begin

                    if (S_AXI_RVALID && S_AXI_RREADY)
                        S_AXI_RVALID <= 1'b0;

                end

                // --------------------------------------------------------
                // WRITE READ ISSUE
                // --------------------------------------------------------

                ST_WRITE_READ_ISSUE: begin
                    // State transition handled by next_state logic.
                end

                // --------------------------------------------------------
                // WRITE READ CAPTURE
                // --------------------------------------------------------

                ST_WRITE_READ_CAPTURE: begin

                    merged_write_q <= merge_wstrb(
                        sram_o_sel[31:0],
                        write_data_q,
                        write_strb_q
                    );

                end

                // --------------------------------------------------------
                // WRITE ISSUE
                // --------------------------------------------------------

                ST_WRITE_ISSUE: begin

                    S_AXI_BRESP  <= 2'b00;
                    S_AXI_BVALID <= 1'b1;

                end

                // --------------------------------------------------------
                // WRITE RESPONSE
                // --------------------------------------------------------

                ST_WRITE_RESP: begin

                    if (S_AXI_BVALID && S_AXI_BREADY)
                        S_AXI_BVALID <= 1'b0;

                end

                // --------------------------------------------------------
                // DEFAULT
                // --------------------------------------------------------

                default: begin

                    S_AXI_BVALID <= 1'b0;
                    S_AXI_RVALID <= 1'b0;

                end

            endcase

        end
    end

endmodule
