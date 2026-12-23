`timescale 1ns/1fs

// ============================================================================
// Module : apb_gpio
// Purpose:
//   32-bit APB GPIO with synchronized inputs and per-pin sticky interrupts.
//
// Register offsets:
//   0x00 GPIO_OUT
//   0x04 GPIO_OE
//   0x08 GPIO_IN          read-only synchronized input
//   0x0C DEBUG_OUT
//   0x10 IRQ_ENABLE       1 enables interrupt delivery for the pin
//   0x14 IRQ_STATUS       sticky pending bits; write-one-to-clear
//   0x18 IRQ_RISE_ENABLE  rising-edge detect enable
//   0x1C IRQ_FALL_ENABLE  falling-edge detect enable
//
// Reset policy:
//   GPIO outputs and output-enables are zero. Interrupt detection/delivery is
//   disabled until explicitly programmed by software.
// ============================================================================
module apb_gpio #(
    parameter integer GPIO_WIDTH = 32,
    parameter [31:0]  BASE_ADDR  = 32'h1000_1000
) (
    input                         clk,
    input                         rst,
    input                         PSEL,
    input                         PENABLE,
    input                         PWRITE,
    input      [31:0]             PADDR,
    input      [31:0]             PWDATA,
    input      [ 3:0]             PSTRB,
    output reg [31:0]             PRDATA,
    output                        PREADY,
    output                        PSLVERR,
    input      [GPIO_WIDTH-1:0]   gpio_in,
    output     [GPIO_WIDTH-1:0]   gpio_out,
    output     [GPIO_WIDTH-1:0]   gpio_oe,
    output     [31:0]             debug_out,
    output                        gpio_irq
);
    localparam [31:0] GPIO_OUT_OFFSET   = 32'h0000_0000;
    localparam [31:0] GPIO_OE_OFFSET    = 32'h0000_0004;
    localparam [31:0] GPIO_IN_OFFSET    = 32'h0000_0008;
    localparam [31:0] DEBUG_OUT_OFFSET  = 32'h0000_000C;
    localparam [31:0] IRQ_ENABLE_OFFSET = 32'h0000_0010;
    localparam [31:0] IRQ_STATUS_OFFSET = 32'h0000_0014;
    localparam [31:0] IRQ_RISE_OFFSET   = 32'h0000_0018;
    localparam [31:0] IRQ_FALL_OFFSET   = 32'h0000_001C;
    localparam [31:0] APB_SIZE          = 32'h0000_1000;

    reg [31:0] gpio_out_reg;
    reg [31:0] gpio_oe_reg;
    reg [31:0] debug_out_reg;
    reg [31:0] irq_enable_reg;
    reg [31:0] irq_status_reg;
    reg [31:0] irq_rise_enable_reg;
    reg [31:0] irq_fall_enable_reg;

    (* async_reg = "true" *) reg [GPIO_WIDTH-1:0] gpio_sync1;
    (* async_reg = "true" *) reg [GPIO_WIDTH-1:0] gpio_sync2;
    reg [GPIO_WIDTH-1:0] gpio_prev;

    wire [31:0] addr_offset = PADDR - BASE_ADDR;
    wire addr_in_range = (PADDR >= BASE_ADDR) &&
                         (PADDR < (BASE_ADDR + APB_SIZE));
    wire valid_offset = (addr_offset == GPIO_OUT_OFFSET)   ||
                        (addr_offset == GPIO_OE_OFFSET)    ||
                        (addr_offset == GPIO_IN_OFFSET)    ||
                        (addr_offset == DEBUG_OUT_OFFSET)  ||
                        (addr_offset == IRQ_ENABLE_OFFSET) ||
                        (addr_offset == IRQ_STATUS_OFFSET) ||
                        (addr_offset == IRQ_RISE_OFFSET)   ||
                        (addr_offset == IRQ_FALL_OFFSET);

    wire apb_access = PSEL && PENABLE;
    wire apb_write  = apb_access && PWRITE && PREADY && !PSLVERR;

    wire [31:0] gpio_in_word;
    wire [31:0] gpio_prev_word;
    generate
        if (GPIO_WIDTH < 32) begin : g_gpio_zero_extend
            assign gpio_in_word   = {{(32-GPIO_WIDTH){1'b0}}, gpio_sync2};
            assign gpio_prev_word = {{(32-GPIO_WIDTH){1'b0}}, gpio_prev};
        end else begin : g_gpio_32bit
            assign gpio_in_word   = gpio_sync2[31:0];
            assign gpio_prev_word = gpio_prev[31:0];
        end
    endgenerate

    wire [31:0] rising_edges = gpio_in_word & ~gpio_prev_word;
    wire [31:0] falling_edges = ~gpio_in_word & gpio_prev_word;
    wire [31:0] edge_events = (rising_edges & irq_rise_enable_reg) |
                              (falling_edges & irq_fall_enable_reg);

    function [31:0] pstrb_mask;
        input [3:0] strb;
        begin
            pstrb_mask = {{8{strb[3]}}, {8{strb[2]}},
                          {8{strb[1]}}, {8{strb[0]}}};
        end
    endfunction

    function [31:0] merge_pstrb;
        input [31:0] old_word;
        input [31:0] new_word;
        input [ 3:0] strb;
        begin
            merge_pstrb = (old_word & ~pstrb_mask(strb)) |
                          (new_word &  pstrb_mask(strb));
        end
    endfunction

    wire [31:0] irq_clear_mask =
        (apb_write && (addr_offset == IRQ_STATUS_OFFSET)) ?
        (PWDATA & pstrb_mask(PSTRB)) : 32'd0;

    assign PREADY    = 1'b1;
    assign PSLVERR   = apb_access && (!addr_in_range || !valid_offset);
    assign gpio_out  = gpio_out_reg[GPIO_WIDTH-1:0];
    assign gpio_oe   = gpio_oe_reg[GPIO_WIDTH-1:0];
    assign debug_out = debug_out_reg;
    assign gpio_irq  = |(irq_status_reg & irq_enable_reg);

    always @(*) begin
        PRDATA = 32'd0;
        if (PSEL && !PWRITE && addr_in_range) begin
            case (addr_offset)
                GPIO_OUT_OFFSET:   PRDATA = gpio_out_reg;
                GPIO_OE_OFFSET:    PRDATA = gpio_oe_reg;
                GPIO_IN_OFFSET:    PRDATA = gpio_in_word;
                DEBUG_OUT_OFFSET:  PRDATA = debug_out_reg;
                IRQ_ENABLE_OFFSET: PRDATA = irq_enable_reg;
                IRQ_STATUS_OFFSET: PRDATA = irq_status_reg;
                IRQ_RISE_OFFSET:   PRDATA = irq_rise_enable_reg;
                IRQ_FALL_OFFSET:   PRDATA = irq_fall_enable_reg;
                default:           PRDATA = 32'd0;
            endcase
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            gpio_out_reg        <= 32'd0;
            gpio_oe_reg         <= 32'd0;
            debug_out_reg       <= 32'd0;
            irq_enable_reg      <= 32'd0;
            irq_status_reg      <= 32'd0;
            irq_rise_enable_reg <= 32'd0;
            irq_fall_enable_reg <= 32'd0;
            gpio_sync1          <= {GPIO_WIDTH{1'b0}};
            gpio_sync2          <= {GPIO_WIDTH{1'b0}};
            gpio_prev           <= {GPIO_WIDTH{1'b0}};
        end else begin
            gpio_sync1 <= gpio_in;
            gpio_sync2 <= gpio_sync1;
            gpio_prev  <= gpio_sync2;

            // Set-dominant sticky status: a new edge is never lost when software
            // clears the same status bit on the same clock.
            irq_status_reg <= (irq_status_reg & ~irq_clear_mask) | edge_events;

            if (apb_write) begin
                case (addr_offset)
                    GPIO_OUT_OFFSET:
                        gpio_out_reg <= merge_pstrb(gpio_out_reg, PWDATA, PSTRB);
                    GPIO_OE_OFFSET:
                        gpio_oe_reg <= merge_pstrb(gpio_oe_reg, PWDATA, PSTRB);
                    DEBUG_OUT_OFFSET:
                        debug_out_reg <= merge_pstrb(debug_out_reg, PWDATA, PSTRB);
                    IRQ_ENABLE_OFFSET:
                        irq_enable_reg <= merge_pstrb(irq_enable_reg, PWDATA, PSTRB);
                    IRQ_RISE_OFFSET:
                        irq_rise_enable_reg <= merge_pstrb(
                            irq_rise_enable_reg, PWDATA, PSTRB);
                    IRQ_FALL_OFFSET:
                        irq_fall_enable_reg <= merge_pstrb(
                            irq_fall_enable_reg, PWDATA, PSTRB);
                    default: begin
                    end
                endcase
            end
        end
    end
endmodule
