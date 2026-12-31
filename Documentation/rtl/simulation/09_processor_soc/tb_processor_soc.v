`timescale 1ns/1ps
// Verilog-2001 processor-level directed tests. The memory ports use
// registered completion pulses. No firmware files or DUT edits required.
module tb_processor_soc;
    reg clk,rst,timer_irq,software_irq,external_irq;
    wire imem_req,dmem_req,dmem_wr;
    wire [31:0] imem_addr,dmem_addr,dmem_wdata;
    wire [2:0] dmem_acc_mode;
    reg imem_ready,imem_error,dmem_ready,dmem_error;
    reg [31:0] imem_rdata,imem_resp_addr,dmem_rdata;
    wire [31:0] pc_debug,inst_debug,rf_wdata,mem_addr,mem_wdata,mem_rdata,epc_debug;
    wire [4:0] rf_waddr;
    wire rf_we,mem_we,mem_re,br_taken_dbg,trap_taken,timer_irq_dbg,illegal_inst_dbg;
    processor_soc dut(
        .clk(clk),.rst(rst),.timer_irq(timer_irq),.software_irq(software_irq),
        .external_irq(external_irq),.imem_req(imem_req),.imem_addr(imem_addr),
        .imem_ready(imem_ready),.imem_rdata(imem_rdata),.imem_resp_addr(imem_resp_addr),
        .imem_error(imem_error),.dmem_req(dmem_req),.dmem_wr(dmem_wr),
        .dmem_addr(dmem_addr),.dmem_acc_mode(dmem_acc_mode),.dmem_wdata(dmem_wdata),
        .dmem_ready(dmem_ready),.dmem_rdata(dmem_rdata),.dmem_error(dmem_error),
        .pc_debug(pc_debug),.inst_debug(inst_debug),.rf_we(rf_we),
        .rf_waddr(rf_waddr),.rf_wdata(rf_wdata),.mem_we(mem_we),.mem_re(mem_re),
        .mem_addr(mem_addr),.mem_wdata(mem_wdata),.mem_rdata(mem_rdata),
        .br_taken_dbg(br_taken_dbg),.trap_taken(trap_taken),.epc_debug(epc_debug),
        .timer_irq_dbg(timer_irq_dbg),.illegal_inst_dbg(illegal_inst_dbg));

    localparam NOP=32'h00000013;
    reg [31:0] rom [0:127];
    reg [31:0] base,stored,cause,detail;
    reg [31:0] want_data [0:31];
    reg [4:0] want_rd [0:31];
    integer scenario,i,fd,errors,old_errors,passed,cycles,transactions;
    integer planned,observed,redirects,branches;
    reg done,irq_sent;
    wire [31:0] offset;
    assign offset=imem_addr-base;
    always #5 clk=~clk;

    // Match imem_resp_addr to the request even across redirects.
    always @(posedge clk) begin
        imem_ready<=0; imem_error<=0; dmem_ready<=0; dmem_error<=0;
        if (rst) begin
            imem_rdata<=NOP; imem_resp_addr<=0; dmem_rdata<=0; stored<=0;
        end else begin
            if (imem_req && !imem_ready) begin
                imem_ready<=1; imem_resp_addr<=imem_addr;
                imem_rdata<=(offset<512) ? rom[offset[8:2]] : NOP;
                imem_error<=(scenario==9 && offset==16);
            end
            if (dmem_req && !dmem_ready) begin
                dmem_ready<=1; dmem_rdata<=stored;
                dmem_error<=(scenario==7 || scenario==8);
            end
            if (dmem_req && dmem_ready && dmem_wr && !dmem_error)
                stored<=dmem_wdata;
        end
    end

    task fail;
        input [8*48-1:0] reason;
        begin
            errors=errors+1;
            if (errors<=50) begin
                $display("FAIL case=%0d cycle=%0d pc=%h inst=%h %s",scenario,cycles,pc_debug,inst_debug,reason);
                $fdisplay(fd,"FAIL case=%0d cycle=%0d pc=%h inst=%h %s",scenario,cycles,pc_debug,inst_debug,reason);
            end
        end
    endtask
    task expect_write;
        input [4:0] dest;
        input [31:0] value;
        begin
            want_rd[planned]=dest; want_data[planned]=value; planned=planned+1;
        end
    endtask
    task prepare;
        begin
            for(i=0;i<128;i=i+1) rom[i]=NOP;
            planned=0; cause=0; detail=0;
            // AUIPC and ADDI compute the aligned handler at reset PC+256.
            rom[0]=32'h00000a17; expect_write(20,base);
            rom[1]=32'h100a0a13; expect_write(20,base+256);
            rom[2]=32'h305a1073; // csrw mtvec,x20
            if (scenario==0) begin
                rom[4]=32'h00700093; expect_write(1,7);
                rom[5]=32'h00508113; expect_write(2,12);
                rom[6]=32'h002081b3; expect_write(3,19);
                rom[7]=32'h40118233; expect_write(4,12);
                rom[8]=32'h10402023; // sw x4,256(x0)
                rom[10]=32'h10002283; expect_write(5,12);
                rom[11]=32'h00128313; expect_write(6,13);
                rom[12]=32'h00630463; // beq x6,x6,+8
                rom[13]=32'hbad00f93; // wrong path
                rom[14]=32'h00631463; // bne x6,x6,+8 (not taken)
                rom[15]=32'h008003ef; expect_write(7,base+64);
                rom[16]=32'hbad00f93;
                rom[17]=32'h34031073; // csrw mscratch,x6
                rom[19]=32'h34002473; expect_write(8,13);
                rom[20]=32'hf5da0567; // jalr x10,-163(x20): clear bit zero, target base+92
                expect_write(10,base+84);
                rom[21]=32'hbad00f93;
                rom[22]=32'hbad00f93;
                rom[23]=32'h00100493; expect_write(9,1);
            end else begin
                case (scenario)
                    1: begin rom[4]=32'h00000073; cause=11; end // ECALL
                    2: begin rom[4]=32'h00100073; cause=3; end // EBREAK
                    3: begin rom[4]=32'hffffffff; cause=2; detail=rom[4]; end
                    4: begin rom[4]=32'hfff020f3; cause=2; detail=rom[4]; end
                    5: begin rom[4]=32'h00202083; cause=4; detail=2; end
                    6: begin rom[4]=32'h00002123; cause=6; detail=2; end
                    7: begin rom[4]=32'h10002083; cause=5; detail=256; end
                    8: begin rom[4]=32'h10002023; cause=7; detail=256; end
                    9: begin rom[4]=32'h00100093; cause=1; detail=base+16; end
                    10: begin rom[4]=32'hf1101073; cause=2; detail=rom[4]; end
                    default: begin
                        rom[4]=32'hfff00093; expect_write(1,32'hffffffff);
                        rom[5]=32'h30409073; // enable all interrupt sources
                        rom[6]=32'h30046073; // csrsi mstatus,8
                        rom[8]=32'h00100293; expect_write(5,1);
                        case (scenario)
                            11: cause=32'h80000007;
                            12: cause=32'h80000003;
                            13: cause=32'h8000000b;
                        endcase
                    end
                endcase
                rom[64]=32'h34202573; expect_write(10,cause); // mcause
                rom[65]=32'h343025f3; expect_write(11,detail); // mtval
                if (scenario<=10) begin
                    rom[66]=32'h34102673; expect_write(12,base+16);
                    rom[67]=32'h00460613; expect_write(12,base+20);
                    rom[68]=32'h34161073; // skip faulting instruction
                    rom[70]=32'h30200073; // MRET
                    rom[5]=32'h00100493; expect_write(9,1);
                end else begin
                    rom[66]=32'h00100493; expect_write(9,1);
                end
            end
        end
    endtask

    // Sample at the active edge before the DUT's nonblocking updates.
    task monitor;
        begin
            if ((^{rf_we,trap_taken,dmem_req,br_taken_dbg})===1'bx)
                fail("Unknown control output");
            if (br_taken_dbg) branches=branches+1;
            if (trap_taken) begin
                redirects=redirects+1;
                if (redirects==1 && epc_debug!==base+256) fail("Wrong trap vector");
                if (redirects==2 && epc_debug!==base+20) fail("Wrong MRET PC");
            end
            if (dmem_req) begin
                if (dmem_addr!==256 || dmem_acc_mode!==3'd2) fail("Wrong data address or mode");
                if (scenario!=0 && scenario!=7 && scenario!=8) fail("Unexpected data request");
                if (dmem_ready) begin
                    transactions=transactions+1;
                    if (dmem_wr!==((scenario==0 && transactions==1)||scenario==8))
                        fail("Wrong data direction");
                    if (scenario==0 && dmem_wr && dmem_wdata!==12) fail("Wrong store value");
                end
            end
            if (rf_we) begin
                if (observed>=planned) fail("Unexpected extra register write");
                else if (rf_waddr!==want_rd[observed] || rf_wdata!==want_data[observed]) begin
                    fail("Register write mismatch");
                    $fdisplay(fd,"Expected x%0d=%h got x%0d=%h",want_rd[observed],want_data[observed],rf_waddr,rf_wdata);
                end
                observed=observed+1;
                if (rf_waddr==9) done=1;
            end
        end
    endtask

    initial begin
        clk=0; rst=1; errors=0; passed=0; base=0;
        timer_irq=0; software_irq=0; external_irq=0;
        fd=$fopen("processor_soc_result.txt","w");
        if (fd==0) begin $display("Cannot open results"); $finish; end
        for(scenario=0;scenario<14;scenario=scenario+1) begin
            rst=1; timer_irq=0; software_irq=0; external_irq=0;
            repeat(4) @(negedge clk);
            base=imem_addr; cycles=0; observed=0; old_errors=errors;
            done=0; irq_sent=0; transactions=0; redirects=0; branches=0;
            if ((^base)===1'bx || base[1:0]!==0) fail("Invalid reset PC");
            prepare;
            rst=0;
            while (!done && cycles<300) begin
                @(posedge clk); cycles=cycles+1; monitor;
                @(negedge clk);
                if (scenario>=11 && observed>=4 && !irq_sent) begin
                    irq_sent=1; timer_irq=(scenario==11);
                    software_irq=(scenario==12); external_irq=(scenario==13);
                end else begin timer_irq=0; software_irq=0; external_irq=0; end
            end
            if (!done) fail("Timeout waiting for x9 completion");
            if (observed!=planned) fail("Incorrect register write count");
            if (redirects!=(scenario==0 ? 0 : (scenario<=10 ? 2 : 1))) fail("Wrong redirect count");
            if (transactions!=(scenario==0 ? 2 : ((scenario==7||scenario==8) ? 1 : 0))) fail("Wrong transaction count");
            if (scenario==0 && branches!=3) fail("Wrong taken branch/jump count");
            if (errors==old_errors) passed=passed+1;
            $display("Case %0d cycles=%0d writes=%0d redirects=%0d errors=%0d",scenario,cycles,observed,redirects,errors-old_errors);
            $fdisplay(fd,"Case %0d cycles=%0d writes=%0d redirects=%0d errors=%0d",scenario,cycles,observed,redirects,errors-old_errors);
        end
        $display("TOTAL=14 PASSED=%0d FAILED=%0d",passed,14-passed);
        $fdisplay(fd,"TOTAL=14 PASSED=%0d FAILED=%0d",passed,14-passed);
        if (passed==14 && errors==0) begin
            $display("FINAL RESULT : PASS"); $fdisplay(fd,"FINAL RESULT : PASS");
        end else begin
            $display("FINAL RESULT : FAIL"); $fdisplay(fd,"FINAL RESULT : FAIL");
        end
        $fclose(fd); $finish;
    end
endmodule
