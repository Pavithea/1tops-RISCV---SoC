`ifndef IRQ_MONITOR_SV
`define IRQ_MONITOR_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../irq_transaction.sv"

class irq_monitor extends uvm_monitor;
    `uvm_component_utils(irq_monitor)

    virtual irq_if vif;
    uvm_analysis_port #(irq_observed_transaction) ap;

    bit prev_gpio_irq;
    bit prev_sw_irq;
    bit prev_timer_irq;
    bit prev_ext_irq;
    bit prev_trap;

    function new(string name="irq_monitor", uvm_component parent=null);
        super.new(name,parent);
        ap = new("ap",this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual irq_if)::get(this,"","vif",vif))
            `uvm_fatal("IRQ_MON", "virtual irq_if not configured")
    endfunction

    task run_phase(uvm_phase phase);
        irq_observed_transaction tr;
        prev_gpio_irq = 0;
        prev_sw_irq = 0;
        prev_timer_irq = 0;
        prev_ext_irq = 0;
        prev_trap = 0;
        forever begin
            @(vif.mon_cb);
            if (!vif.rst_n) begin
                prev_gpio_irq = 0;
                prev_sw_irq = 0;
                prev_timer_irq = 0;
                prev_ext_irq = 0;
                prev_trap = 0;
            end else begin
                // GPIO input is stimulus; peripheral edge detection and PLIC
                // aggregation are checked by observing external_irq and trap_taken.
                if (vif.software_irq && !prev_sw_irq) begin
                    tr = irq_observed_transaction::type_id::create("sw_evt");
                    tr.event_kind = IRQ_SOFTWARE_SOURCE;
                    sample_fields(tr); ap.write(tr);
                end
                if (vif.timer_irq && !prev_timer_irq) begin
                    tr = irq_observed_transaction::type_id::create("timer_evt");
                    tr.event_kind = IRQ_TIMER_SOURCE;
                    sample_fields(tr); ap.write(tr);
                end
                if (vif.external_irq && !prev_ext_irq) begin
                    tr = irq_observed_transaction::type_id::create("ext_evt");
                    tr.event_kind = IRQ_EXTERNAL_TO_CPU;
                    sample_fields(tr); ap.write(tr);
                end
                if (vif.trap_taken && !prev_trap) begin
                    tr = irq_observed_transaction::type_id::create("trap_evt");
                    tr.event_kind = IRQ_CPU_TRAP;
                    sample_fields(tr); ap.write(tr);
                    `uvm_info("IRQ_MON", $sformatf("CPU trap observed EPC=%08h PC=%08h",vif.epc_debug,vif.pc_debug), UVM_MEDIUM)
                end
                prev_sw_irq = vif.software_irq;
                prev_timer_irq = vif.timer_irq;
                prev_ext_irq = vif.external_irq;
                prev_trap = vif.trap_taken;
            end
        end
    endtask

    function void sample_fields(irq_observed_transaction tr);
        tr.gpio_value = vif.gpio_in;
        tr.software_irq = vif.software_irq;
        tr.timer_irq = vif.timer_irq;
        tr.external_irq = vif.external_irq;
        tr.trap_taken = vif.trap_taken;
        tr.epc = vif.epc_debug;
        tr.pc = vif.pc_debug;
    endfunction
endclass

`endif
