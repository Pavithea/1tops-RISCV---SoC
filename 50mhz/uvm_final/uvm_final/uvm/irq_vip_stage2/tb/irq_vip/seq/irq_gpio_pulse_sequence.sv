
`ifndef IRQ_GPIO_PULSE_SEQUENCE_SV
`define IRQ_GPIO_PULSE_SEQUENCE_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../irq_transaction.sv"

class irq_gpio_pulse_sequence extends uvm_sequence #(irq_transaction);
    `uvm_object_utils(irq_gpio_pulse_sequence)

    function new(string name="irq_gpio_pulse_sequence");
        super.new(name);
    endfunction

    task body();
        // Test GPIO bit 0
        send_gpio_pulse(32'h0000_0001, 2);

        // Test GPIO bit 1
        send_gpio_pulse(32'h0000_0002, 3);

        // Test GPIO bit 7
        send_gpio_pulse(32'h0000_0080, 4);

        // Test multiple GPIO bits together: bit 0 and bit 2
        send_gpio_pulse(32'h0000_0005, 5);

        // Test GPIO bit 31
        send_gpio_pulse(32'h8000_0000, 3);

        // Test a group of GPIO bits: bits 4 to 7
        send_gpio_pulse(32'h0000_00F0, 6);

        // Repeat GPIO bit 0 to check repeated pulse detection
        send_gpio_pulse(32'h0000_0001, 2);
    endtask

    task send_gpio_pulse(
        input bit [31:0] mask,
        input int unsigned cycles
    );
        irq_transaction req;

        req = irq_transaction::type_id::create("req");

        start_item(req);

        req.gpio_mask = mask;
        req.hold_cycles = cycles;
        req.gpio_level = 1'b1;

        finish_item(req);

        `uvm_info("IRQ_SEQ",
            $sformatf("GPIO pulse mask=%08h hold_cycles=%0d",
                      mask, cycles),
            UVM_MEDIUM)
    endtask

endclass

`endif
 
