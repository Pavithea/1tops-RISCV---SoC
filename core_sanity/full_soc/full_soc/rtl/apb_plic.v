`timescale 1ns/1fs

// ============================================================================
// Module : apb_plic
// Purpose:
//   Compact five-source APB interrupt controller with PLIC-style priority,
//   pending, enable, threshold, claim, and completion behavior.
//
// Source IDs:
//   1 : GPIO
//   2 : General timer
//   3 : UART0
//   4 : UART1
//   5 : SPI peripheral
//
// Default base address: 0x1000_6000
// Register offsets:
//   0x0000..0x0010  PRIORITY1..PRIORITY5
//   0x1000          PENDING
//   0x2000          ENABLE
//   0x3000          THRESHOLD
//   0x3004          CLAIM / COMPLETE
//
// This is a project-specific compact controller. Its programming model is
// PLIC-like but is not claimed to implement the standard large PLIC address map.
// ============================================================================

module apb_plic #(
    parameter [31:0] BASE_ADDR = 32'h1000_6000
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

    input             gpio_irq,
    input             timer_irq,
    input             uart0_irq,
    input             uart1_irq,
    input             spi_irq,

    output            machine_external_irq
);

    localparam [31:0] PRIORITY1_OFFSET = 32'h0000_0000;
    localparam [31:0] PRIORITY2_OFFSET = 32'h0000_0004;
    localparam [31:0] PRIORITY3_OFFSET = 32'h0000_0008;
    localparam [31:0] PRIORITY4_OFFSET = 32'h0000_000C;
    localparam [31:0] PRIORITY5_OFFSET = 32'h0000_0010;
    localparam [31:0] PENDING_OFFSET   = 32'h0000_1000;
    localparam [31:0] ENABLE_OFFSET    = 32'h0000_2000;
    localparam [31:0] THRESHOLD_OFFSET = 32'h0000_3000;
    localparam [31:0] CLAIM_OFFSET     = 32'h0000_3004;
    localparam [31:0] APB_SIZE         = 32'h0000_4000;
    localparam [31:0] SOURCE_MASK      = 32'h0000_003E;

    reg [31:0] priority1_reg;
    reg [31:0] priority2_reg;
    reg [31:0] priority3_reg;
    reg [31:0] priority4_reg;
    reg [31:0] priority5_reg;
    reg [31:0] pending_reg;
    reg [31:0] enable_reg;
    reg [31:0] threshold_reg;
    reg [31:0] in_service_reg;

    reg [2:0]  highest_irq_id;
    reg [31:0] highest_priority;
    reg [31:0] pending_next;
    reg [31:0] in_service_next;

    wire [31:0] addr_offset = PADDR - BASE_ADDR;
    wire addr_in_range = (PADDR >= BASE_ADDR) &&
                         (PADDR < (BASE_ADDR + APB_SIZE));
    wire valid_offset = (addr_offset == PRIORITY1_OFFSET) ||
                        (addr_offset == PRIORITY2_OFFSET) ||
                        (addr_offset == PRIORITY3_OFFSET) ||
                        (addr_offset == PRIORITY4_OFFSET) ||
                        (addr_offset == PRIORITY5_OFFSET) ||
                        (addr_offset == PENDING_OFFSET)   ||
                        (addr_offset == ENABLE_OFFSET)    ||
                        (addr_offset == THRESHOLD_OFFSET) ||
                        (addr_offset == CLAIM_OFFSET);

    wire apb_access = PSEL && PENABLE;
    wire apb_write  = apb_access && PWRITE && PREADY && !PSLVERR;
    wire claim_read = apb_access && !PWRITE && !PSLVERR &&
                      (addr_offset == CLAIM_OFFSET);
    wire complete_write = apb_write && (addr_offset == CLAIM_OFFSET) &&
                          PSTRB[0];
    wire [2:0] complete_id = PWDATA[2:0];

    assign PREADY  = 1'b1;
    assign PSLVERR = apb_access && (!addr_in_range || !valid_offset);
    assign machine_external_irq = (highest_irq_id != 3'd0);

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

    // Lower source ID wins when enabled pending sources have equal priority.
    always @(*) begin
        highest_irq_id   = 3'd0;
        highest_priority = 32'd0;

        if (pending_reg[1] && enable_reg[1] &&
            (priority1_reg > threshold_reg)) begin
            highest_irq_id   = 3'd1;
            highest_priority = priority1_reg;
        end

        if (pending_reg[2] && enable_reg[2] &&
            (priority2_reg > highest_priority) &&
            (priority2_reg > threshold_reg)) begin
            highest_irq_id   = 3'd2;
            highest_priority = priority2_reg;
        end

        if (pending_reg[3] && enable_reg[3] &&
            (priority3_reg > highest_priority) &&
            (priority3_reg > threshold_reg)) begin
            highest_irq_id   = 3'd3;
            highest_priority = priority3_reg;
        end

        if (pending_reg[4] && enable_reg[4] &&
            (priority4_reg > highest_priority) &&
            (priority4_reg > threshold_reg)) begin
            highest_irq_id   = 3'd4;
            highest_priority = priority4_reg;
        end

        if (pending_reg[5] && enable_reg[5] &&
            (priority5_reg > highest_priority) &&
            (priority5_reg > threshold_reg)) begin
            highest_irq_id   = 3'd5;
            highest_priority = priority5_reg;
        end
    end

    always @(*) begin
        PRDATA = 32'h0000_0000;
        if (PSEL && !PWRITE && addr_in_range) begin
            case (addr_offset)
                PRIORITY1_OFFSET: PRDATA = priority1_reg;
                PRIORITY2_OFFSET: PRDATA = priority2_reg;
                PRIORITY3_OFFSET: PRDATA = priority3_reg;
                PRIORITY4_OFFSET: PRDATA = priority4_reg;
                PRIORITY5_OFFSET: PRDATA = priority5_reg;
                PENDING_OFFSET:   PRDATA = pending_reg & SOURCE_MASK;
                ENABLE_OFFSET:    PRDATA = enable_reg & SOURCE_MASK;
                THRESHOLD_OFFSET: PRDATA = threshold_reg;
                CLAIM_OFFSET:     PRDATA = {29'd0, highest_irq_id};
                default:          PRDATA = 32'h0000_0000;
            endcase
        end
    end

    always @(*) begin
        pending_next    = pending_reg;
        in_service_next = in_service_reg;

        if (gpio_irq         && !in_service_reg[1]) pending_next[1] = 1'b1;
        if (timer_irq        && !in_service_reg[2]) pending_next[2] = 1'b1;
        if (uart0_irq        && !in_service_reg[3]) pending_next[3] = 1'b1;
        if (uart1_irq        && !in_service_reg[4]) pending_next[4] = 1'b1;
        if (spi_irq          && !in_service_reg[5]) pending_next[5] = 1'b1;

        if (claim_read && (highest_irq_id != 3'd0)) begin
            pending_next[highest_irq_id]    = 1'b0;
            in_service_next[highest_irq_id] = 1'b1;
        end

        pending_next[0]    = 1'b0;
        in_service_next[0] = 1'b0;
        pending_next       = pending_next & SOURCE_MASK;
        in_service_next    = in_service_next & SOURCE_MASK;

        if (complete_write &&
            (complete_id >= 3'd1) && (complete_id <= 3'd5)) begin
            in_service_next[complete_id] = 1'b0;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            priority1_reg  <= 32'd1;
            priority2_reg  <= 32'd1;
            priority3_reg  <= 32'd1;
            priority4_reg  <= 32'd1;
            priority5_reg  <= 32'd1;
            pending_reg    <= 32'h0000_0000;
            enable_reg     <= 32'h0000_0000;
            threshold_reg  <= 32'h0000_0000;
            in_service_reg <= 32'h0000_0000;
        end else begin
            pending_reg    <= pending_next;
            in_service_reg <= in_service_next;

            if (apb_write) begin
                case (addr_offset)
                    PRIORITY1_OFFSET:
                        priority1_reg <= merge_pstrb(priority1_reg,
                                                     PWDATA, PSTRB);
                    PRIORITY2_OFFSET:
                        priority2_reg <= merge_pstrb(priority2_reg,
                                                     PWDATA, PSTRB);
                    PRIORITY3_OFFSET:
                        priority3_reg <= merge_pstrb(priority3_reg,
                                                     PWDATA, PSTRB);
                    PRIORITY4_OFFSET:
                        priority4_reg <= merge_pstrb(priority4_reg,
                                                     PWDATA, PSTRB);
                    PRIORITY5_OFFSET:
                        priority5_reg <= merge_pstrb(priority5_reg,
                                                     PWDATA, PSTRB);
                    ENABLE_OFFSET:
                        enable_reg <= merge_pstrb(enable_reg, PWDATA, PSTRB) &
                                      SOURCE_MASK;
                    THRESHOLD_OFFSET:
                        threshold_reg <= merge_pstrb(threshold_reg,
                                                     PWDATA, PSTRB);
                    default: begin
                    end
                endcase
            end
        end
    end

endmodule
