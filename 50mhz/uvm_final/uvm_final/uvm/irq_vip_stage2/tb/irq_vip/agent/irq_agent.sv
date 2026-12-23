`ifndef IRQ_AGENT_SV
`define IRQ_AGENT_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "irq_driver.sv"
`include "irq_monitor.sv"

class irq_agent extends uvm_agent;
    `uvm_component_utils(irq_agent)
    irq_driver driver;
    irq_monitor monitor;
    uvm_sequencer #(irq_transaction) sequencer;

    function new(string name="irq_agent", uvm_component parent=null);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        monitor = irq_monitor::type_id::create("monitor",this);
        if (get_is_active() == UVM_ACTIVE) begin
            sequencer = uvm_sequencer#(irq_transaction)::type_id::create("sequencer",this);
            driver = irq_driver::type_id::create("driver",this);
        end
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        if (get_is_active() == UVM_ACTIVE)
            driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
endclass

`endif
