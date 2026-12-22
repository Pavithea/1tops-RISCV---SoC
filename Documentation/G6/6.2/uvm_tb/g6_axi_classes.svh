class g6_axi_item extends uvm_sequence_item;
  `uvm_object_utils(g6_axi_item)
  bit wr;
  logic [31:0] addr, data, rdata;
  logic [3:0] strb;
  logic [1:0] resp;
  function new(string name="g6_axi_item"); super.new(name); endfunction
endclass

class g6_axi_driver extends uvm_driver #(g6_axi_item);
  `uvm_component_utils(g6_axi_driver)
  virtual g6_axi_if vif;
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual g6_axi_if)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing AXI interface")
  endfunction
  task run_phase(uvm_phase phase);
    g6_axi_item tr;
    bit aw_done, w_done, got;
    vif.awvalid=0; vif.wvalid=0; vif.arvalid=0;
    vif.bready=0; vif.rready=0;
    vif.awaddr=0; vif.wdata=0; vif.wstrb=0; vif.araddr=0;
    forever begin
      seq_item_port.get_next_item(tr);
      wait(vif.rst === 1'b0);
      @(negedge vif.clk);
      if (tr.wr) begin
        vif.awaddr=tr.addr; vif.wdata=tr.data; vif.wstrb=tr.strb;
        vif.awvalid=1; vif.wvalid=1; vif.bready=0;
        aw_done=0; w_done=0;
        for (int n=0; n<2048 && !(aw_done && w_done); n++) begin
          @(posedge vif.clk);
          if (vif.awvalid && vif.awready) aw_done=1;
          if (vif.wvalid && vif.wready) w_done=1;
          @(negedge vif.clk);
          if (aw_done) vif.awvalid=0;
          if (w_done)  vif.wvalid=0;
        end
        if (!(aw_done && w_done)) `uvm_fatal("AXI_TIMEOUT","AW/W not accepted")
        vif.bready=1; got=0;
        for (int n=0; n<2048 && !got; n++) begin
          @(posedge vif.clk);
          if (vif.bvalid && vif.bready) begin tr.resp=vif.bresp; got=1; end
          @(negedge vif.clk);
        end
        vif.bready=0;
        if (!got) `uvm_fatal("AXI_TIMEOUT","B response missing")
      end else begin
        vif.araddr=tr.addr; vif.arvalid=1; vif.rready=0; got=0;
        for (int n=0; n<2048 && !got; n++) begin
          @(posedge vif.clk);
          if (vif.arvalid && vif.arready) got=1;
          @(negedge vif.clk);
        end
        vif.arvalid=0;
        if (!got) `uvm_fatal("AXI_TIMEOUT","AR not accepted")
        vif.rready=1; got=0;
        for (int n=0; n<2048 && !got; n++) begin
          @(posedge vif.clk);
          if (vif.rvalid && vif.rready) begin
            tr.resp=vif.rresp; tr.rdata=vif.rdata; got=1;
          end
          @(negedge vif.clk);
        end
        vif.rready=0;
        if (!got) `uvm_fatal("AXI_TIMEOUT","R response missing")
      end
      // Monitor sampled the response on the preceding posedge.
      seq_item_port.item_done();
    end
  endtask
endclass

class g6_axi_monitor extends uvm_monitor;
  `uvm_component_utils(g6_axi_monitor)
  virtual g6_axi_if vif;
  uvm_analysis_port #(g6_axi_item) observed;
  function new(string name, uvm_component parent);
    super.new(name,parent); observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual g6_axi_if)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing AXI interface")
  endfunction
  task run_phase(uvm_phase phase);
    bit have_aw=0, have_w=0, have_ar=0;
    logic [31:0] aw, wd, ar;
    logic [3:0] ws;
    g6_axi_item tr;
    forever begin
      @(posedge vif.clk);
      if (vif.rst) begin have_aw=0; have_w=0; have_ar=0; end
      else begin
        if (vif.awvalid && vif.awready) begin
          if(have_aw) `uvm_error("MON","Unexpected second outstanding AW")
          aw=vif.awaddr; have_aw=1;
        end
        if (vif.wvalid && vif.wready) begin
          if(have_w) `uvm_error("MON","Unexpected second outstanding W")
          wd=vif.wdata; ws=vif.wstrb; have_w=1;
        end
        if (vif.arvalid && vif.arready) begin
          if(have_ar) `uvm_error("MON","Unexpected second outstanding AR")
          ar=vif.araddr; have_ar=1;
        end
        if (vif.bvalid && vif.bready) begin
          if (!(have_aw && have_w)) `uvm_error("MON","B without AW and W")
          else begin
            tr=g6_axi_item::type_id::create("observed_write");
            tr.wr=1; tr.addr=aw; tr.data=wd; tr.strb=ws; tr.resp=vif.bresp;
            observed.write(tr);
          end
          have_aw=0; have_w=0;
        end
        if (vif.rvalid && vif.rready) begin
          if(!have_ar) `uvm_error("MON","R without AR")
          else begin
            tr=g6_axi_item::type_id::create("observed_read");
            tr.wr=0; tr.addr=ar; tr.rdata=vif.rdata; tr.resp=vif.rresp;
            observed.write(tr);
          end
          have_ar=0;
        end
      end
    end
  endtask
endclass

class g6_axi_agent extends uvm_agent;
  `uvm_component_utils(g6_axi_agent)
  uvm_sequencer #(g6_axi_item) seqr;
  g6_axi_driver drv;
  g6_axi_monitor mon;
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seqr=uvm_sequencer#(g6_axi_item)::type_id::create("seqr",this);
    drv=g6_axi_driver::type_id::create("drv",this);
    mon=g6_axi_monitor::type_id::create("mon",this);
  endfunction
  function void connect_phase(uvm_phase phase);
    drv.seq_item_port.connect(seqr.seq_item_export);
  endfunction
endclass
