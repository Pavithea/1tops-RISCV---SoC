
`ifndef IRQ_MONITOR_SV
`define IRQ_MONITOR_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../irq_transaction.sv"

class irq_monitor extends uvm_monitor;

    `uvm_component_utils(irq_monitor)

    virtual irq_if vif;

    uvm_analysis_port #(irq_observed_transaction) ap;

    bit [31:0] prev_gpio_value;
    bit prev_sw_irq;
    bit prev_timer_irq;
    bit prev_ext_irq;
    bit prev_trap;

    bit baseline_valid;

    function new(string name = "irq_monitor",
                 uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction


    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual irq_if)::get(
                this, "", "vif", vif)) begin
            `uvm_fatal("IRQ_MON",
                       "Virtual interface irq_if not configured")
        end
    endfunction


    task run_phase(uvm_phase phase);

        irq_observed_transaction tr;

        prev_gpio_value = '0;
        prev_sw_irq     = 0;
        prev_timer_irq  = 0;
        prev_ext_irq    = 0;
        prev_trap       = 0;

        baseline_valid = 0;

        forever begin

            @(vif.mon_cb);

            // Ignore observations while reset is active.
            if (vif.mon_cb.rst_n !== 1'b1) begin

                baseline_valid = 0;

            end
            else begin

                // First active sample establishes a baseline.
                // Do not report signals already HIGH as new edges.
                if (!baseline_valid) begin

                    prev_gpio_value = vif.mon_cb.gpio_in;
                    prev_sw_irq    = vif.mon_cb.software_irq;
                    prev_timer_irq = vif.mon_cb.timer_irq;
                    prev_ext_irq   = vif.mon_cb.external_irq;
                    prev_trap      = vif.mon_cb.trap_taken;

                    baseline_valid = 1;

                    `uvm_info("IRQ_MON",
                        "Post-reset signal baseline established",
                        UVM_LOW)

                end
                else begin

                    // GPIO transition detection.
                    if (vif.mon_cb.gpio_in != prev_gpio_value) begin

                        tr = irq_observed_transaction::type_id::create(
                                "gpio_evt");

                        tr.event_kind = IRQ_GPIO_SOURCE;

                        sample_fields(tr);

                        ap.write(tr);

                        `uvm_info("IRQ_MON",
                            $sformatf(
                                "GPIO change: %08h -> %08h",
                                prev_gpio_value,
                                vif.mon_cb.gpio_in),
                            UVM_MEDIUM)
                    end


                    // Software IRQ rising edge.
                    if (vif.mon_cb.software_irq &&
                        !prev_sw_irq) begin

                        tr = irq_observed_transaction::type_id::create(
                                "sw_evt");

                        tr.event_kind = IRQ_SOFTWARE_SOURCE;

                        sample_fields(tr);

                        ap.write(tr);
                    end


                    // Timer IRQ rising edge.
                    if (vif.mon_cb.timer_irq &&
                        !prev_timer_irq) begin

                        tr = irq_observed_transaction::type_id::create(
                                "timer_evt");

                        tr.event_kind = IRQ_TIMER_SOURCE;

                        sample_fields(tr);

                        ap.write(tr);
                    end


                    // External IRQ rising edge.
                    if (vif.mon_cb.external_irq &&
                        !prev_ext_irq) begin

                        tr = irq_observed_transaction::type_id::create(
                                "ext_evt");

                        tr.event_kind = IRQ_EXTERNAL_TO_CPU;

                        sample_fields(tr);

                        ap.write(tr);
                    end


                    // CPU trap rising edge.
                    if (vif.mon_cb.trap_taken &&
                        !prev_trap) begin

                        tr = irq_observed_transaction::type_id::create(
                                "trap_evt");

                        tr.event_kind = IRQ_CPU_TRAP;

                        sample_fields(tr);

                        ap.write(tr);

                        `uvm_info("IRQ_MON",
                            $sformatf(
                                "CPU trap observed EPC=%08h PC=%08h",
                                vif.mon_cb.epc_debug,
                                vif.mon_cb.pc_debug),
                            UVM_MEDIUM)
                    end


                    // Update previous sampled values.
                    prev_gpio_value = vif.mon_cb.gpio_in;
                    prev_sw_irq     = vif.mon_cb.software_irq;
                    prev_timer_irq  = vif.mon_cb.timer_irq;
                    prev_ext_irq    = vif.mon_cb.external_irq;
                    prev_trap       = vif.mon_cb.trap_taken;

                end
            end

        end

    endtask


    function void sample_fields(irq_observed_transaction tr);

        tr.gpio_value   = vif.mon_cb.gpio_in;
        tr.software_irq = vif.mon_cb.software_irq;
        tr.timer_irq    = vif.mon_cb.timer_irq;
        tr.external_irq = vif.mon_cb.external_irq;
        tr.trap_taken   = vif.mon_cb.trap_taken;

        tr.epc = vif.mon_cb.epc_debug;
        tr.pc  = vif.mon_cb.pc_debug;

    endfunction

endclass

`endif

