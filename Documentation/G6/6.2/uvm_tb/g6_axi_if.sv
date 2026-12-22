`timescale 1ns/1ps
interface g6_axi_if(input logic clk);
  logic rst = 1'b1;
  logic [31:0] awaddr, wdata, araddr, rdata;
  logic [3:0] wstrb;
  logic awvalid, awready, wvalid, wready;
  logic bvalid, bready, arvalid, arready, rvalid, rready;
  logic [1:0] bresp, rresp;
  logic [31:0] gpio_in = 0, gpio_out, gpio_oe, debug_out;
  logic uart0_rx = 1, uart1_rx = 1, uart0_tx, uart1_tx;
  logic spi_miso = 1, spi_sclk, spi_mosi, spi_cs_n;
  logic software_irq, clint_timer_irq, machine_external_irq;
endinterface
