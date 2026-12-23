// =============================================================================
// Module      : uart16550_apb
// Description : APB4 slave presenting a 16550-compatible register interface
//               (matches the programming model of the PULP apb_uart / classic
//               NS16550A) on top of uart16550_core. Word-aligned register
//               offsets (each classic byte-register lives in bits [7:0] of
//               its own 32-bit word) since this is a 32-bit APB bus:
//
//   0x00  RBR (R, DLAB=0) / THR (W, DLAB=0) / DLL (R/W, DLAB=1)
//   0x04  IER (R/W, DLAB=0)                 / DLM (R/W, DLAB=1)
//   0x08  IIR (R)  / FCR (W)
//   0x0C  LCR (R/W)                    -- bit7 = DLAB
//   0x10  MCR (R/W)
//   0x14  LSR (R)                      -- error bits (OE/PE/FE/BI) clear on read
//   0x18  MSR (R)                      -- delta bits clear on read
//   0x1C  SCR (R/W)                    -- scratch, no function
//
// Known simplifications vs. a full NS16550A:
//   - No character-timeout interrupt (CTI); only RLS/RDA/THRE/MSR causes.
//   - THRE interrupt is level-sensitive on tx_fifo_empty (real silicon is a
//     one-shot cleared by an IIR read while THRE is the active cause).
//   - LSR bit7 (FIFO data error) is simply OR(PE,FE,BI) rather than tracking
//     per-byte error tags through the FIFO.
//   - Only the first stop bit is sampled for framing (matches common
//     receiver behavior, including real NS16550A implementations).
// =============================================================================
`timescale 1ns/1ps
module uart16550_apb #(
    parameter integer ADDR_WIDTH = 8,
    parameter integer FIFO_DEPTH = 16
) (
    // ---------------- APB4 slave ----------------
    input  wire                  PCLK,
    input  wire                  PRESETn,
    input  wire                  PSEL,
    input  wire                  PENABLE,
    input  wire                  PWRITE,
    input  wire [ADDR_WIDTH-1:0] PADDR,
    input  wire [31:0]           PWDATA,
    output reg  [31:0]           PRDATA,
    output wire                  PREADY,
    output wire                  PSLVERR,

    // ---------------- serial pins ----------------
    output wire                  uart_txd,
    input  wire                  uart_rxd,

    // ---------------- modem control/status pins (optional; tie off if unused) ----------------
    output wire                  uart_rts_n,
    output wire                  uart_dtr_n,
    output wire                  uart_out1_n,
    output wire                  uart_out2_n,
    input  wire                  uart_cts_n,
    input  wire                  uart_dsr_n,
    input  wire                  uart_ri_n,
    input  wire                  uart_dcd_n,

    output wire                  uart_irq
);

    localparam [7:0] ADDR_RBR_THR_DLL = 8'h00;
    localparam [7:0] ADDR_IER_DLM     = 8'h04;
    localparam [7:0] ADDR_IIR_FCR     = 8'h08;
    localparam [7:0] ADDR_LCR         = 8'h0C;
    localparam [7:0] ADDR_MCR         = 8'h10;
    localparam [7:0] ADDR_LSR         = 8'h14;
    localparam [7:0] ADDR_MSR         = 8'h18;
    localparam [7:0] ADDR_SCR         = 8'h1C;

    wire [7:0] waddr  = PADDR[7:0];
    wire       access = PSEL & PENABLE;

    // -----------------------------------------------------------------
    // Register storage
    // -----------------------------------------------------------------
    reg [15:0] divisor_reg;      // DLL/DLM combined
    reg [3:0]  ier_reg;          // {EMSI, ELSI, ETHREI, ERDAI}
    reg [7:0]  lcr_reg;          // bit7=DLAB, bit5=STICK, bit4=EPS, bit3=PEN, bit2=STB, [1:0]=WLS
    reg [4:0]  mcr_reg;          // {LOOP, OUT2, OUT1, RTS, DTR}
    reg [7:0]  scr_reg;
    reg        fifo_enable;      // FCR bit0
    reg [1:0]  fcr_trigger_sel;  // FCR[7:6]

    wire dlab = lcr_reg[7];

    wire [1:0] word_len     = lcr_reg[1:0];
    wire       stop_bits2   = lcr_reg[2];
    wire       parity_en    = lcr_reg[3];
    wire       parity_even  = lcr_reg[4];
    wire       parity_stick = lcr_reg[5];
    wire       break_ctrl   = lcr_reg[6];

    wire       loopback_en  = mcr_reg[4];

    // effective RX trigger level in bytes (16-byte FIFO trigger table);
    // when FIFO disabled, force trigger=1 for 16450-style single-byte IRQs
    reg [4:0] rx_trigger_level;
    always @(*) begin
        if (!fifo_enable) begin
            rx_trigger_level = 5'd1;
        end else begin
            case (fcr_trigger_sel)
                2'b00: rx_trigger_level = 5'd1;
                2'b01: rx_trigger_level = 5'd4;
                2'b10: rx_trigger_level = 5'd8;
                default: rx_trigger_level = (FIFO_DEPTH >= 14) ? 5'd14 : FIFO_DEPTH[4:0];
            endcase
        end
    end

    // -----------------------------------------------------------------
    // FIFO reset pulses (FCR bit1 = RX reset, bit2 = TX reset), one-shot
    // -----------------------------------------------------------------
    reg rx_fifo_reset_pulse, tx_fifo_reset_pulse;
    wire wr_fcr = access & PWRITE & (waddr == ADDR_IIR_FCR);

    // -----------------------------------------------------------------
    // Core datapath
    // -----------------------------------------------------------------
    wire       tx_fifo_full, tx_fifo_empty, tx_idle_line;
    wire [4:0] tx_fifo_count;

    wire [7:0] rx_rd_data;
    wire       rx_fifo_full, rx_fifo_empty, rx_at_trigger;
    wire [4:0] rx_fifo_count;
    wire       rx_parity_error_pulse, rx_framing_error_pulse, rx_break_detect_pulse, rx_overrun_pulse;

    wire wr_thr = access & PWRITE & !dlab & (waddr == ADDR_RBR_THR_DLL);
    wire rd_rbr = access & !PWRITE & !dlab & (waddr == ADDR_RBR_THR_DLL);

    wire tx_wr_en = wr_thr & !tx_fifo_full;
    assign PREADY  = wr_thr ? !tx_fifo_full : 1'b1;
    assign PSLVERR = 1'b0;

    uart16550_core #(.FIFO_DEPTH(FIFO_DEPTH)) u_core (
        .clk              (PCLK),
        .rst_n            (PRESETn),
        .divisor          (divisor_reg),
        .word_len         (word_len),
        .stop_bits2       (stop_bits2),
        .parity_en        (parity_en),
        .parity_even      (parity_even),
        .parity_stick     (parity_stick),
        .break_ctrl       (break_ctrl),
        .loopback_en      (loopback_en),
        .tx_fifo_reset    (tx_fifo_reset_pulse),
        .rx_fifo_reset    (rx_fifo_reset_pulse),
        .rx_trigger_level (rx_trigger_level),
        .tx_wr_data       (PWDATA[7:0]),
        .tx_wr_en         (tx_wr_en),
        .tx_fifo_full     (tx_fifo_full),
        .tx_fifo_empty    (tx_fifo_empty),
        .tx_fifo_count    (tx_fifo_count),
        .tx_idle_line     (tx_idle_line),
        .rx_rd_data       (rx_rd_data),
        .rx_rd_en         (rd_rbr),
        .rx_fifo_full     (rx_fifo_full),
        .rx_fifo_empty    (rx_fifo_empty),
        .rx_fifo_count    (rx_fifo_count),
        .rx_at_trigger    (rx_at_trigger),
        .rx_parity_error  (rx_parity_error_pulse),
        .rx_framing_error (rx_framing_error_pulse),
        .rx_break_detect  (rx_break_detect_pulse),
        .rx_overrun_error (rx_overrun_pulse),
        .uart_txd         (uart_txd),
        .uart_rxd         (uart_rxd)
    );

    // -----------------------------------------------------------------
    // Modem control outputs (active-low pins). In loopback mode these
    // stay deasserted externally; internal MSR reads back MCR per the
    // standard 16550 loopback diagnostic mapping (see below).
    // -----------------------------------------------------------------
    assign uart_dtr_n  = loopback_en ? 1'b1 : ~mcr_reg[0];
    assign uart_rts_n  = loopback_en ? 1'b1 : ~mcr_reg[1];
    assign uart_out1_n = loopback_en ? 1'b1 : ~mcr_reg[2];
    assign uart_out2_n = loopback_en ? 1'b1 : ~mcr_reg[3];

    // Modem status inputs, muxed for loopback diagnostic mode
    // (CTS<-RTS, DSR<-DTR, RI<-OUT1, DCD<-OUT2)
    wire cts_lvl = loopback_en ? mcr_reg[1] : ~uart_cts_n;
    wire dsr_lvl = loopback_en ? mcr_reg[0] : ~uart_dsr_n;
    wire ri_lvl  = loopback_en ? mcr_reg[2] : ~uart_ri_n;
    wire dcd_lvl = loopback_en ? mcr_reg[3] : ~uart_dcd_n;

    reg cts_prev, dsr_prev, ri_prev, dcd_prev;
    reg dcts, ddsr, teri, ddcd;   // MSR delta bits, cleared on MSR read

    wire rd_msr = access & !PWRITE & (waddr == ADDR_MSR);

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            cts_prev <= 1'b0; dsr_prev <= 1'b0; ri_prev <= 1'b0; dcd_prev <= 1'b0;
            dcts <= 1'b0; ddsr <= 1'b0; teri <= 1'b0; ddcd <= 1'b0;
        end else begin
            cts_prev <= cts_lvl; dsr_prev <= dsr_lvl; ri_prev <= ri_lvl; dcd_prev <= dcd_lvl;

            // One assignment per delta flag. MSR read-clear has priority
            // over a newly detected modem transition, matching the original
            // later nonblocking assignments in this clocked process.
            dcts <= rd_msr ? 1'b0 :
                    ((cts_lvl != cts_prev) ? 1'b1 : dcts);

            ddsr <= rd_msr ? 1'b0 :
                    ((dsr_lvl != dsr_prev) ? 1'b1 : ddsr);

            teri <= rd_msr ? 1'b0 :
                    ((ri_prev && !ri_lvl) ? 1'b1 : teri);

            ddcd <= rd_msr ? 1'b0 :
                    ((dcd_lvl != dcd_prev) ? 1'b1 : ddcd);
        end
    end

    wire msr_delta_any = dcts | ddsr | teri | ddcd;

    // -----------------------------------------------------------------
    // LSR sticky error bits (cleared on LSR read)
    // -----------------------------------------------------------------
    reg lsr_oe, lsr_pe, lsr_fe, lsr_bi;
    wire rd_lsr = access & !PWRITE & (waddr == ADDR_LSR);

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            lsr_oe <= 1'b0; lsr_pe <= 1'b0; lsr_fe <= 1'b0; lsr_bi <= 1'b0;
        end else begin
            // One assignment per sticky error flag. On an LSR read,
            // retain a new error arriving in the same cycle; otherwise
            // accumulate errors until software reads LSR.
            lsr_oe <= rd_lsr ? rx_overrun_pulse :
                      (lsr_oe | rx_overrun_pulse);

            lsr_pe <= rd_lsr ? rx_parity_error_pulse :
                      (lsr_pe | rx_parity_error_pulse);

            lsr_fe <= rd_lsr ? rx_framing_error_pulse :
                      (lsr_fe | rx_framing_error_pulse);

            lsr_bi <= rd_lsr ? rx_break_detect_pulse :
                      (lsr_bi | rx_break_detect_pulse);
        end
    end

    wire [7:0] lsr_bits = {
        (lsr_pe | lsr_fe | lsr_bi),  // bit7: FIFO data error (simplified)
        tx_idle_line,                 // bit6: TEMT
        tx_fifo_empty,                 // bit5: THRE
        lsr_bi,                        // bit4: BI
        lsr_fe,                        // bit3: FE
        lsr_pe,                        // bit2: PE
        lsr_oe,                        // bit1: OE
        !rx_fifo_empty                 // bit0: DR
    };

    // -----------------------------------------------------------------
    // Register writes
    // -----------------------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            divisor_reg          <= 16'd1;
            ier_reg              <= 4'b0000;
            lcr_reg              <= 8'h03;   // default 8N1
            mcr_reg              <= 5'b00000;
            scr_reg              <= 8'h00;
            fifo_enable          <= 1'b0;
            fcr_trigger_sel      <= 2'b00;
            rx_fifo_reset_pulse  <= 1'b0;
            tx_fifo_reset_pulse  <= 1'b0;
        end else begin
            rx_fifo_reset_pulse <= 1'b0;
            tx_fifo_reset_pulse <= 1'b0;

            if (access && PWRITE) begin
                case (waddr)
                    ADDR_RBR_THR_DLL: if (dlab) divisor_reg[7:0]  <= PWDATA[7:0];
                    ADDR_IER_DLM:     if (dlab) divisor_reg[15:8] <= PWDATA[7:0];
                                        else       ier_reg           <= PWDATA[3:0];
                    ADDR_IIR_FCR: begin
                        fifo_enable         <= PWDATA[0];
                        rx_fifo_reset_pulse <= PWDATA[1];
                        tx_fifo_reset_pulse <= PWDATA[2];
                        fcr_trigger_sel     <= PWDATA[7:6];
                    end
                    ADDR_LCR: lcr_reg <= PWDATA[7:0];
                    ADDR_MCR: mcr_reg <= PWDATA[4:0];
                    ADDR_SCR: scr_reg <= PWDATA[7:0];
                    default: ; // RBR/IIR/LSR/MSR are read-only at these addresses
                endcase
            end
        end
    end

    // -----------------------------------------------------------------
    // IIR priority encoder (highest to lowest: RLS > RDA > THRE > MSR)
    // -----------------------------------------------------------------
    wire rls_pending  = ier_reg[2] & (lsr_oe | lsr_pe | lsr_fe | lsr_bi);
    wire rda_pending  = ier_reg[0] & rx_at_trigger;
    wire thre_pending = ier_reg[1] & tx_fifo_empty;
    wire ms_pending   = ier_reg[3] & msr_delta_any;

    reg [3:0] iir_code;
    always @(*) begin
        if (rls_pending)       iir_code = 4'b0110;  // 011 + int-pending(0)
        else if (rda_pending)  iir_code = 4'b0100;  // 010
        else if (thre_pending) iir_code = 4'b0010;  // 001
        else if (ms_pending)   iir_code = 4'b0000;  // 000
        else                   iir_code = 4'b0001;  // no interrupt pending
    end

    assign uart_irq = !iir_code[0];

    wire [1:0] iir_fifo_bits = fifo_enable ? 2'b11 : 2'b00;

    // -----------------------------------------------------------------
    // Read mux
    // -----------------------------------------------------------------
    always @(*) begin
        PRDATA = 32'h0000_0000;
        if (access && !PWRITE) begin
            case (waddr)
                ADDR_RBR_THR_DLL: PRDATA = dlab ? {24'h0, divisor_reg[7:0]} : {24'h0, rx_rd_data};
                ADDR_IER_DLM:     PRDATA = dlab ? {24'h0, divisor_reg[15:8]} : {28'h0, ier_reg};
                ADDR_IIR_FCR:     PRDATA = {24'h0, iir_fifo_bits, 2'b00, iir_code};
                ADDR_LCR:         PRDATA = {24'h0, lcr_reg};
                ADDR_MCR:         PRDATA = {27'h0, mcr_reg};
                ADDR_LSR:         PRDATA = {24'h0, lsr_bits};
                ADDR_MSR:         PRDATA = {16'h0, dcd_lvl, ri_lvl, dsr_lvl, cts_lvl, ddcd, teri, ddsr, dcts};
                ADDR_SCR:         PRDATA = {24'h0, scr_reg};
                default:          PRDATA = 32'h0000_0000;
            endcase
        end
    end

endmodule
