
`ifndef AXI_SEQUENCE_CHECK_SV
`define AXI_SEQUENCE_CHECK_SV

`include "uvm_macros.svh"
import uvm_pkg::*;

//============================================================
// UVM CLASS INCLUDES
//============================================================

`include "axi_transaction.sv"
`include "axi_basic_sequence.sv"
`include "axi_basic_driver.sv"
`include "axi_basic_monitor.sv"
`include "axi4lite_slave_model.sv"
`include "scoreboard/axi_basic_scoreboard.sv"
`include "coverage/axi_functional_coverage.sv"

//============================================================
// UVM TEST
//============================================================

class axi_sequence_test extends uvm_test;

    `uvm_component_utils(axi_sequence_test)

    //========================================================
    // UVM COMPONENTS
    //========================================================

    uvm_sequencer #(axi_transaction) seqr;

    axi_basic_sequence              seq;
    axi_basic_driver                drv;
    axi_basic_monitor               mon;
    axi_basic_scoreboard            sb;
    axi_functional_coverage         cov;

    //========================================================
    // CONSTRUCTOR
    //========================================================

    function new(
        string name = "axi_sequence_test",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction

    //========================================================
    // BUILD PHASE
    //========================================================

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        // Create Sequencer
        seqr = uvm_sequencer #(axi_transaction)::type_id::create(
            "seqr", this
        );

        // Create Driver
        drv = axi_basic_driver::type_id::create(
            "drv", this
        );

        // Create Monitor
        mon = axi_basic_monitor::type_id::create(
            "mon", this
        );

        // Create Scoreboard
        sb = axi_basic_scoreboard::type_id::create(
            "sb", this
        );

        // Create Functional Coverage Collector
        cov = axi_functional_coverage::type_id::create(
            "cov", this
        );

        // Component Creation Messages
        `uvm_info("MON_CREATED",
                  "AXI monitor component created",
                  UVM_LOW)

        `uvm_info("SB_CREATED",
                  "AXI scoreboard component created",
                  UVM_LOW)

        `uvm_info("COV_CREATED",
                  "AXI functional coverage component created",
                  UVM_LOW)

    endfunction

    //========================================================
    // CONNECT PHASE
    //========================================================

    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);

        // Connect Driver to Sequencer
        drv.seq_item_port.connect(
            seqr.seq_item_export
        );

        // Connect Monitor Analysis Port to Scoreboard
        mon.ap.connect(
            sb.analysis_export
        );

        // Connect Monitor Analysis Port to Coverage Collector
        mon.ap.connect(
            cov.analysis_export
        );

        // Connection Messages
        `uvm_info("SB_CONNECT",
                  "Monitor connected to scoreboard",
                  UVM_LOW)

        `uvm_info("COV_CONNECT",
                  "AXI monitor connected to functional coverage",
                  UVM_LOW)

    endfunction

    //========================================================
    // RUN PHASE
    //========================================================

    task run_phase(uvm_phase phase);

        phase.raise_objection(this);

        // Create Basic AXI Sequence
        seq = axi_basic_sequence::type_id::create("seq");

        `uvm_info("SEQ_TEST",
                  "Starting AXI sequence",
                  UVM_LOW)

        // Start Sequence
        seq.start(seqr);

        `uvm_info("SEQ_TEST",
                  "AXI sequence completed",
                  UVM_LOW)

        phase.drop_objection(this);

    endtask

endclass


//============================================================
// TOP-LEVEL TESTBENCH MODULE
//============================================================

module axi_sequence_check;

    logic clk;
    logic resetn;

    //========================================================
    // CLOCK GENERATION
    // 10 ns clock period
    //========================================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end

    //========================================================
    // RESET GENERATION
    //========================================================

    initial begin

        resetn = 1'b0;

        repeat (5)
            @(posedge clk);

        resetn = 1'b1;

    end

    //========================================================
    // AXI4-LITE INTERFACE
    //========================================================

    axi4lite_if axi_if (
        .ACLK    (clk),
        .ARESETn (resetn)
    );

    //========================================================
    // AXI SLAVE MEMORY MODEL
    //========================================================

    axi4lite_slave_model slv (
        .axi(axi_if)
    );

    //========================================================
    // CONFIGURE VIRTUAL INTERFACES AND START UVM
    //========================================================

    initial begin

        // Configure Driver Virtual Interface
        uvm_config_db #(virtual axi4lite_if)::set(
            null,
            "uvm_test_top.drv",
            "vif",
            axi_if
        );

        // Configure Monitor Virtual Interface
        uvm_config_db #(virtual axi4lite_if)::set(
            null,
            "uvm_test_top.mon",
            "vif",
            axi_if
        );

        // Start UVM Test
        run_test("axi_sequence_test");

    end

endmodule

`endif

