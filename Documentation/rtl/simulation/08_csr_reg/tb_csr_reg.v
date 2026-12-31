`timescale 1ns/1ps
// Verilog-2001 CSR unit verification. Drive at falling edge, sample the
// old CSR and interrupt decision before commit, then check redirect and
// read back using a fresh read strobe after nonblocking updates settle.
module tb_csr_reg;
    reg clk,rst,csr_rd,csr_wr,is_mret,exception;
    reg timer_irq_pending,software_irq_pending,external_irq_pending;
    reg [31:0] addr,wdata,pc,exception_cause,exception_value,inst;
    wire [31:0] rdata,epc;
    wire epc_taken,irq_taken,timer_irq_taken,software_irq_taken,external_irq_taken;
    csr_reg dut(.clk(clk),.rst(rst),.addr(addr),.wdata(wdata),.pc(pc),
        .timer_irq_pending(timer_irq_pending),.software_irq_pending(software_irq_pending),
        .external_irq_pending(external_irq_pending),.exception(exception),
        .exception_cause(exception_cause),.exception_value(exception_value),
        .csr_rd(csr_rd),.csr_wr(csr_wr),.is_mret(is_mret),.inst(inst),
        .rdata(rdata),.epc(epc),.epc_taken(epc_taken),.irq_taken(irq_taken),
        .timer_irq_taken(timer_irq_taken),.software_irq_taken(software_irq_taken),
        .external_irq_taken(external_irq_taken));

    localparam STATUS=12'h300, IE=12'h304, TVEC=12'h305, SCR=12'h340,
               EPC=12'h341, CAUSE=12'h342, TVAL=12'h343, IP=12'h344;
    reg [11:0] addresses [0:15];
    reg [31:0] model [0:4095];
    wire [11:0] csr_addr;
    wire [2:0] funct3;
    wire [2:0] irq_sources;
    assign csr_addr=inst[31:20];
    assign funct3=inst[14:12];
    assign irq_sources={external_irq_taken,software_irq_taken,timer_irq_taken};
    reg [31:0] expected_rdata,expected_epc;
    reg expected_epc_taken;
    reg [2:0] expected_irq;
    reg mismatch;
    integer fd,i,j,k,seed,cycles,errors,last_cycles,last_errors;
    reg [31:0] noise,payload;
    always #5 clk=~clk;

    // Vectors are ordered external, software, timer.
    function [31:0] irq_bits;
        input [2:0] lines;
        begin
            irq_bits=0;
            irq_bits[11]=lines[2]; irq_bits[3]=lines[1]; irq_bits[7]=lines[0];
        end
    endfunction

    task clear_state;
        begin
            model[STATUS]=32'h1800; model[IE]=0; model[TVEC]=0;
            model[SCR]=0; model[EPC]=0; model[CAUSE]=0; model[TVAL]=0;
        end
    endtask

    task update_csr;
        input [11:0] a;
        input [2:0] op;
        input [4:0] src;
        reg [31:0] operand,value;
        begin
            operand=op[2] ? {27'd0,src} : wdata;
            value=model[a];
            case (op[1:0])
                1: value=operand;
                2: if (src!=0) value=value | operand;
                3: if (src!=0) value=value & ~operand;
                default: value=model[a];
            endcase
            case (a)
                STATUS: model[a]=32'h1800 | (value & 32'h88);
                IE: model[a]=value & 32'h888;
                TVEC,EPC: model[a]={value[31:2],2'b00};
                SCR,CAUSE,TVAL: model[a]=value;
                default: ; // Hardwired, live and unmapped addresses.
            endcase
        end
    endtask

    // ctl = {reset, exception, mret}. rw = {read, write}.
    task step;
        input [11:0] a;
        input [2:0] op;
        input [4:0] src;
        input [31:0] data;
        input [1:0] rw;
        input [2:0] pending,ctl;
        reg [2:0] active;
        reg [31:0] old_status,old_vector,old_epc,irq_code,old_data,sampled_data;
        reg [3:0] sampled_irq;
        begin
            @(negedge clk);
            cycles=cycles+1; mismatch=0;
            pc=32'h1000+cycles*4;
            exception_cause=cycles & 32'hf;
            exception_value=32'hbad00000 ^ pc;
            inst={a,src,op,5'd1,7'h73};
            if (ctl[0] && !rw[0]) inst=32'h30200073;
            addr={20'd0,a}; wdata=data;
            {rst,exception,is_mret}=ctl;
            {external_irq_pending,software_irq_pending,timer_irq_pending}=pending;
            csr_rd=0; csr_wr=rw[0];
            old_status=model[STATUS]; old_vector=model[TVEC]; old_epc=model[EPC];
            model[IP]=irq_bits(pending);
            active=pending & {model[IE][11],model[IE][3],model[IE][7]};
            expected_irq=0; irq_code=0;
            if (old_status[3] && !exception) begin
                if (active[0]) begin expected_irq=1; irq_code=7; end
                if (active[1]) begin expected_irq=2; irq_code=3; end
                if (active[2]) begin expected_irq=4; irq_code=11; end
            end
            #1;
            csr_rd=rw[1];
            old_data=csr_rd ? model[a] : 0;
            expected_rdata=old_data;
            #2;
            sampled_data=rdata; sampled_irq={irq_taken,irq_sources};
            if (sampled_data!==old_data || sampled_irq!=={(|expected_irq),expected_irq})
                mismatch=1;
            @(posedge clk);
            expected_epc=pc; expected_epc_taken=0;
            if (rst) begin
                clear_state;
                expected_epc=0;
            end else begin
                if (csr_wr) update_csr(a,op,src);
                if (exception || (|expected_irq)) begin
                    model[EPC]=pc;
                    model[CAUSE]=exception ? exception_cause : (32'h80000000 | irq_code);
                    model[TVAL]=exception ? exception_value : 0;
                    model[STATUS]=old_status[3] ? 32'h1880 : 32'h1800;
                    expected_epc=old_vector; expected_epc_taken=1;
                end else if (is_mret) begin
                    // This machine-only RTL keeps MPP=11 on return.
                    model[STATUS]=old_status[7] ? 32'h1888 : 32'h1880;
                    expected_epc=old_epc; expected_epc_taken=1;
                end
            end
            #1;
            if ({epc_taken,epc}!=={expected_epc_taken,expected_epc}) mismatch=1;
            csr_rd=0; expected_rdata=0;
            #1;
            if (rdata!==0) mismatch=1;
            // After a real MRET, inspect the requested CSR in a separate
            // combinational read phase before the next clock.
            inst={a,5'd0,3'b010,5'd1,7'h73}; csr_wr=0;
            csr_rd=1; expected_rdata=model[a];
            #1;
            if (rdata!==expected_rdata) mismatch=1;
            if (mismatch) begin
                errors=errors+1;
                if (errors<=15)
                    $display("FAIL cycle=%0d csr=%h op=%b old=%h/%h new=%h/%h",cycles,a,op,sampled_data,old_data,rdata,expected_rdata);
                if (errors<=1000)
                    $fdisplay(fd,"FAIL cycle=%0d csr=%h op=%b src=%d data=%h rw=%b pending=%b ctl=%b actual/expected old=%h/%h new=%h/%h irq=%b/%b redirect=%b/%b epc=%h/%h",
                         cycles,a,op,src,data,rw,pending,ctl,sampled_data,old_data,rdata,expected_rdata,
                         sampled_irq,{(|expected_irq),expected_irq},epc_taken,expected_epc_taken,epc,expected_epc);
            end
        end
    endtask

    task read_csr;
        input [11:0] a;
        begin step(a,2,0,0,2'b10,0,0); end
    endtask
    task write_csr;
        input [11:0] a;
        input [31:0] data;
        begin step(a,1,1,data,2'b11,0,0); end
    endtask
    task trap_readback;
        begin
            read_csr(EPC); read_csr(CAUSE); read_csr(TVAL); read_csr(STATUS);
        end
    endtask
    task report;
        input [8*36-1:0] name;
        begin
            $display("%s cycles=%0d failed=%0d",name,cycles-last_cycles,errors-last_errors);
            $fdisplay(fd,"%s cycles=%0d failed=%0d",name,cycles-last_cycles,errors-last_errors);
            last_cycles=cycles; last_errors=errors;
        end
    endtask

    initial begin
        clk=0; rst=1; addr=0; pc=0; inst=0; wdata=0; csr_rd=0; csr_wr=0;
        exception=0; exception_cause=0; exception_value=0; is_mret=0;
        timer_irq_pending=0; software_irq_pending=0; external_irq_pending=0;
        expected_epc=0; expected_epc_taken=0; expected_irq=0; expected_rdata=0;
        cycles=0; errors=0; last_cycles=0; last_errors=0; mismatch=0; seed=20261231;
        fd=$fopen("csr_reg_result.txt","w");
        if (fd==0) begin $display("ERROR: Cannot create results"); $finish; end
        addresses[0]=STATUS; addresses[1]=12'h301; addresses[2]=IE;
        addresses[3]=TVEC; addresses[4]=12'h310; addresses[5]=SCR;
        addresses[6]=EPC; addresses[7]=CAUSE; addresses[8]=TVAL; addresses[9]=IP;
        for (i=0;i<5;i=i+1) addresses[10+i]=12'hf11+i[11:0];
        addresses[15]=12'hfff;
        for (i=0;i<4096;i=i+1) model[i]=0;
        clear_state;
        // First edge resets the DUT. 10-100 ns: CSR operations on mscratch.
        read_csr(STATUS);
        write_csr(SCR,32'h12340005);
        step(SCR,2,1,32'ha,3,0,0);
        step(SCR,3,1,32'h3,3,0,0);
        step(SCR,5,5,32'hffffffff,3,0,0);
        step(SCR,6,10,0,3,0,0);
        step(SCR,7,3,0,3,0,0);
        step(SCR,2,0,32'hffffffff,3,0,0);
        step(SCR,3,0,32'hffffffff,3,0,0);
        // 100-260 ns: simultaneous IRQs, MRET, exception over IRQ.
        write_csr(TVEC,32'h203); write_csr(IE,32'h888); write_csr(STATUS,8);
        step(IP,2,0,0,2,7,0);
        trap_readback;
        step(STATUS,0,0,0,0,0,1);
        step(IP,2,0,0,2,7,2);
        trap_readback;
        step(STATUS,0,0,0,0,0,1);
        step(STATUS,1,1,32'hffffffff,3,7,7);
        report("Directed CSR, trap and reset");
        for (i=0;i<15;i=i+1) read_csr(addresses[i]);
        for (i=0;i<4096;i=i+1) read_csr(i[11:0]);
        report("Reset and complete address read scan");
        for (i=0;i<16;i=i+1)
            for (j=0;j<8;j=j+1)
                for (k=0;k<32;k=k+1) begin
                    payload=$random(seed);
                    step(addresses[i],j[2:0],k[4:0],payload,3,0,0);
                end
        report("CSR operations and source fields");
        for (i=0;i<2;i=i+1)
            for (j=0;j<8;j=j+1)
                for (k=0;k<8;k=k+1) begin
                    write_csr(IE,irq_bits(j[2:0]));
                    write_csr(STATUS,i==1 ? 32'd8 : 32'd0);
                    step(IP,2,0,0,2,k[2:0],0);
                    trap_readback;
                end
        report("Global enable x masks x pending");
        for (i=0;i<8;i=i+1) begin
            write_csr(IE,32'h888); write_csr(STATUS,8);
            step(IP,2,0,0,0,7,i[2:0]); // No CSR read during MRET. Read back after commit.
            trap_readback;
        end
        report("Reset/exception/IRQ/MRET conflicts");
        repeat (10000) begin
            noise=$random(seed); payload=$random(seed);
            step(addresses[noise[3:0]],noise[6:4],noise[11:7],payload,noise[13:12],0,0);
        end
        for (i=0;i<15;i=i+1) read_csr(addresses[i]);
        report("Random accesses and retention");
        $display("TOTAL=%0d PASSED=%0d FAILED=%0d",cycles,cycles-errors,errors);
        $fdisplay(fd,"TOTAL=%0d PASSED=%0d FAILED=%0d",cycles,cycles-errors,errors);
        if (cycles==25+4111+4096+896+56+10015 && errors==0) begin
            $display("FINAL RESULT : PASS"); $fdisplay(fd,"FINAL RESULT : PASS");
        end else begin
            $display("FINAL RESULT : FAIL"); $fdisplay(fd,"FINAL RESULT : FAIL");
        end
        $fclose(fd); $finish;
    end
endmodule
