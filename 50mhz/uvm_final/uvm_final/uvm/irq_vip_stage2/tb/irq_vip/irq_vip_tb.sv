
`timescale 1ns/1ps

module irq_vip_tb;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    // ----------------------------------------------
    // Clock and reset
    // ----------------------------------------------
    logic clk = 0;
    logic rst_n = 0;

    // ----------------------------------------------
    // IRQ VIP interface
    // ----------------------------------------------
    irq_if irq_vif(clk);

    // 100 MHz clock: 10 ns period
    always #5 clk = ~clk;

    // Connect top-level reset to interface
    assign irq_vif.rst_n = rst_n;

    // ----------------------------------------------
    // Interface initialization and UVM setup
    // ----------------------------------------------
    initial begin

        irq_vif.gpio_in      = 32'b0;
        irq_vif.software_irq = 1'b0;
        irq_vif.timer_irq    = 1'b0;
        irq_vif.external_irq = 1'b0;
        irq_vif.trap_taken   = 1'b0;
        irq_vif.epc_debug    = 32'b0;
        irq_vif.pc_debug     = 32'b0;

        // Configure virtual interface for UVM components
        uvm_config_db#(virtual irq_if)::set(
            null,
            "*",
            "vif",
            irq_vif
        );

        // Start UVM test
        run_test();

    end

    // ----------------------------------------------
    // Stage 4.4: Reset generation and IRQ during reset
    // ----------------------------------------------
    initial begin

        // Initial reset is LOW
        rst_n = 1'b0;

        // Wait for initial reset cycles
        repeat (2) @(negedge clk);

        $display(
            "[%0t] RESET TEST: Driving timer IRQ HIGH during reset",
            $time
        );

        // Assert timer IRQ during reset
        irq_vif.timer_irq = 1'b1;

        // Hold timer IRQ HIGH for 3 cycles during reset
        repeat (3) @(negedge clk);

        // Deassert IRQ before releasing reset
        irq_vif.timer_irq = 1'b0;

        $display(
            "[%0t] RESET TEST: Timer IRQ returned LOW during reset",
            $time
        );

        // Complete reset interval
// Complete reset interval
repeat (2) @(negedge clk);

// Release reset away from the driver's negedge
@(posedge clk);
rst_n = 1'b1;

$display(
    "[%0t] RESET TEST: Reset released",
    $time
);
    end

    // ----------------------------------------------
    // GPIO stimulus display
    // ----------------------------------------------
    always @(irq_vif.gpio_in) begin

        if (rst_n)
            $display(
                "[%0t] GPIO stimulus observed: %08h",
                $time,
                irq_vif.gpio_in
            );

    end

endmodule



