`timescale 1ns/1ps
// Verification-only harness, not a modification of production SoC RTL.
module g6_coreless_tb;
  import uvm_pkg::*;
  import g6_reg_pkg::*;
  logic clk=0;
  always #10 clk=~clk; // 50 MHz
  g6_axi_if bus(clk);
  wire [31:0] s0_awaddr;
  wire s0_awvalid;
  wire s0_awready;
  wire [31:0] s0_wdata;
  wire [3:0] s0_wstrb;
  wire s0_wvalid;
  wire s0_wready;
  wire [1:0] s0_bresp;
  wire s0_bvalid;
  wire s0_bready;
  wire [31:0] s0_araddr;
  wire s0_arvalid;
  wire s0_arready;
  wire [31:0] s0_rdata;
  wire [1:0] s0_rresp;
  wire s0_rvalid;
  wire s0_rready;
  wire [31:0] s1_awaddr;
  wire s1_awvalid;
  wire s1_awready;
  wire [31:0] s1_wdata;
  wire [3:0] s1_wstrb;
  wire s1_wvalid;
  wire s1_wready;
  wire [1:0] s1_bresp;
  wire s1_bvalid;
  wire s1_bready;
  wire [31:0] s1_araddr;
  wire s1_arvalid;
  wire s1_arready;
  wire [31:0] s1_rdata;
  wire [1:0] s1_rresp;
  wire s1_rvalid;
  wire s1_rready;
  wire [31:0] s2_awaddr;
  wire s2_awvalid;
  wire s2_awready;
  wire [31:0] s2_wdata;
  wire [3:0] s2_wstrb;
  wire s2_wvalid;
  wire s2_wready;
  wire [1:0] s2_bresp;
  wire s2_bvalid;
  wire s2_bready;
  wire [31:0] s2_araddr;
  wire s2_arvalid;
  wire s2_arready;
  wire [31:0] s2_rdata;
  wire [1:0] s2_rresp;
  wire s2_rvalid;
  wire s2_rready;
  wire [31:0] s3_awaddr;
  wire s3_awvalid;
  wire s3_awready;
  wire [31:0] s3_wdata;
  wire [3:0] s3_wstrb;
  wire s3_wvalid;
  wire s3_wready;
  wire [1:0] s3_bresp;
  wire s3_bvalid;
  wire s3_bready;
  wire [31:0] s3_araddr;
  wire s3_arvalid;
  wire s3_arready;
  wire [31:0] s3_rdata;
  wire [1:0] s3_rresp;
  wire s3_rvalid;
  wire s3_rready;
  axi4lite_soc_interconnect interconnect_i (
    .clk(clk),
    .rst(bus.rst),
    .M_AWADDR(bus.awaddr),
    .M_AWVALID(bus.awvalid),
    .M_AWREADY(bus.awready),
    .M_WDATA(bus.wdata),
    .M_WSTRB(bus.wstrb),
    .M_WVALID(bus.wvalid),
    .M_WREADY(bus.wready),
    .M_BRESP(bus.bresp),
    .M_BVALID(bus.bvalid),
    .M_BREADY(bus.bready),
    .M_ARADDR(bus.araddr),
    .M_ARVALID(bus.arvalid),
    .M_ARREADY(bus.arready),
    .M_RDATA(bus.rdata),
    .M_RRESP(bus.rresp),
    .M_RVALID(bus.rvalid),
    .M_RREADY(bus.rready),
    .S0_AWADDR(s0_awaddr),
    .S0_AWVALID(s0_awvalid),
    .S0_AWREADY(s0_awready),
    .S0_WDATA(s0_wdata),
    .S0_WSTRB(s0_wstrb),
    .S0_WVALID(s0_wvalid),
    .S0_WREADY(s0_wready),
    .S0_BRESP(s0_bresp),
    .S0_BVALID(s0_bvalid),
    .S0_BREADY(s0_bready),
    .S0_ARADDR(s0_araddr),
    .S0_ARVALID(s0_arvalid),
    .S0_ARREADY(s0_arready),
    .S0_RDATA(s0_rdata),
    .S0_RRESP(s0_rresp),
    .S0_RVALID(s0_rvalid),
    .S0_RREADY(s0_rready),
    .S1_AWADDR(s1_awaddr),
    .S1_AWVALID(s1_awvalid),
    .S1_AWREADY(s1_awready),
    .S1_WDATA(s1_wdata),
    .S1_WSTRB(s1_wstrb),
    .S1_WVALID(s1_wvalid),
    .S1_WREADY(s1_wready),
    .S1_BRESP(s1_bresp),
    .S1_BVALID(s1_bvalid),
    .S1_BREADY(s1_bready),
    .S1_ARADDR(s1_araddr),
    .S1_ARVALID(s1_arvalid),
    .S1_ARREADY(s1_arready),
    .S1_RDATA(s1_rdata),
    .S1_RRESP(s1_rresp),
    .S1_RVALID(s1_rvalid),
    .S1_RREADY(s1_rready),
    .S2_AWADDR(s2_awaddr),
    .S2_AWVALID(s2_awvalid),
    .S2_AWREADY(s2_awready),
    .S2_WDATA(s2_wdata),
    .S2_WSTRB(s2_wstrb),
    .S2_WVALID(s2_wvalid),
    .S2_WREADY(s2_wready),
    .S2_BRESP(s2_bresp),
    .S2_BVALID(s2_bvalid),
    .S2_BREADY(s2_bready),
    .S2_ARADDR(s2_araddr),
    .S2_ARVALID(s2_arvalid),
    .S2_ARREADY(s2_arready),
    .S2_RDATA(s2_rdata),
    .S2_RRESP(s2_rresp),
    .S2_RVALID(s2_rvalid),
    .S2_RREADY(s2_rready),
    .S3_AWADDR(s3_awaddr),
    .S3_AWVALID(s3_awvalid),
    .S3_AWREADY(s3_awready),
    .S3_WDATA(s3_wdata),
    .S3_WSTRB(s3_wstrb),
    .S3_WVALID(s3_wvalid),
    .S3_WREADY(s3_wready),
    .S3_BRESP(s3_bresp),
    .S3_BVALID(s3_bvalid),
    .S3_BREADY(s3_bready),
    .S3_ARADDR(s3_araddr),
    .S3_ARVALID(s3_arvalid),
    .S3_ARREADY(s3_arready),
    .S3_RDATA(s3_rdata),
    .S3_RRESP(s3_rresp),
    .S3_RVALID(s3_rvalid),
    .S3_RREADY(s3_rready)
  );
  axi4lite_boot_rom rom_i (
    .clk(clk),
    .rst(bus.rst),
    .S_AXI_AWADDR(s0_awaddr),
    .S_AXI_AWVALID(s0_awvalid),
    .S_AXI_AWREADY(s0_awready),
    .S_AXI_WDATA(s0_wdata),
    .S_AXI_WSTRB(s0_wstrb),
    .S_AXI_WVALID(s0_wvalid),
    .S_AXI_WREADY(s0_wready),
    .S_AXI_BRESP(s0_bresp),
    .S_AXI_BVALID(s0_bvalid),
    .S_AXI_BREADY(s0_bready),
    .S_AXI_ARADDR(s0_araddr),
    .S_AXI_ARVALID(s0_arvalid),
    .S_AXI_ARREADY(s0_arready),
    .S_AXI_RDATA(s0_rdata),
    .S_AXI_RRESP(s0_rresp),
    .S_AXI_RVALID(s0_rvalid),
    .S_AXI_RREADY(s0_rready)
  );
  axi4lite_sram_slave sram0_i (
    .clk(clk),
    .rst(bus.rst),
    .S_AXI_AWADDR(s1_awaddr),
    .S_AXI_AWVALID(s1_awvalid),
    .S_AXI_AWREADY(s1_awready),
    .S_AXI_WDATA(s1_wdata),
    .S_AXI_WSTRB(s1_wstrb),
    .S_AXI_WVALID(s1_wvalid),
    .S_AXI_WREADY(s1_wready),
    .S_AXI_BRESP(s1_bresp),
    .S_AXI_BVALID(s1_bvalid),
    .S_AXI_BREADY(s1_bready),
    .S_AXI_ARADDR(s1_araddr),
    .S_AXI_ARVALID(s1_arvalid),
    .S_AXI_ARREADY(s1_arready),
    .S_AXI_RDATA(s1_rdata),
    .S_AXI_RRESP(s1_rresp),
    .S_AXI_RVALID(s1_rvalid),
    .S_AXI_RREADY(s1_rready)
  );
  axi4lite_sram_slave sram1_i (
    .clk(clk),
    .rst(bus.rst),
    .S_AXI_AWADDR(s2_awaddr),
    .S_AXI_AWVALID(s2_awvalid),
    .S_AXI_AWREADY(s2_awready),
    .S_AXI_WDATA(s2_wdata),
    .S_AXI_WSTRB(s2_wstrb),
    .S_AXI_WVALID(s2_wvalid),
    .S_AXI_WREADY(s2_wready),
    .S_AXI_BRESP(s2_bresp),
    .S_AXI_BVALID(s2_bvalid),
    .S_AXI_BREADY(s2_bready),
    .S_AXI_ARADDR(s2_araddr),
    .S_AXI_ARVALID(s2_arvalid),
    .S_AXI_ARREADY(s2_arready),
    .S_AXI_RDATA(s2_rdata),
    .S_AXI_RRESP(s2_rresp),
    .S_AXI_RVALID(s2_rvalid),
    .S_AXI_RREADY(s2_rready)
  );
  axi_apb_peripheral_subsystem #(.SYS_CLK_HZ(50000000)) peripherals_i (
    .clk(clk),
    .rst(bus.rst),
    .S_AXI_AWADDR(s3_awaddr),
    .S_AXI_AWVALID(s3_awvalid),
    .S_AXI_AWREADY(s3_awready),
    .S_AXI_WDATA(s3_wdata),
    .S_AXI_WSTRB(s3_wstrb),
    .S_AXI_WVALID(s3_wvalid),
    .S_AXI_WREADY(s3_wready),
    .S_AXI_BRESP(s3_bresp),
    .S_AXI_BVALID(s3_bvalid),
    .S_AXI_BREADY(s3_bready),
    .S_AXI_ARADDR(s3_araddr),
    .S_AXI_ARVALID(s3_arvalid),
    .S_AXI_ARREADY(s3_arready),
    .S_AXI_RDATA(s3_rdata),
    .S_AXI_RRESP(s3_rresp),
    .S_AXI_RVALID(s3_rvalid),
    .S_AXI_RREADY(s3_rready),
    .gpio_in(bus.gpio_in),
    .gpio_out(bus.gpio_out),
    .gpio_oe(bus.gpio_oe),
    .debug_out(bus.debug_out),
    .uart0_rx(bus.uart0_rx),
    .uart0_tx(bus.uart0_tx),
    .uart1_rx(bus.uart1_rx),
    .uart1_tx(bus.uart1_tx),
    .spi_miso(bus.spi_miso),
    .spi_sclk(bus.spi_sclk),
    .spi_mosi(bus.spi_mosi),
    .spi_cs_n(bus.spi_cs_n),
    .software_irq(bus.software_irq),
    .clint_timer_irq(bus.clint_timer_irq),
    .machine_external_irq(bus.machine_external_irq)
  );
  initial begin
    string testname;
    uvm_config_db#(virtual g6_axi_if)::set(null,"*","vif",bus);
    if ($test$plusargs("WAVES")) begin
      if (!$value$plusargs("UVM_TESTNAME=%s",testname)) testname="all_reg_test";
      $dumpfile($sformatf("waves/%s.vcd",testname));
      $dumpvars(0,g6_coreless_tb);
    end
    run_test();
  end
  initial begin
    #100000000; // 100 ms simulation watchdog
    $fatal(1,"G6 simulation watchdog expired");
  end
endmodule
