
`ifndef IRQ_VIP_SMOKE_TEST_SV
`define IRQ_VIP_SMOKE_TEST_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../seq/irq_gpio_pulse_sequence.sv"
`include "../coverage/irq_coverage.sv"
`include "../scoreboard/irq_scoreboard.sv"

class irq_vip_smoke_test extends uvm_test;

    `uvm_component_utils(irq_vip_smoke_test)

    irq_agent       agent;
    irq_coverage    irq_cov;
    irq_scoreboard  irq_sb;

    virtual irq_if vif;

    function new(string name="irq_vip_smoke_test",
                 uvm_component parent=null);
        super.new(name,parent);
    endfunction

    // BUILD PHASE
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        agent   = irq_agent::type_id::create("agent",this);
        irq_cov = irq_coverage::type_id::create("irq_cov",this);
        irq_sb  = irq_scoreboard::type_id::create("irq_sb",this);

        uvm_config_db#(uvm_active_passive_enum)::set(
            this, "agent", "is_active", UVM_ACTIVE
        );

        if (!uvm_config_db#(virtual irq_if)::get(
                this, "", "vif", vif))
            `uvm_fatal("IRQ_TEST",
                       "virtual irq_if not configured")

    endfunction

    // CONNECT PHASE
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        agent.monitor.ap.connect(irq_cov.analysis_export);
        agent.monitor.ap.connect(irq_sb.analysis_export);

    endfunction

    // RUN PHASE
    task run_phase(uvm_phase phase);

        irq_gpio_pulse_sequence seq;

        phase.raise_objection(this);
// --------------------------------------------------
// Active Agent Structural Verification
// --------------------------------------------------

// Monitor must exist.
if (agent.monitor != null) begin
    `uvm_info("ACTIVE_CHECK",
              "PASS: Monitor is instantiated",
              UVM_LOW)
end
else begin
    `uvm_error("ACTIVE_CHECK",
               "FAIL: Monitor is missing")
end

// Driver must exist in active mode.
if (agent.driver != null) begin
    `uvm_info("ACTIVE_CHECK",
              "PASS: Driver is instantiated",
              UVM_LOW)
end
else begin
    `uvm_error("ACTIVE_CHECK",
               "FAIL: Driver is missing")
end

// Sequencer must exist in active mode.
if (agent.sequencer != null) begin
    `uvm_info("ACTIVE_CHECK",
              "PASS: Sequencer is instantiated",
              UVM_LOW)
end
else begin
    `uvm_error("ACTIVE_CHECK",
               "FAIL: Sequencer is missing")
end

// --------------------------------------------------

        // Wait until reset is released before normal stimulus
        wait (vif.rst_n === 1'b1);

        // Stage 2: GPIO pulse sequence
        `uvm_info("IRQ_TEST",
                  "Starting GPIO pulse sequence",
                  UVM_MEDIUM)

        seq = irq_gpio_pulse_sequence::type_id::create("seq");
        seq.start(agent.sequencer);

        // Stage 4.2: Software IRQ single pulse
        `uvm_info("IRQ_TEST",
                  "Software IRQ Test 1: Single pulse",
                  UVM_MEDIUM)

        @(negedge vif.clk);
        vif.software_irq = 1'b1;
        repeat (3) @(negedge vif.clk);
        vif.software_irq = 1'b0;

        // Stage 4.2: Software IRQ held HIGH
        `uvm_info("IRQ_TEST",
                  "Software IRQ Test 2: Held high",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.software_irq = 1'b1;
        repeat (6) @(negedge vif.clk);
        vif.software_irq = 1'b0;

        // Stage 4.2: Software IRQ re-trigger
        `uvm_info("IRQ_TEST",
                  "Software IRQ Test 3: Re-trigger",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.software_irq = 1'b1;
        repeat (3) @(negedge vif.clk);
        vif.software_irq = 1'b0;

        // Stage 4.3: Timer IRQ single pulse
        `uvm_info("IRQ_TEST",
                  "Timer IRQ Test 1: Single pulse",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.timer_irq = 1'b1;
        repeat (3) @(negedge vif.clk);
        vif.timer_irq = 1'b0;

        // Stage 4.3: Timer IRQ held HIGH
        `uvm_info("IRQ_TEST",
                  "Timer IRQ Test 2: Held high",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.timer_irq = 1'b1;
        repeat (6) @(negedge vif.clk);
        vif.timer_irq = 1'b0;

        // Stage 4.3: Timer IRQ re-trigger
        `uvm_info("IRQ_TEST",
                  "Timer IRQ Test 3: Re-trigger",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.timer_irq = 1'b1;
        repeat (3) @(negedge vif.clk);
        vif.timer_irq = 1'b0;

        // Stage 4.5 Test 4: Long duration HIGH
        // Expected: exactly 1 rising-edge event
        `uvm_info("IRQ_TEST",
                  "Timer IRQ Test 4: Long HIGH for 10 cycles",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.timer_irq = 1'b1;
        repeat (10) @(negedge vif.clk);
        vif.timer_irq = 1'b0;

        // Stage 4.5 Test 5: Closely spaced distinct pulses
        // Expected: 2 rising-edge events
        `uvm_info("IRQ_TEST",
                  "Timer IRQ Test 5: Closely spaced pulses",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);

        vif.timer_irq = 1'b1;
        repeat (1) @(negedge vif.clk);

        vif.timer_irq = 1'b0;
        repeat (1) @(negedge vif.clk);

        vif.timer_irq = 1'b1;
        repeat (1) @(negedge vif.clk);

        vif.timer_irq = 1'b0;

        // Stage 4.5 Test 6: Idle LOW
        // Expected: zero additional IRQ events
        `uvm_info("IRQ_TEST",
                  "Timer IRQ Test 6: Idle LOW",
                  UVM_MEDIUM)

        repeat (5) @(negedge vif.clk);

        // Stage 3A: External IRQ single pulse
        `uvm_info("IRQ_TEST",
                  "Driving external IRQ",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.external_irq = 1'b1;
        repeat (5) @(negedge vif.clk);
        vif.external_irq = 1'b0;

        // Stage 3A: Standalone trap observation
        `uvm_info("IRQ_TEST",
                  "Driving standalone trap event",
                  UVM_MEDIUM)

        repeat (2) @(negedge vif.clk);
        vif.epc_debug  = 32'h0000_1040;
        vif.pc_debug   = 32'h0000_1080;
        vif.trap_taken = 1'b1;

        repeat (2) @(negedge vif.clk);
        vif.trap_taken = 1'b0;

        // Allow monitor and subscribers to sample
        repeat (10) @(posedge vif.clk);

        phase.drop_objection(this);

    endtask

endclass

`endif

