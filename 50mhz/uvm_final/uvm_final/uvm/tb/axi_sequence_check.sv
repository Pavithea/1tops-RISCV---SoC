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
// `include "axi4lite_slave_model.sv"
`include "scoreboard/axi_basic_scoreboard.sv"
`include "coverage/axi_functional_coverage.sv"

`ifdef HAS_IRQ_VIP
`include "irq/irq_vip.sv"
`endif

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

`ifdef HAS_IRQ_VIP
    irq_monitor                     irq_mon;
    irq_checker                     irq_chk;
`endif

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

        seqr = uvm_sequencer #(axi_transaction)::type_id::create("seqr", this);
        drv  = axi_basic_driver::type_id::create("drv", this);
        mon  = axi_basic_monitor::type_id::create("mon", this);
        sb   = axi_basic_scoreboard::type_id::create("sb", this);
        cov  = axi_functional_coverage::type_id::create("cov", this);

`ifdef HAS_IRQ_VIP
        irq_mon = irq_monitor::type_id::create("irq_mon", this);
        irq_chk = irq_checker::type_id::create("irq_chk", this);
`endif

        `uvm_info("MON_CREATED", "AXI monitor component created", UVM_LOW)
        `uvm_info("SB_CREATED",  "AXI scoreboard component created", UVM_LOW)
        `uvm_info("COV_CREATED", "AXI functional coverage component created", UVM_LOW)
    endfunction

    //========================================================
    // CONNECT PHASE
    //========================================================

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        drv.seq_item_port.connect(seqr.seq_item_export);
        mon.ap.connect(sb.analysis_export);
        mon.ap.connect(cov.analysis_export);

`ifdef HAS_IRQ_VIP
        irq_mon.ap.connect(irq_chk.analysis_export);
`endif

        `uvm_info("SB_CONNECT",  "Monitor connected to scoreboard", UVM_LOW)
        `uvm_info("COV_CONNECT", "AXI monitor connected to functional coverage", UVM_LOW)
    endfunction

    //========================================================
    // RUN PHASE
    //========================================================

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);

        seq = axi_basic_sequence::type_id::create("seq");

        `uvm_info("SEQ_TEST", "Starting AXI sequence", UVM_LOW)
        seq.start(seqr);
        `uvm_info("SEQ_TEST", "AXI sequence completed", UVM_LOW)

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
    // CLOCK & RESET GENERATION (10 ns period)
    //========================================================

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        resetn = 1'b0;
        repeat (5) @(posedge clk);
        resetn = 1'b1;
    end

    //========================================================
    // INTERFACES
    //========================================================

    axi4lite_if axi_if (
        .ACLK    (clk),
        .ARESETn (resetn)
    );

`ifdef HAS_IRQ_VIP
    irq_if u_irq_if (
        .aclk    (clk),
        .aresetn (resetn)
    );
`else
    logic [3:0] irq_sources_tied;
    logic       irq_out_unused;
    assign irq_sources_tied = 4'b0000;
`endif

    //========================================================
    // AXI4-LITE PERIPHERAL VIP (REPLACES SLAVE MODEL)
    //========================================================

    axi4lite_periph_vip #(
        .BASE_ADDR   (32'h0001_0000),
        .ADDR_MASK   (32'h0000_00FF),
        .WAIT_CYCLES (0)
    ) periph_vip (
        .aclk        (clk),
        .aresetn     (resetn),
        .awvalid     (axi_if.AWVALID),
        .awready     (axi_if.AWREADY),
        .awaddr      (axi_if.AWADDR),
        .wvalid      (axi_if.WVALID),
        .wready      (axi_if.WREADY),
        .wdata       (axi_if.WDATA),
        .wstrb       (axi_if.WSTRB),
        .bvalid      (axi_if.BVALID),
        .bready      (axi_if.BREADY),
        .bresp       (axi_if.BRESP),
        .arvalid     (axi_if.ARVALID),
        .arready     (axi_if.ARREADY),
        .araddr      (axi_if.ARADDR),
        .rvalid      (axi_if.RVALID),
        .rready      (axi_if.RREADY),
        .rdata       (axi_if.RDATA),
        .rresp       (axi_if.RRESP),
`ifdef HAS_IRQ_VIP
        .irq_sources (u_irq_if.irq_sources),
        .irq_out     (u_irq_if.irq_out)
`else
        .irq_sources (irq_sources_tied),
        .irq_out     (irq_out_unused)
`endif
    );

    //========================================================
    // CONFIGURE VIRTUAL INTERFACES AND START UVM
    //========================================================

    initial begin
        uvm_config_db #(virtual axi4lite_if)::set(
            null, "uvm_test_top.drv", "vif", axi_if
        );
        uvm_config_db #(virtual axi4lite_if)::set(
            null, "uvm_test_top.mon", "vif", axi_if
        );

`ifdef HAS_IRQ_VIP
        uvm_config_db #(virtual irq_if)::set(
            null, "uvm_test_top.irq_mon", "vif", u_irq_if
        );
`endif

        run_test("axi_sequence_test");
    end

endmodule

`endif
