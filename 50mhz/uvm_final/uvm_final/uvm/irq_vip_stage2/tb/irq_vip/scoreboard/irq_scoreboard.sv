`ifndef IRQ_SCOREBOARD_SV
`define IRQ_SCOREBOARD_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../irq_transaction.sv"

class irq_scoreboard extends uvm_subscriber #(irq_observed_transaction);

    `uvm_component_utils(irq_scoreboard)

int unsigned gpio_count;
    int unsigned software_count;
    int unsigned timer_count;
    int unsigned external_count;
    int unsigned trap_count;

function new(string name="irq_scoreboard",
                 uvm_component parent=null);
        super.new(name,parent);

gpio_count     = 0;
        software_count = 0;
        timer_count    = 0;
        external_count = 0;
        trap_count     = 0;
    endfunction

// Check every observed transaction
    function void write(irq_observed_transaction t);

        case (t.event_kind)

            IRQ_GPIO_SOURCE: begin

                gpio_count++;

case (gpio_count)
                    1:  check_gpio(t, 32'h00000001);
                    2:  check_gpio(t, 32'h00000000);
                    3:  check_gpio(t, 32'h00000002);
                    4:  check_gpio(t, 32'h00000000);
                    5:  check_gpio(t, 32'h00000080);
                    6:  check_gpio(t, 32'h00000000);
                    7:  check_gpio(t, 32'h00000005);
                    8:  check_gpio(t, 32'h00000000);
                    9:  check_gpio(t, 32'h80000000);
                    10: check_gpio(t, 32'h00000000);
                    11: check_gpio(t, 32'h000000F0);
                    12: check_gpio(t, 32'h00000000);
                    13: check_gpio(t, 32'h00000001);
                    14: check_gpio(t, 32'h00000000);

default:
                        `uvm_error("IRQ_SB",
                            "Unexpected extra GPIO transition")
                endcase
            end

            IRQ_SOFTWARE_SOURCE: begin

                software_count++;

if (!t.software_irq)
                    `uvm_error("IRQ_SB",
                        "Software IRQ event reported but signal is LOW")

if (software_count > 3)
                    `uvm_error("IRQ_SB",
                        "Unexpected extra software IRQ event")
                else
                    `uvm_info("IRQ_SB",
                        $sformatf("Software IRQ event %0d PASS",
                                  software_count),
                        UVM_MEDIUM)
            end

            IRQ_TIMER_SOURCE: begin

                timer_count++;

if (!t.timer_irq)
                    `uvm_error("IRQ_SB",
                        "Timer IRQ event reported but signal is LOW")

if (timer_count > 6)
                    `uvm_error("IRQ_SB",
                        "Unexpected extra timer IRQ event")
                else
                    `uvm_info("IRQ_SB",
                        $sformatf("Timer IRQ event %0d PASS",
                                  timer_count),
                        UVM_MEDIUM)
            end

            IRQ_EXTERNAL_TO_CPU: begin

                external_count++;

if (!t.external_irq)
                    `uvm_error("IRQ_SB",
                        "External IRQ event reported but signal is LOW")

if (external_count > 1)
                    `uvm_error("IRQ_SB",
                        "Unexpected duplicate external IRQ event")
                else
                    `uvm_info("IRQ_SB",
                        "External IRQ event PASS",
                        UVM_MEDIUM)
            end

            IRQ_CPU_TRAP: begin

                trap_count++;

if (!t.trap_taken)
                    `uvm_error("IRQ_SB",
                        "Trap event reported but trap_taken is LOW")

if (t.epc != 32'h00001040)
                    `uvm_error("IRQ_SB",
                        $sformatf("Incorrect EPC: expected 00001040, observed %08h",
                                  t.epc))

if (t.pc != 32'h00001080)
                    `uvm_error("IRQ_SB",
                        $sformatf("Incorrect PC: expected 00001080, observed %08h",
                                  t.pc))

if (trap_count > 1)
                    `uvm_error("IRQ_SB",
                        "Unexpected duplicate CPU trap event")
                else
                    `uvm_info("IRQ_SB",
                        "CPU trap event PASS",
                        UVM_MEDIUM)
            end

default:
                `uvm_error("IRQ_SB",
                    "Unknown IRQ event type")

        endcase

    endfunction

// GPIO value checker
    function void check_gpio(
        irq_observed_transaction t,
        bit [31:0] expected_value
    );

if (t.gpio_value !== expected_value)
            `uvm_error("IRQ_SB",
                $sformatf("GPIO mismatch at transition %0d: expected %08h observed %08h",
                          gpio_count,
                          expected_value,
                          t.gpio_value))
        else
            `uvm_info("IRQ_SB",
                $sformatf("GPIO transition %0d PASS: %08h",
                          gpio_count,
                          t.gpio_value),
                UVM_MEDIUM)

    endfunction

// Final scoreboard summary
    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

`uvm_info("IRQ_SB",
            $sformatf("Final counts: GPIO=%0d SW=%0d TIMER=%0d EXT=%0d TRAP=%0d",
                      gpio_count,
                      software_count,
                      timer_count,
                      external_count,
                      trap_count),
            UVM_NONE)

if ((gpio_count == 14) &&
            (software_count == 3) &&
            (timer_count == 6) &&
            (external_count == 1) &&
            (trap_count == 1)) begin

`uvm_info("IRQ_SB",
                "SCOREBOARD PASS: All event counts matched",
                UVM_NONE)

end
        else begin

`uvm_error("IRQ_SB",
                "SCOREBOARD FAIL: Event counts do not match expected values")

        end

    endfunction

endclass

`endif
