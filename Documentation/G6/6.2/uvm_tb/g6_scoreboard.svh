// Independent expected queue and monitor-based register access ledger.
class g6_expected extends uvm_object;
  `uvm_object_utils(g6_expected)
  bit wr, range_check;
  logic [31:0] addr, value, mask, upper;
  logic [3:0] strb;
  logic [1:0] resp;
  string label;
  function new(string name="g6_expected"); super.new(name); endfunction
endclass

class g6_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(g6_scoreboard)
  uvm_analysis_imp #(g6_axi_item,g6_scoreboard) actual;
  g6_expected q[$];
  string names[bit[31:0]];
  bit reads[bit[31:0]], writes[bit[31:0]];
  int total=0, passed=0, failed=0;
  bit complete;
  function new(string name, uvm_component parent);
    super.new(name,parent); actual=new("actual",this);
  endfunction
  function void add_reg(bit[31:0] a, string n);
    names[a]=n; reads[a]=0; writes[a]=0;
  endfunction
  function void configure(bit gpio_only);
    add_reg(32'h10001000,"GPIO GPIO_OUT");
    add_reg(32'h10001004,"GPIO GPIO_OE");
    add_reg(32'h10001008,"GPIO GPIO_IN");
    add_reg(32'h1000100c,"GPIO DEBUG_OUT");
    add_reg(32'h10001010,"GPIO IRQ_ENABLE");
    add_reg(32'h10001014,"GPIO IRQ_STATUS");
    add_reg(32'h10001018,"GPIO IRQ_RISE_ENABLE");
    add_reg(32'h1000101c,"GPIO IRQ_FALL_ENABLE");
    if(gpio_only) return;
    add_reg(32'h10000000,"TIMER CTRL");
    add_reg(32'h10000004,"TIMER COUNT");
    add_reg(32'h10000008,"TIMER COMPARE");
    add_reg(32'h1000000c,"TIMER STATUS");
    add_reg(32'h10002000,"SPI CTRL");
    add_reg(32'h10002004,"SPI STATUS");
    add_reg(32'h10002008,"SPI TX");
    add_reg(32'h1000200c,"SPI RX");
    add_reg(32'h10002010,"SPI CLKDIV");
    add_reg(32'h10003000,"UART0 RBR/THR/DLL");
    add_reg(32'h10003004,"UART0 IER/DLM");
    add_reg(32'h10003008,"UART0 IIR/FCR");
    add_reg(32'h1000300c,"UART0 LCR");
    add_reg(32'h10003010,"UART0 MCR");
    add_reg(32'h10003014,"UART0 LSR");
    add_reg(32'h10003018,"UART0 MSR");
    add_reg(32'h1000301c,"UART0 SCR");
    add_reg(32'h10004000,"UART1 RBR/THR/DLL");
    add_reg(32'h10004004,"UART1 IER/DLM");
    add_reg(32'h10004008,"UART1 IIR/FCR");
    add_reg(32'h1000400c,"UART1 LCR");
    add_reg(32'h10004010,"UART1 MCR");
    add_reg(32'h10004014,"UART1 LSR");
    add_reg(32'h10004018,"UART1 MSR");
    add_reg(32'h1000401c,"UART1 SCR");
    add_reg(32'h10005000,"CLINT MSIP");
    add_reg(32'h10005008,"CLINT MTIMECMP_LO");
    add_reg(32'h1000500c,"CLINT MTIMECMP_HI");
    add_reg(32'h10005010,"CLINT MTIME_LO");
    add_reg(32'h10005014,"CLINT MTIME_HI");
    add_reg(32'h10005018,"CLINT MTIME_FREQ");
    add_reg(32'h10006000,"PLIC PRIORITY0 (reserved)");
    add_reg(32'h10006004,"PLIC PRIORITY1");
    add_reg(32'h10006008,"PLIC PRIORITY2");
    add_reg(32'h1000600c,"PLIC PRIORITY3");
    add_reg(32'h10006010,"PLIC PRIORITY4");
    add_reg(32'h10006014,"PLIC PRIORITY5");
    add_reg(32'h10007000,"PLIC PENDING");
    add_reg(32'h10008000,"PLIC ENABLE");
    add_reg(32'h10206000,"PLIC THRESHOLD");
    add_reg(32'h10206004,"PLIC CLAIM/COMPLETE");
  endfunction
  function void enqueue_expected(g6_expected e); q.push_back(e); endfunction
  function void write(g6_axi_item tr);
    g6_expected e;
    bit ok;
    total++;
    if(q.size()==0) begin
      failed++; `uvm_error("G6_SCB","Unexpected observed transaction") return;
    end
    e=q.pop_front();
    ok=(e.wr==tr.wr && e.addr===tr.addr && e.resp===tr.resp);
    if(tr.wr) ok &= (e.value===tr.data && e.strb===tr.strb);
    else if(e.range_check)
      ok &= (!$isunknown(tr.rdata) && tr.rdata>=e.value && tr.rdata<=e.upper);
    else ok &= ((tr.rdata & e.mask) === (e.value & e.mask));
    if(ok) begin
      passed++;
      if(names.exists(tr.addr)) begin
        if(tr.wr) writes[tr.addr]=1; else reads[tr.addr]=1;
      end
      `uvm_info("G6_PASS",$sformatf("%s addr=%08h %s data=%08h resp=%b",
        e.label,tr.addr,tr.wr?"WRITE":"READ",tr.wr?tr.data:tr.rdata,tr.resp),UVM_LOW)
    end else begin
      failed++;
      `uvm_error("G6_FAIL",$sformatf("%s expected addr=%08h wr=%0d data=%08h mask=%08h upper=%08h resp=%b strb=%h; observed addr=%08h wr=%0d data=%08h resp=%b strb=%h",
        e.label,e.addr,e.wr,e.value,e.mask,e.upper,e.resp,e.strb,tr.addr,tr.wr,tr.wr?tr.data:tr.rdata,tr.resp,tr.strb))
    end
  endfunction
  function void check_phase(uvm_phase phase);
    int both=0;
    super.check_phase(phase);
    if(q.size()!=0) `uvm_error("G6_SCB",$sformatf("%0d expected transactions not observed",q.size()))
    foreach(names[a]) begin
      if(reads[a] && writes[a]) both++;
      else `uvm_error("G6_UNCOVERED",$sformatf("%s %08h R=%0d W=%0d",names[a],a,reads[a],writes[a]))
    end
    if(!complete) `uvm_error("G6_SCB","Sequence did not complete")
    `uvm_info("G6_COUNT",$sformatf("Checked bus operations=%0d pass=%0d fail=%0d; both read/write addresses=%0d/%0d",total,passed,failed,both,names.num()),UVM_NONE)
  endfunction
  function void report_phase(uvm_phase phase);
    int fd, nr=0, nw=0, nb=0;
    super.report_phase(phase);
    fd=$fopen("coverage/g6_register_access.csv","w");
    if(!fd) `uvm_error("G6_IO","Cannot open coverage/g6_register_access.csv")
    else $fdisplay(fd,"address,register,checked_read,checked_write_attempt");
    foreach(names[a]) begin
      nr+=int'(reads[a]); nw+=int'(writes[a]); nb+=int'(reads[a]&&writes[a]);
      if(fd) $fdisplay(fd,"%08h,%s,%0d,%0d",a,names[a],reads[a],writes[a]);
    end
    if(fd) $fclose(fd);
    `uvm_info("G6_COVERAGE",$sformatf("Read=%0d/%0d Write attempts=%0d/%0d Both=%0d/%0d; see coverage/g6_register_access.csv",nr,names.num(),nw,names.num(),nb,names.num()),UVM_NONE)
  endfunction
endclass

class g6_env extends uvm_env;
  `uvm_component_utils(g6_env)
  g6_axi_agent agent;
  g6_scoreboard scb;
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent=g6_axi_agent::type_id::create("agent",this);
    scb=g6_scoreboard::type_id::create("scb",this);
  endfunction
  function void connect_phase(uvm_phase phase);
    agent.mon.observed.connect(scb.actual);
  endfunction
endclass
