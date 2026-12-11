`timescale 1ns/1fs

// ============================================================================
// Module : axi_apb_peripheral_subsystem
// Purpose:
//   AXI4-Lite to APB subsystem containing Timer, GPIO, SPI, dual UART, CLINT,
//   five-source PLIC-style interrupt controller.
//
// Interrupt wiring is dedicated, not bus-transported:
//   CLINT software/timer -> core directly
//   GPIO/Timer/UART0/UART1/SPI -> PLIC -> core external interrupt
// ============================================================================
module axi_apb_peripheral_subsystem #(
    parameter integer SYS_CLK_HZ = 25_000_000
)(
    input             clk,
    input             rst,

    input      [31:0] S_AXI_AWADDR,
    input             S_AXI_AWVALID,
    output            S_AXI_AWREADY,
    input      [31:0] S_AXI_WDATA,
    input      [ 3:0] S_AXI_WSTRB,
    input             S_AXI_WVALID,
    output            S_AXI_WREADY,
    output     [ 1:0] S_AXI_BRESP,
    output            S_AXI_BVALID,
    input             S_AXI_BREADY,
    input      [31:0] S_AXI_ARADDR,
    input             S_AXI_ARVALID,
    output            S_AXI_ARREADY,
    output     [31:0] S_AXI_RDATA,
    output     [ 1:0] S_AXI_RRESP,
    output            S_AXI_RVALID,
    input             S_AXI_RREADY,

    input      [31:0] gpio_in,
    output     [31:0] gpio_out,
    output     [31:0] gpio_oe,
    output     [31:0] debug_out,
    input             uart0_rx,
    output            uart0_tx,
    input             uart1_rx,
    output            uart1_tx,
    input             spi_miso,
    output            spi_sclk,
    output            spi_mosi,
    output            spi_cs_n,


    output            software_irq,
    output            clint_timer_irq,
    output            machine_external_irq
);
    wire [31:0] apb_paddr;
    wire apb_psel, apb_penable, apb_pwrite;
    wire [31:0] apb_pwdata, apb_prdata;
    wire [3:0] apb_pstrb;
    wire apb_pready, apb_pslverr;

    wire timer_psel, gpio_psel, spi_psel, uart0_psel, uart1_psel;
    wire clint_psel, plic_psel;

    wire [31:0] timer_prdata, gpio_prdata, spi_prdata;
    wire [31:0] uart0_prdata, uart1_prdata, clint_prdata;
    wire [31:0] plic_prdata;
    wire timer_pready, gpio_pready, spi_pready, uart0_pready;
    wire uart1_pready, clint_pready, plic_pready;
    wire timer_pslverr, gpio_pslverr, spi_pslverr, uart0_pslverr;
    wire uart1_pslverr, clint_pslverr, plic_pslverr;

    wire timer_irq_src, gpio_irq_src, spi_irq_src;
    wire uart0_irq_src, uart1_irq_src;

    axi4lite_to_apb_bridge bridge_i (
        .clk(clk), .rst(rst),
        .S_AXI_AWADDR(S_AXI_AWADDR), .S_AXI_AWVALID(S_AXI_AWVALID),
        .S_AXI_AWREADY(S_AXI_AWREADY), .S_AXI_WDATA(S_AXI_WDATA),
        .S_AXI_WSTRB(S_AXI_WSTRB), .S_AXI_WVALID(S_AXI_WVALID),
        .S_AXI_WREADY(S_AXI_WREADY), .S_AXI_BRESP(S_AXI_BRESP),
        .S_AXI_BVALID(S_AXI_BVALID), .S_AXI_BREADY(S_AXI_BREADY),
        .S_AXI_ARADDR(S_AXI_ARADDR), .S_AXI_ARVALID(S_AXI_ARVALID),
        .S_AXI_ARREADY(S_AXI_ARREADY), .S_AXI_RDATA(S_AXI_RDATA),
        .S_AXI_RRESP(S_AXI_RRESP), .S_AXI_RVALID(S_AXI_RVALID),
        .S_AXI_RREADY(S_AXI_RREADY),
        .PADDR(apb_paddr), .PSEL(apb_psel), .PENABLE(apb_penable),
        .PWRITE(apb_pwrite), .PWDATA(apb_pwdata), .PSTRB(apb_pstrb),
        .PRDATA(apb_prdata), .PREADY(apb_pready), .PSLVERR(apb_pslverr)
    );

    apb_peripheral_decoder decoder_i (
        .PADDR(apb_paddr), .PSEL(apb_psel), .PENABLE(apb_penable),
        .PRDATA(apb_prdata), .PREADY(apb_pready), .PSLVERR(apb_pslverr),
        .timer_psel(timer_psel), .gpio_psel(gpio_psel), .spi_psel(spi_psel),
        .uart0_psel(uart0_psel), .uart1_psel(uart1_psel),
        .clint_psel(clint_psel), .plic_psel(plic_psel),
        .timer_prdata(timer_prdata), .timer_pready(timer_pready),
        .timer_pslverr(timer_pslverr),
        .gpio_prdata(gpio_prdata), .gpio_pready(gpio_pready),
        .gpio_pslverr(gpio_pslverr),
        .spi_prdata(spi_prdata), .spi_pready(spi_pready),
        .spi_pslverr(spi_pslverr),
        .uart0_prdata(uart0_prdata), .uart0_pready(uart0_pready),
        .uart0_pslverr(uart0_pslverr),
        .uart1_prdata(uart1_prdata), .uart1_pready(uart1_pready),
        .uart1_pslverr(uart1_pslverr),
        .clint_prdata(clint_prdata), .clint_pready(clint_pready),
        .clint_pslverr(clint_pslverr),
        .plic_prdata(plic_prdata), .plic_pready(plic_pready),
        .plic_pslverr(plic_pslverr)
    );

    apb_timer timer_i (
        .clk(clk), .rst(rst), .PSEL(timer_psel), .PENABLE(apb_penable),
        .PWRITE(apb_pwrite), .PADDR(apb_paddr), .PWDATA(apb_pwdata),
        .PSTRB(apb_pstrb), .PRDATA(timer_prdata), .PREADY(timer_pready),
        .PSLVERR(timer_pslverr), .timer_irq(timer_irq_src)
    );

    apb_gpio #(.GPIO_WIDTH(32)) gpio_i (
        .clk(clk), .rst(rst), .PSEL(gpio_psel), .PENABLE(apb_penable),
        .PWRITE(apb_pwrite), .PADDR(apb_paddr), .PWDATA(apb_pwdata),
        .PSTRB(apb_pstrb), .PRDATA(gpio_prdata), .PREADY(gpio_pready),
        .PSLVERR(gpio_pslverr), .gpio_in(gpio_in), .gpio_out(gpio_out),
        .gpio_oe(gpio_oe), .debug_out(debug_out), .gpio_irq(gpio_irq_src)
    );

    apb_spi_slave #(.BASE_ADDR(32'h1000_2000)) spi_i (
        .PCLK(clk), .PRESETn(~rst), .PADDR(apb_paddr), .PSEL(spi_psel),
        .PENABLE(apb_penable), .PWRITE(apb_pwrite), .PWDATA(apb_pwdata),
        .PSTRB(apb_pstrb), .PREADY(spi_pready), .PRDATA(spi_prdata),
        .PSLVERR(spi_pslverr), .spi_sclk(spi_sclk), .spi_mosi(spi_mosi),
        .spi_miso(spi_miso), .spi_irq(spi_irq_src), .spi_cs_n(spi_cs_n)
    );

    apb_uart_soc_wrapper #(.BASE_ADDR(32'h1000_3000)) uart_i0 (
        .clk(clk), .rst(rst), .PSEL(uart0_psel), .PENABLE(apb_penable),
        .PWRITE(apb_pwrite), .PADDR(apb_paddr), .PWDATA(apb_pwdata),
        .PSTRB(apb_pstrb), .PRDATA(uart0_prdata), .PREADY(uart0_pready),
        .PSLVERR(uart0_pslverr), .uart_rx(uart0_rx), .uart_tx(uart0_tx),
        .uart_irq(uart0_irq_src)
    );

    apb_uart_soc_wrapper #(.BASE_ADDR(32'h1000_4000)) uart_i1 (
        .clk(clk), .rst(rst), .PSEL(uart1_psel), .PENABLE(apb_penable),
        .PWRITE(apb_pwrite), .PADDR(apb_paddr), .PWDATA(apb_pwdata),
        .PSTRB(apb_pstrb), .PRDATA(uart1_prdata), .PREADY(uart1_pready),
        .PSLVERR(uart1_pslverr), .uart_rx(uart1_rx), .uart_tx(uart1_tx),
        .uart_irq(uart1_irq_src)
    );

    apb_clint #(
        .BASE_ADDR(32'h1000_5000), .SYS_CLK_HZ(SYS_CLK_HZ)
    ) clint_i (
        .clk(clk), .rst(rst), .PSEL(clint_psel), .PENABLE(apb_penable),
        .PWRITE(apb_pwrite), .PADDR(apb_paddr), .PWDATA(apb_pwdata),
        .PSTRB(apb_pstrb), .PRDATA(clint_prdata), .PREADY(clint_pready),
        .PSLVERR(clint_pslverr), .timer_irq(clint_timer_irq),
        .software_irq(software_irq)
    );

    apb_plic plic_i (
        .clk(clk), .rst(rst), .PSEL(plic_psel), .PENABLE(apb_penable),
        .PWRITE(apb_pwrite), .PADDR(apb_paddr), .PWDATA(apb_pwdata),
        .PSTRB(apb_pstrb), .PRDATA(plic_prdata), .PREADY(plic_pready),
        .PSLVERR(plic_pslverr), .gpio_irq(gpio_irq_src),
        .timer_irq(timer_irq_src), .uart0_irq(uart0_irq_src),
        .uart1_irq(uart1_irq_src), .spi_irq(spi_irq_src),
        .machine_external_irq(machine_external_irq)
    );

endmodule
