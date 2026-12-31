`timescale 1ns/1fs

// ============================================================================
// Module : apb_peripheral_decoder
// Purpose: One-hot APB4 peripheral decode and response mux.
//
// Address map:
//
//   0x1000_0000 - 0x1000_0FFF : Timer
//   0x1000_1000 - 0x1000_1FFF : GPIO
//   0x1000_2000 - 0x1000_2FFF : SPI
//   0x1000_3000 - 0x1000_3FFF : UART0
//   0x1000_4000 - 0x1000_4FFF : UART1
//   0x1000_5000 - 0x1000_5FFF : CLINT
//
// PLIC base = 0x1000_6000
//
// Standard-layout low PLIC region:
//   0x1000_6000 - 0x1000_8FFF
//
//   +0x000000 : source 0 priority / reserved-zero
//   +0x000004 : source 1 priority
//   ...
//   +0x000014 : source 5 priority
//   +0x001000 : pending word
//   +0x002000 : context-0 enable word
//
// Standard context-0 region:
//   0x1020_6000 - 0x1020_6007
//
//   +0x200000 : threshold
//   +0x200004 : claim / complete
//
// The large unused address gap between the low PLIC region and context
// registers is NOT decoded to the PLIC.
//
// Unmapped APB transfers complete with PSLVERR.
// ============================================================================

module apb_peripheral_decoder #(
    parameter [31:0] TIMER_BASE = 32'h1000_0000,
    parameter [31:0] TIMER_SIZE = 32'h0000_1000,

    parameter [31:0] GPIO_BASE  = 32'h1000_1000,
    parameter [31:0] GPIO_SIZE  = 32'h0000_1000,

    parameter [31:0] SPI_BASE   = 32'h1000_2000,
    parameter [31:0] SPI_SIZE   = 32'h0000_1000,

    parameter [31:0] UART0_BASE = 32'h1000_3000,
    parameter [31:0] UART0_SIZE = 32'h0000_1000,

    parameter [31:0] UART1_BASE = 32'h1000_4000,
    parameter [31:0] UART1_SIZE = 32'h0000_1000,

    parameter [31:0] CLINT_BASE = 32'h1000_5000,
    parameter [31:0] CLINT_SIZE = 32'h0000_1000,

    // ------------------------------------------------------------
    // PLIC
    // ------------------------------------------------------------
    parameter [31:0] PLIC_BASE         = 32'h1000_6000,
    parameter [31:0] PLIC_LOW_SIZE     = 32'h0000_3000,
    parameter [31:0] PLIC_CONTEXT_OFF  = 32'h0020_0000,
    parameter [31:0] PLIC_CONTEXT_SIZE = 32'h0000_0008
)(
    input      [31:0] PADDR,
    input             PSEL,
    input             PENABLE,

    output reg [31:0] PRDATA,
    output reg        PREADY,
    output reg        PSLVERR,

    output reg timer_psel,
    output reg gpio_psel,
    output reg spi_psel,
    output reg uart0_psel,
    output reg uart1_psel,
    output reg clint_psel,
    output reg plic_psel,

    input [31:0] timer_prdata,
    input        timer_pready,
    input        timer_pslverr,

    input [31:0] gpio_prdata,
    input        gpio_pready,
    input        gpio_pslverr,

    input [31:0] spi_prdata,
    input        spi_pready,
    input        spi_pslverr,

    input [31:0] uart0_prdata,
    input        uart0_pready,
    input        uart0_pslverr,

    input [31:0] uart1_prdata,
    input        uart1_pready,
    input        uart1_pslverr,

    input [31:0] clint_prdata,
    input        clint_pready,
    input        clint_pslverr,

    input [31:0] plic_prdata,
    input        plic_pready,
    input        plic_pslverr
);

    // ========================================================================
    // Address-hit generation
    // ========================================================================

    wire timer_hit =
        (PADDR >= TIMER_BASE) &&
        (PADDR <  (TIMER_BASE + TIMER_SIZE));

    wire gpio_hit =
        (PADDR >= GPIO_BASE) &&
        (PADDR <  (GPIO_BASE + GPIO_SIZE));

    wire spi_hit =
        (PADDR >= SPI_BASE) &&
        (PADDR <  (SPI_BASE + SPI_SIZE));

    wire uart0_hit =
        (PADDR >= UART0_BASE) &&
        (PADDR <  (UART0_BASE + UART0_SIZE));

    wire uart1_hit =
        (PADDR >= UART1_BASE) &&
        (PADDR <  (UART1_BASE + UART1_SIZE));

    wire clint_hit =
        (PADDR >= CLINT_BASE) &&
        (PADDR <  (CLINT_BASE + CLINT_SIZE));


    // ========================================================================
    // PLIC address windows
    // ========================================================================

    wire [31:0] plic_context_base =
        PLIC_BASE + PLIC_CONTEXT_OFF;


    // Low PLIC region:
    //
    // 0x1000_6000 - 0x1000_8FFF
    //
    // Contains:
    //   priorities
    //   pending
    //   context-0 enable
    //
    wire plic_low_hit =
        (PADDR >= PLIC_BASE) &&
        (PADDR <  (PLIC_BASE + PLIC_LOW_SIZE));


    // Context-0 region:
    //
    // 0x1020_6000 - 0x1020_6007
    //
    // Contains:
    //   threshold
    //   claim / complete
    //
    wire plic_context_hit =
        (PADDR >= plic_context_base) &&
        (PADDR <  (plic_context_base + PLIC_CONTEXT_SIZE));


    // PLIC is selected by either valid PLIC address region.
    wire plic_hit =
        plic_low_hit ||
        plic_context_hit;


    // ========================================================================
    // One-hot peripheral selection
    // ========================================================================

    always @(*) begin

        timer_psel = 1'b0;
        gpio_psel  = 1'b0;
        spi_psel   = 1'b0;
        uart0_psel = 1'b0;
        uart1_psel = 1'b0;
        clint_psel = 1'b0;
        plic_psel  = 1'b0;


        if (PSEL) begin

            if (timer_hit)
                timer_psel = 1'b1;

            else if (gpio_hit)
                gpio_psel = 1'b1;

            else if (spi_hit)
                spi_psel = 1'b1;

            else if (uart0_hit)
                uart0_psel = 1'b1;

            else if (uart1_hit)
                uart1_psel = 1'b1;

            else if (clint_hit)
                clint_psel = 1'b1;

            else if (plic_hit)
                plic_psel = 1'b1;

        end
    end


    // ========================================================================
    // APB response mux
    // ========================================================================

    always @(*) begin

        PRDATA  = 32'h0000_0000;
        PREADY  = 1'b1;
        PSLVERR = 1'b0;


        if (timer_psel) begin

            PRDATA  = timer_prdata;
            PREADY  = timer_pready;
            PSLVERR = timer_pslverr;

        end
        else if (gpio_psel) begin

            PRDATA  = gpio_prdata;
            PREADY  = gpio_pready;
            PSLVERR = gpio_pslverr;

        end
        else if (spi_psel) begin

            PRDATA  = spi_prdata;
            PREADY  = spi_pready;
            PSLVERR = spi_pslverr;

        end
        else if (uart0_psel) begin

            PRDATA  = uart0_prdata;
            PREADY  = uart0_pready;
            PSLVERR = uart0_pslverr;

        end
        else if (uart1_psel) begin

            PRDATA  = uart1_prdata;
            PREADY  = uart1_pready;
            PSLVERR = uart1_pslverr;

        end
        else if (clint_psel) begin

            PRDATA  = clint_prdata;
            PREADY  = clint_pready;
            PSLVERR = clint_pslverr;

        end
        else if (plic_psel) begin

            PRDATA  = plic_prdata;
            PREADY  = plic_pready;
            PSLVERR = plic_pslverr;

        end
        else begin

            // Unmapped APB address.
            PRDATA  = 32'h0000_0000;
            PREADY  = 1'b1;
            PSLVERR = PSEL && PENABLE;

        end
    end

endmodule
