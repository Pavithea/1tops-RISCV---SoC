`timescale 1ns/1fs

// ============================================================================
// Module : apb_spi_slave
// Purpose:
//   APB4 register wrapper around the existing SPI mode-0 master.
//
// Address map relative to BASE_ADDR:
//   0x00 CTRL   [0] START (write 1 to launch one 8-bit transfer)
//   0x04 STATUS [0] BUSY, [1] DONE
//   0x08 TX     [7:0] transmit byte
//   0x0C RX     [7:0] received byte
//   0x10 CLKDIV [15:0] half-period divider; SCLK = PCLK/(2*CLKDIV)
//
// Notes:
//   - APB is zero-wait-state.
//   - PSTRB is honored for writable registers.
//   - STATUS and RX are read-only.
//   - Writing CTRL byte lane 0 clears DONE/IRQ and optionally starts transfer.
// ============================================================================

module apb_spi_slave #(
    parameter [31:0] BASE_ADDR = 32'h1000_2000
)(
    input             PCLK,
    input             PRESETn,

    input      [31:0] PADDR,
    input             PSEL,
    input             PENABLE,
    input             PWRITE,
    input      [31:0] PWDATA,
    input      [ 3:0] PSTRB,

    output            PREADY,
    output reg [31:0] PRDATA,
    output            PSLVERR,

    output            spi_sclk,
    output            spi_mosi,
    input             spi_miso,
    output reg        spi_irq,
    output            spi_cs_n
);

    localparam [7:0] CTRL_REG   = 8'h00;
    localparam [7:0] STATUS_REG = 8'h04;
    localparam [7:0] TX_REG     = 8'h08;
    localparam [7:0] RX_REG     = 8'h0C;
    localparam [7:0] CLKDIV_REG = 8'h10;
    localparam [31:0] APB_SIZE   = 32'h0000_1000;

    reg [31:0] ctrl_reg;
    reg [31:0] status_reg;
    reg [31:0] tx_reg;
    reg [31:0] rx_reg;
    reg [31:0] clkdiv_reg;
    reg        start_pulse;

    wire [7:0] spi_rx_data;
    wire       spi_busy;
    wire       spi_done;

    wire [31:0] addr_offset  = PADDR - BASE_ADDR;
    wire [7:0]  reg_addr     = addr_offset[7:0];
    wire        addr_in_range = (PADDR >= BASE_ADDR) &&
                                 (PADDR < (BASE_ADDR + APB_SIZE));

    wire apb_access = PSEL && PENABLE;
    wire apb_write  = apb_access && PWRITE;

    // Compare the complete local offset. Using only addr_offset[7:0]
    // would incorrectly alias BASE+0x100, BASE+0x200, and similar addresses.
    wire read_addr_valid = (addr_offset == 32'h0000_0000) ||
                           (addr_offset == 32'h0000_0004) ||
                           (addr_offset == 32'h0000_0008) ||
                           (addr_offset == 32'h0000_000C) ||
                           (addr_offset == 32'h0000_0010);

    wire write_addr_valid = (addr_offset == 32'h0000_0000) ||
                            (addr_offset == 32'h0000_0008) ||
                            (addr_offset == 32'h0000_0010);

    assign PREADY  = 1'b1;
    assign PSLVERR = apb_access &&
                     (!addr_in_range ||
                      (PWRITE && !write_addr_valid) ||
                      (!PWRITE && !read_addr_valid));

    function [31:0] merge_wstrb;
        input [31:0] old_data;
        input [31:0] new_data;
        input [3:0]  wstrb;
        integer i;
        begin
            merge_wstrb = old_data;
            for (i = 0; i < 4; i = i + 1)
                if (wstrb[i])
                    merge_wstrb[i*8 +: 8] = new_data[i*8 +: 8];
        end
    endfunction

    wire [31:0] merged_ctrl   = merge_wstrb(ctrl_reg,   PWDATA, PSTRB);
    wire [31:0] merged_tx     = merge_wstrb(tx_reg,     PWDATA, PSTRB);
    wire [31:0] merged_clkdiv = merge_wstrb(clkdiv_reg, PWDATA, PSTRB);

    // Prevent a zero divider from causing a 16-bit underflow in the SPI engine.
    wire [15:0] effective_clk_div = (clkdiv_reg[15:0] == 16'd0) ?
                                    16'd1 : clkdiv_reg[15:0];

    spi_master spi_master_i (
        .clk      (PCLK),
        .rst      (~PRESETn),
        .start    (start_pulse),
        .tx_data  (tx_reg[7:0]),
        .clk_div  (effective_clk_div),
        .rx_data  (spi_rx_data),
        .busy     (spi_busy),
        .done     (spi_done),
        .spi_sclk (spi_sclk),
        .spi_mosi (spi_mosi),
        .spi_miso (spi_miso),
        .spi_cs_n (spi_cs_n)
    );

    always @(posedge PCLK) begin
        if (!PRESETn) begin
            ctrl_reg    <= 32'd0;
            status_reg  <= 32'd0;
            tx_reg      <= 32'd0;
            rx_reg      <= 32'd0;
            clkdiv_reg  <= 32'd10;
            start_pulse <= 1'b0;
            spi_irq     <= 1'b0;
        end else begin
            start_pulse   <= 1'b0;
            status_reg[0] <= spi_busy;

            // DONE and IRQ are set by SPI completion and cleared by a
            // CTRL byte-lane-0 write. The clear has priority, matching the
            // original later nonblocking assignments in this clocked block.
            status_reg[1] <=
                (apb_write && addr_in_range && write_addr_valid &&
                 (reg_addr == CTRL_REG) && PSTRB[0]) ? 1'b0 :
                spi_done ? 1'b1 : status_reg[1];

            spi_irq <=
                (apb_write && addr_in_range && write_addr_valid &&
                 (reg_addr == CTRL_REG) && PSTRB[0]) ? 1'b0 :
                spi_done ? 1'b1 : spi_irq;

            if (spi_done) begin
                rx_reg        <= {24'd0, spi_rx_data};
            end

            if (apb_write && addr_in_range && write_addr_valid) begin
                case (reg_addr)
                    CTRL_REG: begin
                        ctrl_reg <= merged_ctrl;
                        // START and IRQ/DONE control reside in byte lane 0.
                        if (PSTRB[0]) begin
                            if (merged_ctrl[0])
                                start_pulse <= 1'b1;
                        end
                    end

                    TX_REG:
                        tx_reg <= merged_tx;

                    CLKDIV_REG:
                        clkdiv_reg <= merged_clkdiv;

                    default:
                        ;
                endcase
            end
        end
    end

    always @(*) begin
        if (!addr_in_range || !read_addr_valid) begin
            PRDATA = 32'h0000_0000;
        end else case (reg_addr)
            CTRL_REG:   PRDATA = ctrl_reg;
            STATUS_REG: PRDATA = status_reg;
            TX_REG:     PRDATA = tx_reg;
            RX_REG:     PRDATA = rx_reg;
            CLKDIV_REG: PRDATA = clkdiv_reg;
            default:    PRDATA = 32'h0000_0000;
        endcase
    end

endmodule
