`ifndef IRQ_DRIVER_SV
`define IRQ_DRIVER_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../irq_transaction.sv"

class irq_driver extends uvm_driver #(irq_transaction);

    `uvm_component_utils(irq_driver)

    virtual irq_if vif;

    function new(string name = "irq_driver",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction


    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual irq_if)::get(
                this, "", "vif", vif)) begin
            `uvm_fatal("IRQ_DRV",
                       "Virtual interface irq_if not configured")
        end
    endfunction


    task run_phase(uvm_phase phase);

        irq_transaction req;
        int unsigned cycle_count;

        // Wait for a driver clock edge before initializing GPIO.
        @(vif.drv_cb);
        vif.drv_cb.gpio_in <= '0;

        forever begin

            // Get next sequence item.
            seq_item_port.get_next_item(req);

            // Wait until reset is released.
            while (vif.rst_n !== 1'b1) begin
                @(vif.drv_cb);
            end

            // Start GPIO pulse on a falling clock edge.
            @(vif.drv_cb);

            if (vif.rst_n !== 1'b1) begin
                vif.drv_cb.gpio_in <= '0;
                seq_item_port.item_done();
                continue;
            end

            // Drive requested GPIO bits HIGH.
            vif.drv_cb.gpio_in <=
                (vif.gpio_in | req.gpio_mask);

            cycle_count = 0;

            // Hold GPIO HIGH for requested cycles.
            while (cycle_count < req.hold_cycles) begin

                @(vif.drv_cb);

                // Reset asserted during active pulse.
                if (vif.rst_n !== 1'b1) begin
                    vif.drv_cb.gpio_in <= '0;
                    break;
                end

                cycle_count++;
            end

            // If reset interrupted the pulse, force GPIO LOW.
            if (vif.rst_n !== 1'b1) begin
                vif.drv_cb.gpio_in <= '0;
            end
            else begin
                // Normal pulse completion: clear requested bits.
                vif.drv_cb.gpio_in <=
                    (vif.gpio_in & ~req.gpio_mask);
            end

            // Complete sequence item.
            seq_item_port.item_done();

        end

    endtask

endclass

`endif
