
`ifndef IRQ_VIP_PASSIVE_TEST_SV
`define IRQ_VIP_PASSIVE_TEST_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../coverage/irq_coverage.sv"
`include "../scoreboard/irq_passive_scoreboard.sv"

class irq_vip_passive_test extends uvm_test;

    `uvm_component_utils(irq_vip_passive_test)

    irq_agent              agent;
    irq_coverage           irq_cov;
    irq_passive_scoreboard irq_sb;

    virtual irq_if vif;

    function new(string name = "irq_vip_passive_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Create IRQ agent.
        agent = irq_agent::type_id::create("agent", this);

        // Configure passive mode.
        uvm_config_db#(uvm_active_passive_enum)::set(
            this,
            "agent",
            "is_active",
            UVM_PASSIVE
        );

        // Create coverage and passive-specific scoreboard.
        irq_cov = irq_coverage::type_id::create("irq_cov", this);

        irq_sb = irq_passive_scoreboard::type_id::create(
            "irq_sb", this
        );

        // Get virtual interface.
        if (!uvm_config_db#(virtual irq_if)::get(
                this, "", "vif", vif)) begin
            `uvm_fatal("IRQ_PASSIVE",
                       "Virtual interface irq_if not configured")
        end

    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        // Passive monitor publishes observations.
        agent.monitor.ap.connect(irq_cov.analysis_export);
        agent.monitor.ap.connect(irq_sb.analysis_export);

    endfunction

    task run_phase(uvm_phase phase);

        phase.raise_objection(this);
// --------------------------------------------------
// Passive Agent Structural Verification
// --------------------------------------------------

// Monitor must exist.
if (agent.monitor != null) begin
    `uvm_info("PASSIVE_CHECK",
              "PASS: Monitor is instantiated",
              UVM_LOW)
end
else begin
    `uvm_error("PASSIVE_CHECK",
               "FAIL: Monitor is missing")
end

// Driver must not exist in passive mode.
if (agent.driver == null) begin
    `uvm_info("PASSIVE_CHECK",
              "PASS: Driver is absent in passive mode",
              UVM_LOW)
end
else begin
    `uvm_error("PASSIVE_CHECK",
               "FAIL: Driver exists in passive mode")
end

// Sequencer must not exist in passive mode.
if (agent.sequencer == null) begin
    `uvm_info("PASSIVE_CHECK",
              "PASS: Sequencer is absent in passive mode",
              UVM_LOW)
end
else begin
    `uvm_error("PASSIVE_CHECK",
               "FAIL: Sequencer exists in passive mode")
end

// --------------------------------------------------

        // Wait until reset is released.
        wait (vif.rst_n === 1'b1);

        `uvm_info("IRQ_PASSIVE",
                  "Passive IRQ monitor test started",
                  UVM_MEDIUM)

        // Software IRQ pulse.
        @(negedge vif.clk);
        vif.software_irq = 1'b1;

        repeat (3) @(negedge vif.clk);

        vif.software_irq = 1'b0;

        // Timer IRQ pulse.
        repeat (2) @(negedge vif.clk);
        vif.timer_irq = 1'b1;

        repeat (3) @(negedge vif.clk);

        vif.timer_irq = 1'b0;

        // External IRQ pulse.
        repeat (2) @(negedge vif.clk);
        vif.external_irq = 1'b1;

        repeat (3) @(negedge vif.clk);

        vif.external_irq = 1'b0;

        // Trap observation.
        repeat (2) @(negedge vif.clk);

        vif.epc_debug  = 32'h0000_1040;
        vif.pc_debug   = 32'h0000_1080;
        vif.trap_taken = 1'b1;

        repeat (2) @(negedge vif.clk);

        vif.trap_taken = 1'b0;

        // Allow monitor and subscribers to process events.
        repeat (10) @(posedge vif.clk);

        `uvm_info("IRQ_PASSIVE",
                  "Passive IRQ monitor test completed",
                  UVM_MEDIUM)

        phase.drop_objection(this);

    endtask

endclass

`endif

