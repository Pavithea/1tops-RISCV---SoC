
`ifndef IRQ_COVERAGE_SV
`define IRQ_COVERAGE_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../irq_transaction.sv"

class irq_coverage extends uvm_subscriber #(irq_observed_transaction);
    `uvm_component_utils(irq_coverage)

    int unsigned samples;

    covergroup irq_cg with function sample(
        irq_event_e event_kind,
        bit [31:0] gpio_value,
        bit software_irq,
        bit timer_irq,
        bit external_irq,
        bit trap_taken
    );

        cp_event : coverpoint event_kind {
            bins gpio_source     = {IRQ_GPIO_SOURCE};
            bins software_source = {IRQ_SOFTWARE_SOURCE};
            bins timer_source    = {IRQ_TIMER_SOURCE};
            bins external_source = {IRQ_EXTERNAL_TO_CPU};
            bins cpu_trap         = {IRQ_CPU_TRAP};
        }

        cp_gpio_level : coverpoint (gpio_value != 0) {
            bins all_low  = {0};
            bins any_high = {1};
        }

        cp_sw    : coverpoint software_irq;
        cp_timer : coverpoint timer_irq;
        cp_ext   : coverpoint external_irq;
        cp_trap  : coverpoint trap_taken;

        event_trap_cross : cross cp_event, cp_trap;

    endgroup

    function new(string name="irq_coverage", uvm_component parent=null);
        super.new(name,parent);
        irq_cg = new();
        samples = 0;
    endfunction

    function void write(irq_observed_transaction t);
        samples++;

        irq_cg.sample(
            t.event_kind,
            t.gpio_value,
            t.software_irq,
            t.timer_irq,
            t.external_irq,
            t.trap_taken
        );
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info("IRQ_COV_SUMMARY",
            $sformatf("IRQ samples=%0d coverage=%0.2f%%",
                      samples, irq_cg.get_coverage()),
            UVM_NONE)
    endfunction

endclass

`endif

