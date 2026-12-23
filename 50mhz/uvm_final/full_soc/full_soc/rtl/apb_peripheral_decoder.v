`timescale 1ns/1fs

// ============================================================================
// Module : apb_peripheral_decoder
// Purpose: One-hot APB4 decode and response mux.
// Address map:
//   0x1000_0000 Timer       4 KiB
//   0x1000_1000 GPIO        4 KiB
//   0x1000_2000 SPI         4 KiB
//   0x1000_3000 UART0       4 KiB
//   0x1000_4000 UART1       4 KiB
//   0x1000_5000 CLINT       4 KiB
//   0x1000_6000 PLIC-style 16 KiB
// Unmapped transfers complete with PSLVERR.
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
    parameter [31:0] PLIC_BASE  = 32'h1000_6000,
    parameter [31:0] PLIC_SIZE  = 32'h0000_4000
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

    input [31:0] timer_prdata, input timer_pready, input timer_pslverr,
    input [31:0] gpio_prdata,  input gpio_pready,  input gpio_pslverr,
    input [31:0] spi_prdata,   input spi_pready,   input spi_pslverr,
    input [31:0] uart0_prdata, input uart0_pready, input uart0_pslverr,
    input [31:0] uart1_prdata, input uart1_pready, input uart1_pslverr,
    input [31:0] clint_prdata, input clint_pready, input clint_pslverr,
    input [31:0] plic_prdata,  input plic_pready,  input plic_pslverr
);
    wire timer_hit = (PADDR >= TIMER_BASE) && (PADDR < TIMER_BASE + TIMER_SIZE);
    wire gpio_hit  = (PADDR >= GPIO_BASE)  && (PADDR < GPIO_BASE  + GPIO_SIZE);
    wire spi_hit   = (PADDR >= SPI_BASE)   && (PADDR < SPI_BASE   + SPI_SIZE);
    wire uart0_hit = (PADDR >= UART0_BASE) && (PADDR < UART0_BASE + UART0_SIZE);
    wire uart1_hit = (PADDR >= UART1_BASE) && (PADDR < UART1_BASE + UART1_SIZE);
    wire clint_hit = (PADDR >= CLINT_BASE) && (PADDR < CLINT_BASE + CLINT_SIZE);
    wire plic_hit  = (PADDR >= PLIC_BASE)  && (PADDR < PLIC_BASE  + PLIC_SIZE);

    always @(*) begin
        timer_psel = 1'b0;
        gpio_psel  = 1'b0;
        spi_psel   = 1'b0;
        uart0_psel = 1'b0;
        uart1_psel = 1'b0;
        clint_psel = 1'b0;
        plic_psel  = 1'b0;
        if (PSEL) begin
            if      (timer_hit) timer_psel = 1'b1;
            else if (gpio_hit)  gpio_psel  = 1'b1;
            else if (spi_hit)   spi_psel   = 1'b1;
            else if (uart0_hit) uart0_psel = 1'b1;
            else if (uart1_hit) uart1_psel = 1'b1;
            else if (clint_hit) clint_psel = 1'b1;
            else if (plic_hit)  plic_psel  = 1'b1;
        end
    end

    always @(*) begin
        PRDATA  = 32'd0;
        PREADY  = 1'b1;
        PSLVERR = 1'b0;
        if      (timer_psel) begin PRDATA=timer_prdata; PREADY=timer_pready; PSLVERR=timer_pslverr; end
        else if (gpio_psel)  begin PRDATA=gpio_prdata;  PREADY=gpio_pready;  PSLVERR=gpio_pslverr;  end
        else if (spi_psel)   begin PRDATA=spi_prdata;   PREADY=spi_pready;   PSLVERR=spi_pslverr;   end
        else if (uart0_psel) begin PRDATA=uart0_prdata; PREADY=uart0_pready; PSLVERR=uart0_pslverr; end
        else if (uart1_psel) begin PRDATA=uart1_prdata; PREADY=uart1_pready; PSLVERR=uart1_pslverr; end
        else if (clint_psel) begin PRDATA=clint_prdata; PREADY=clint_pready; PSLVERR=clint_pslverr; end
        else if (plic_psel)  begin PRDATA=plic_prdata;  PREADY=plic_pready;  PSLVERR=plic_pslverr;  end
        else begin
            PRDATA  = 32'd0;
            PREADY  = 1'b1;
            PSLVERR = PSEL && PENABLE;
        end
    end
endmodule
