`timescale 1ns/1fs

// ============================================================================
// Module : apb_timer
// Purpose:
//   APB4 general-purpose periodic timer with sticky, set-dominant status.
//
// Register offsets:
//   0x00 CTRL    [0] enable, [1] irq_enable
//   0x04 COUNT   current counter value
//   0x08 COMPARE period in clock cycles; zero disables expiration
//   0x0C STATUS  [0] irq_pending; write one to clear
//
// Period definition:
//   When enabled with COMPARE=N (N>0), expiration occurs every N clocks.
//   A newly occurring expiration wins over a simultaneous software clear.
// ============================================================================
module apb_timer #(
    parameter [31:0] BASE_ADDR = 32'h1000_0000
)(
    input             clk,
    input             rst,
    input             PSEL,
    input             PENABLE,
    input             PWRITE,
    input      [31:0] PADDR,
    input      [31:0] PWDATA,
    input      [ 3:0] PSTRB,
    output reg [31:0] PRDATA,
    output            PREADY,
    output            PSLVERR,
    output            timer_irq
);
    localparam [31:0] CTRL_OFFSET    = 32'h0000_0000;
    localparam [31:0] COUNT_OFFSET   = 32'h0000_0004;
    localparam [31:0] COMPARE_OFFSET = 32'h0000_0008;
    localparam [31:0] STATUS_OFFSET  = 32'h0000_000C;
    localparam [31:0] APB_SIZE       = 32'h0000_1000;

    reg [31:0] ctrl_reg;
    reg [31:0] count_reg;
    reg [31:0] compare_reg;
    reg        irq_pending_reg;

    wire [31:0] addr_offset  = PADDR - BASE_ADDR;
    wire addr_in_range = (PADDR >= BASE_ADDR) &&
                         (PADDR < (BASE_ADDR + APB_SIZE));
    wire valid_offset = (addr_offset == CTRL_OFFSET)    ||
                        (addr_offset == COUNT_OFFSET)   ||
                        (addr_offset == COMPARE_OFFSET) ||
                        (addr_offset == STATUS_OFFSET);
    wire apb_access = PSEL && PENABLE;
    wire apb_write  = apb_access && PWRITE && !PSLVERR;

    wire timer_expire = ctrl_reg[0] && (compare_reg != 32'd0) &&
                        (count_reg >= (compare_reg - 32'd1));
    wire status_clear = apb_write && (addr_offset == STATUS_OFFSET) &&
                        PSTRB[0] && PWDATA[0];

    // COUNT next-state logic. A software COUNT write has priority over the
    // automatic timer increment/expiration, matching the original behavior.
    reg [31:0] count_reg_next;

    always @(*) begin
        count_reg_next =
            (apb_write && (addr_offset == COUNT_OFFSET)) ?
                merge_pstrb(count_reg, PWDATA, PSTRB) :
            (ctrl_reg[0] ?
                (timer_expire ? 32'd0 : (count_reg + 32'd1)) :
                count_reg);
    end

    assign PREADY    = 1'b1;
    assign PSLVERR   = apb_access && (!addr_in_range || !valid_offset);
    assign timer_irq = irq_pending_reg && ctrl_reg[1];

    function [31:0] merge_pstrb;
        input [31:0] old_word;
        input [31:0] new_word;
        input [ 3:0] strb;
        begin
            merge_pstrb = old_word;
            if (strb[0]) merge_pstrb[ 7: 0] = new_word[ 7: 0];
            if (strb[1]) merge_pstrb[15: 8] = new_word[15: 8];
            if (strb[2]) merge_pstrb[23:16] = new_word[23:16];
            if (strb[3]) merge_pstrb[31:24] = new_word[31:24];
        end
    endfunction

    always @(*) begin
        PRDATA = 32'd0;
        if (PSEL && !PWRITE && addr_in_range) begin
            case (addr_offset)
                CTRL_OFFSET:    PRDATA = ctrl_reg;
                COUNT_OFFSET:   PRDATA = count_reg;
                COMPARE_OFFSET: PRDATA = compare_reg;
                STATUS_OFFSET:  PRDATA = {31'd0, irq_pending_reg};
                default:        PRDATA = 32'd0;
            endcase
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            ctrl_reg        <= 32'd0;
            count_reg       <= 32'd0;
            compare_reg     <= 32'd100;
            irq_pending_reg <= 1'b0;
        end else begin
            count_reg <= count_reg_next;

            // Set-dominant status prevents loss of a new event during W1C.
            if (timer_expire)
                irq_pending_reg <= 1'b1;
            else if (status_clear)
                irq_pending_reg <= 1'b0;

            if (apb_write) begin
                case (addr_offset)
                    CTRL_OFFSET:
                        ctrl_reg <= merge_pstrb(ctrl_reg, PWDATA, PSTRB);
                    COUNT_OFFSET: begin
                        // Handled by count_reg_next above.
                    end
                    COMPARE_OFFSET:
                        compare_reg <= merge_pstrb(compare_reg, PWDATA, PSTRB);
                    default: begin
                    end
                endcase
            end
        end
    end
endmodule
