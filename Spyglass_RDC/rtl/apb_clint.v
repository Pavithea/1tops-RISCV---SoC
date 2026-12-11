`timescale 1ns/1fs

// ============================================================================
// Module : apb_clint
// Purpose:
//   APB4 Core Local Interruptor for machine software and timer interrupts.
//
// Default absolute base address: 0x1000_5000
// Register offsets:
//   0x00 MSIP
//   0x08 MTIMECMP low
//   0x0C MTIMECMP high
//   0x10 MTIME low
//   0x14 MTIME high
//   0x18 MTIME_FREQ_HZ read-only platform timebase frequency
//
// MTIME increments once per system-clock cycle. SYS_CLK_HZ makes the timebase
// discoverable and keeps software/boot-time assumptions consistent.
// Absolute APB addresses are decoded relative to BASE_ADDR.
// ============================================================================

module apb_clint #(
    parameter [31:0] BASE_ADDR = 32'h1000_5000,
    parameter integer SYS_CLK_HZ = 25_000_000
)(
    input             clk,
    input             rst,       // Active-high synchronous reset

    input             PSEL,
    input             PENABLE,
    input             PWRITE,
    input      [31:0] PADDR,
    input      [31:0] PWDATA,
    input      [ 3:0] PSTRB,
    output reg [31:0] PRDATA,
    output            PREADY,
    output            PSLVERR,

    output            timer_irq,
    output            software_irq
);

    localparam [31:0] MSIP_OFFSET        = 32'h0000_0000;
    localparam [31:0] MTIMECMP_LO_OFFSET = 32'h0000_0008;
    localparam [31:0] MTIMECMP_HI_OFFSET = 32'h0000_000C;
    localparam [31:0] MTIME_LO_OFFSET    = 32'h0000_0010;
    localparam [31:0] MTIME_HI_OFFSET    = 32'h0000_0014;
    localparam [31:0] MTIME_FREQ_OFFSET  = 32'h0000_0018;
    localparam [31:0] APB_SIZE           = 32'h0000_1000;

    reg [31:0] msip_reg;
    reg [63:0] mtime_reg;
    reg [63:0] mtimecmp_reg;
    reg        timer_irq_reg;

    wire [31:0] addr_offset = PADDR - BASE_ADDR;
    wire        addr_in_range = (PADDR >= BASE_ADDR) &&
                                (PADDR < (BASE_ADDR + APB_SIZE));
    wire        valid_offset = (addr_offset == MSIP_OFFSET)        ||
                               (addr_offset == MTIMECMP_LO_OFFSET) ||
                               (addr_offset == MTIMECMP_HI_OFFSET) ||
                               (addr_offset == MTIME_LO_OFFSET)    ||
                               (addr_offset == MTIME_HI_OFFSET)    ||
                               (addr_offset == MTIME_FREQ_OFFSET);

    wire apb_access = PSEL && PENABLE;
    wire apb_write  = apb_access && PWRITE && PREADY && !PSLVERR;

    assign PREADY  = 1'b1;
    assign PSLVERR = apb_access && (!addr_in_range || !valid_offset);

    assign software_irq = msip_reg[0];
    assign timer_irq = timer_irq_reg;

    function [31:0] merge_pstrb;
        input [31:0] old_data;
        input [31:0] new_data;
        input [ 3:0] strb;
        begin
            merge_pstrb = old_data;
            if (strb[0]) merge_pstrb[ 7: 0] = new_data[ 7: 0];
            if (strb[1]) merge_pstrb[15: 8] = new_data[15: 8];
            if (strb[2]) merge_pstrb[23:16] = new_data[23:16];
            if (strb[3]) merge_pstrb[31:24] = new_data[31:24];
        end
    endfunction
  // --------------------------------------------------------------------
// Registered machine-timer interrupt.
//
// The architectural condition remains:
//     mtime >= mtimecmp
//
// Registering the comparison result breaks the long combinational path
// from the 64-bit timer comparator directly into CPU trap/control logic.
//
// MTIME next-value logic.
// Preserve the original ordering: increment the 64-bit counter, then let a
// same-cycle write override only the addressed 32-bit half.
reg [63:0] mtime_reg_next;

always @(*) begin
    mtime_reg_next = mtime_reg + 64'd1;

    if (apb_write) begin
        case (addr_offset)
            MTIME_LO_OFFSET:
                mtime_reg_next[31:0] = merge_pstrb(
                    mtime_reg[31:0], PWDATA, PSTRB);

            MTIME_HI_OFFSET:
                mtime_reg_next[63:32] = merge_pstrb(
                    mtime_reg[63:32], PWDATA, PSTRB);

            default: begin
            end
        endcase
    end
end

// timer_irq reflects a comparison change one SYS_CLK cycle later.
// --------------------------------------------------------------------
always @(posedge clk) begin
    if (rst)
        timer_irq_reg <= 1'b0;
    else
        timer_irq_reg <= (mtime_reg >= mtimecmp_reg);
end

    always @(*) begin
        PRDATA = 32'h0000_0000;
        if (PSEL && !PWRITE && addr_in_range) begin
            case (addr_offset)
                MSIP_OFFSET:        PRDATA = {31'b0, msip_reg[0]};
                MTIMECMP_LO_OFFSET: PRDATA = mtimecmp_reg[31:0];
                MTIMECMP_HI_OFFSET: PRDATA = mtimecmp_reg[63:32];
                MTIME_LO_OFFSET:    PRDATA = mtime_reg[31:0];
                MTIME_HI_OFFSET:    PRDATA = mtime_reg[63:32];
                MTIME_FREQ_OFFSET:  PRDATA = SYS_CLK_HZ;
                default:            PRDATA = 32'h0000_0000;
            endcase
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            msip_reg     <= 32'h0000_0000;
            mtime_reg    <= 64'h0000_0000_0000_0000;
            mtimecmp_reg <= 64'hFFFF_FFFF_FFFF_FFFF;
        end else begin
            mtime_reg <= mtime_reg_next;

            if (apb_write) begin
                case (addr_offset)
                    // MSIP is architecturally a one-bit register. Only byte
                    // lane 0 and PWDATA[0] are implemented; bits [31:1] are
                    // reserved and always remain zero. Writes through other
                    // byte lanes are accepted but have no effect.
                    MSIP_OFFSET: begin
                        if (PSTRB[0])
                            msip_reg <= {31'b0, PWDATA[0]};
                    end

                    MTIMECMP_LO_OFFSET:
                        mtimecmp_reg[31:0] <= merge_pstrb(
                            mtimecmp_reg[31:0], PWDATA, PSTRB);

                    MTIMECMP_HI_OFFSET:
                        mtimecmp_reg[63:32] <= merge_pstrb(
                            mtimecmp_reg[63:32], PWDATA, PSTRB);

                    default: begin
                    end
                endcase
            end
        end
    end

endmodule
