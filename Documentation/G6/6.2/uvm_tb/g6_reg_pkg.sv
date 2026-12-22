`timescale 1ns/1ps

package g6_reg_pkg;

    import uvm_pkg::*;

    `include "uvm_macros.svh"

    `include "g6_axi_classes.svh"
    `include "g6_scoreboard.svh"
    `include "g6_reg_sequences.svh"
    `include "g6_timer_test.svh"
    `include "g6_spi_test.svh"
    `include "g6_uart0_test.svh"
    `include "g6_uart1_test.svh"
    `include "g6_clint_test.svh"
    `include "g6_plic_test.svh"

endpackage
