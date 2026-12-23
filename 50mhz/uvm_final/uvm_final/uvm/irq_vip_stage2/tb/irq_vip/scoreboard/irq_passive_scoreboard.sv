
`ifndef IRQ_VIP_PASSIVE_SCOREBOARD_SV
`define IRQ_VIP_PASSIVE_SCOREBOARD_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../irq_transaction.sv"

class irq_passive_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(irq_passive_scoreboard)

    // Receive transactions published by irq_monitor.
    uvm_analysis_imp #(
        irq_observed_transaction,
        irq_passive_scoreboard
    ) analysis_export;

    int gpio_count;
    int sw_count;
    int timer_count;
    int ext_count;
    int trap_count;

    function new(string name = "irq_passive_scoreboard",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        analysis_export = new("analysis_export", this);

        gpio_count  = 0;
        sw_count    = 0;
        timer_count = 0;
        ext_count   = 0;
        trap_count  = 0;
    endfunction

    // Called automatically whenever monitor.ap publishes
    // an irq_observed_transaction.
    function void write(irq_observed_transaction tr);

        case (tr.event_kind)

            IRQ_GPIO_SOURCE: begin
                gpio_count++;

                `uvm_info("PASSIVE_SB",
                          "GPIO event observed",
                          UVM_MEDIUM)
            end

            IRQ_SOFTWARE_SOURCE: begin
                sw_count++;

                `uvm_info("PASSIVE_SB",
                          "Software IRQ event observed",
                          UVM_MEDIUM)
            end

            IRQ_TIMER_SOURCE: begin
                timer_count++;

                `uvm_info("PASSIVE_SB",
                          "Timer IRQ event observed",
                          UVM_MEDIUM)
            end

            IRQ_EXTERNAL_TO_CPU: begin
                ext_count++;

                `uvm_info("PASSIVE_SB",
                          "External IRQ event observed",
                          UVM_MEDIUM)
            end

            IRQ_CPU_TRAP: begin
                trap_count++;

                `uvm_info("PASSIVE_SB",
                          $sformatf(
                          "CPU trap observed EPC=%08h PC=%08h",
                          tr.epc,
                          tr.pc),
                          UVM_MEDIUM)
            end

            default: begin
                `uvm_error("PASSIVE_SB",
                           "Unknown IRQ event type received")
            end

        endcase

    endfunction

    // Check expected passive-test event counts.
    function void check_phase(uvm_phase phase);
        super.check_phase(phase);

        if ((gpio_count  == 0) &&
            (sw_count    == 1) &&
            (timer_count == 1) &&
            (ext_count   == 1) &&
            (trap_count  == 1)) begin

            `uvm_info("PASSIVE_SB",
                      "PASSIVE SCOREBOARD PASS: All event counts matched",
                      UVM_LOW)

        end
        else begin

            `uvm_error("PASSIVE_SB",
                       $sformatf(
                       "PASSIVE SCOREBOARD FAIL: GPIO=%0d SW=%0d TIMER=%0d EXT=%0d TRAP=%0d",
                       gpio_count,
                       sw_count,
                       timer_count,
                       ext_count,
                       trap_count))
        end

    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info("PASSIVE_SB",
                  $sformatf(
                  "Final counts: GPIO=%0d SW=%0d TIMER=%0d EXT=%0d TRAP=%0d",
                  gpio_count,
                  sw_count,
                  timer_count,
                  ext_count,
                  trap_count),
                  UVM_LOW)
    endfunction

endclass

`endif

