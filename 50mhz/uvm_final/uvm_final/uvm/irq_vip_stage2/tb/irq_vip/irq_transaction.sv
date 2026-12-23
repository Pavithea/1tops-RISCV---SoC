`ifndef IRQ_TRANSACTION_SV
`define IRQ_TRANSACTION_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class irq_transaction extends uvm_sequence_item;
    rand bit [31:0] gpio_mask;
    rand int unsigned hold_cycles;
    rand bit gpio_level;

    constraint c_hold { hold_cycles inside {[1:1000]}; }
    constraint c_mask { gpio_mask != 0; }

    `uvm_object_utils_begin(irq_transaction)
        `uvm_field_int(gpio_mask, UVM_ALL_ON)
        `uvm_field_int(hold_cycles, UVM_ALL_ON)
        `uvm_field_int(gpio_level, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name="irq_transaction");
        super.new(name);
    endfunction
endclass

typedef enum bit [2:0] {IRQ_GPIO_SOURCE, IRQ_SOFTWARE_SOURCE,
                       IRQ_TIMER_SOURCE, IRQ_EXTERNAL_TO_CPU,
                       IRQ_CPU_TRAP} irq_event_e;

class irq_observed_transaction extends uvm_sequence_item;
    irq_event_e event_kind;
    bit [31:0] gpio_value;
    bit software_irq;
    bit timer_irq;
    bit external_irq;
    bit trap_taken;
    bit [31:0] epc;
    bit [31:0] pc;

    `uvm_object_utils_begin(irq_observed_transaction)
        `uvm_field_enum(irq_event_e, event_kind, UVM_ALL_ON)
        `uvm_field_int(gpio_value, UVM_ALL_ON)
        `uvm_field_int(software_irq, UVM_ALL_ON)
        `uvm_field_int(timer_irq, UVM_ALL_ON)
        `uvm_field_int(external_irq, UVM_ALL_ON)
        `uvm_field_int(trap_taken, UVM_ALL_ON)
        `uvm_field_int(epc, UVM_ALL_ON)
        `uvm_field_int(pc, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name="irq_observed_transaction");
        super.new(name);
    endfunction
endclass

`endif
