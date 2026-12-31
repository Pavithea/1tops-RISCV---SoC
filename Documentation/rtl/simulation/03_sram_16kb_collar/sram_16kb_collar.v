`timescale 1ns/1fs

// ============================================================================
// Module : sram_16kb_collar
// Purpose:
//   Foundry-macro collar for one 16 KiB SRAM region implemented as four
//   SPRAM_1024x36 banks.
//
// Clocking:
//   The SRAM CE pin is driven by the normal positive-edge SoC clock. Control,
//   address, and write data are registered/stabilized by axi4lite_sram_slave
//   before the active edge. This removes the former RTL-generated inverted
//   SRAM clock and its half-cycle timing dependency.
// ============================================================================
module sram_16kb_collar (
    input             clk,
    input      [ 9:0] mem_addr,
    input      [ 1:0] mem_bank,
    input      [35:0] mem_wdata,
    input             mem_csb,
    input             mem_web,
    output     [35:0] mem_rdata
);
    wire [35:0] sram_o0;
    wire [35:0] sram_o1;
    wire [35:0] sram_o2;
    wire [35:0] sram_o3;

    wire sram_csb0 = mem_csb | (mem_bank != 2'd0);
    wire sram_csb1 = mem_csb | (mem_bank != 2'd1);
    wire sram_csb2 = mem_csb | (mem_bank != 2'd2);
    wire sram_csb3 = mem_csb | (mem_bank != 2'd3);

    assign mem_rdata = (mem_bank == 2'd0) ? sram_o0 :
                       (mem_bank == 2'd1) ? sram_o1 :
                       (mem_bank == 2'd2) ? sram_o2 : sram_o3;

    SPRAM_1024x36 sram_bank0 (
        .A(mem_addr), .CE(clk), .WEB(mem_web), .OEB(1'b0),
        .CSB(sram_csb0), .I(mem_wdata), .O(sram_o0)
    );

    SPRAM_1024x36 sram_bank1 (
        .A(mem_addr), .CE(clk), .WEB(mem_web), .OEB(1'b0),
        .CSB(sram_csb1), .I(mem_wdata), .O(sram_o1)
    );

    SPRAM_1024x36 sram_bank2 (
        .A(mem_addr), .CE(clk), .WEB(mem_web), .OEB(1'b0),
        .CSB(sram_csb2), .I(mem_wdata), .O(sram_o2)
    );

    SPRAM_1024x36 sram_bank3 (
        .A(mem_addr), .CE(clk), .WEB(mem_web), .OEB(1'b0),
        .CSB(sram_csb3), .I(mem_wdata), .O(sram_o3)
    );
endmodule
