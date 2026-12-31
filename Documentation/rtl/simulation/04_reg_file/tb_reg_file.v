`timescale 1ns/1ps
// Verilog-2001. One transaction per 10 ns cycle, four port checks per cycle.
module tb_reg_file;
    reg clk, rst, rf_en;
    reg [4:0] rs1, rs2, rd;
    reg [31:0] wdata;
    wire [31:0] rdata1, rdata2;
    reg [31:0] model [0:31];
    reg [31:0] expected1, expected2;
    reg [31:0] ctrl, data;
    integer i, j, seed, fd, cycles, checks, errors, bad_cycles;
    integer last_cycles, last_bad;
    localparam RANDOM_CYCLES = 10000;
    localparam TARGET = 7*32 + 2*1024 + 1 + RANDOM_CYCLES;

    reg_file dut (.clk(clk), .rst(rst), .rf_en(rf_en), .rs1(rs1),
                  .rs2(rs2), .rd(rd), .wdata(wdata),
                  .rdata1(rdata1), .rdata2(rdata2));
    always #5 clk = ~clk;

    task sample_ports;
        input after_edge;
        begin
            checks = checks + 2;
            if (rdata1 !== expected1) errors = errors + 1;
            if (rdata2 !== expected2) errors = errors + 1;
            if ((rdata1 !== expected1) || (rdata2 !== expected2)) begin
                if (errors <= 20)
                    $display("FAIL cycle=%0d post_edge=%b rs1=%d exp=%h got=%h rs2=%d exp=%h got=%h",
                        cycles,after_edge,rs1,expected1,rdata1,rs2,expected2,rdata2);
                if (errors <= 1000)
                    $fdisplay(fd,"FAIL cycle=%0d post_edge=%b rst=%b en=%b rd=%d data=%h rs1=%d exp=%h got=%h rs2=%d exp=%h got=%h",
                        cycles,after_edge,rst,rf_en,rd,wdata,rs1,expected1,rdata1,rs2,expected2,rdata2);
            end
        end
    endtask

    task transact;
        input reset_in, enable_in;
        input [4:0] dest;
        input [31:0] value;
        input [4:0] src1, src2;
        integer k, before_errors;
        begin
            @(negedge clk);
            cycles = cycles + 1;
            before_errors = errors;
            rst = reset_in; rf_en = enable_in; rd = dest;
            wdata = value; rs1 = src1; rs2 = src2;
            expected1 = model[src1]; expected2 = model[src2];
            #2;
            sample_ports(1'b0); // Old contents, even with reset asserted.
            @(posedge clk);
            if (reset_in) begin
                for (k=0; k<32; k=k+1) model[k] = 0;
            end else if (enable_in && dest != 0) model[dest] = value;
            expected1 = model[src1]; expected2 = model[src2];
            #1; // Wait for nonblocking writes and asynchronous reads.
            sample_ports(1'b1);
            if (errors != before_errors) bad_cycles = bad_cycles + 1;
        end
    endtask

    task report;
        input [8*35-1:0] label_text;
        begin
            $display("%s cycles=%0d failed=%0d",label_text,cycles-last_cycles,bad_cycles-last_bad);
            $fdisplay(fd,"%s cycles=%0d failed=%0d",label_text,cycles-last_cycles,bad_cycles-last_bad);
            last_cycles=cycles; last_bad=bad_cycles;
        end
    endtask

    task scan_all;
        integer s;
        begin
            for (s=0; s<32; s=s+1)
                transact(0,0,0,0,s[4:0],~s[4:0]);
        end
    endtask

    initial begin
        clk=0; rst=1; rf_en=0; rs1=0; rs2=0; rd=0; wdata=0;
        expected1=0; expected2=0;
        cycles=0; checks=0; errors=0; bad_cycles=0; last_cycles=0; last_bad=0;
        seed=20261231;
        fd=$fopen("reg_file_result.txt","w");
        if (fd==0) begin
            $display("ERROR: Cannot open reg_file_result.txt");
            $finish;
        end
        // First rising edge initializes the DUT before any read is scored.
        @(posedge clk);
        for (i=0; i<32; i=i+1) model[i]=0;
        scan_all;
        report("Initial reset readback");

        // Both ports observe old data before the edge and new data after it.
        for (i=0; i<32; i=i+1)
            transact(0,1,i[4:0],32'hA5000000+i,i[4:0],i[4:0]);
        report("Write timing and x0 protection");
        for (i=0; i<32; i=i+1)
            for (j=0; j<32; j=j+1)
                transact(0,0,0,0,i[4:0],j[4:0]);
        report("All 1024 read address pairs");
        for (i=0; i<32; i=i+1)
            transact(0,0,i[4:0],32'hFFFFFFFF,i[4:0],i[4:0]);
        report("Disabled writes");
        for (i=0; i<32; i=i+1)
            for (j=0; j<32; j=j+1)
                transact(0,1,i[4:0],32'd1 << j,i[4:0],i[4:0]);
        report("Walking one at every address");
        for (i=0; i<32; i=i+1)
            transact(0,1,i[4:0],32'hFFFFFFFF-i,i[4:0],~i[4:0]);
        report("Overwrite with distinct data");
        scan_all;
        report("Data retention");
        transact(1,1,5'd7,32'hDEADBEEF,5'd7,5'd31);
        report("Synchronous reset beats write");
        scan_all;
        report("All registers after reset");

        for (i=0; i<RANDOM_CYCLES; i=i+1) begin
            ctrl=$random(seed); data=$random(seed);
            transact(ctrl[25:16]==10'd0,ctrl[15],ctrl[4:0],data,ctrl[9:5],ctrl[14:10]);
        end
        report("Random traffic");
        scan_all;
        report("Final readback");
        $display("CYCLES=%0d FAILED_CYCLES=%0d CHECKS=%0d PASSED=%0d FAILED=%0d",
                 cycles,bad_cycles,checks,checks-errors,errors);
        $fdisplay(fd,"CYCLES=%0d FAILED_CYCLES=%0d CHECKS=%0d PASSED=%0d FAILED=%0d",
                 cycles,bad_cycles,checks,checks-errors,errors);
        if (errors>1000) $fdisplay(fd,"Mismatch details truncated after 1000 port failures.");
        if (cycles==TARGET && checks==4*TARGET && errors==0) begin
            $display("FINAL RESULT : PASS");
            $fdisplay(fd,"FINAL RESULT : PASS");
        end else begin
            $display("FINAL RESULT : FAIL");
            $fdisplay(fd,"FINAL RESULT : FAIL");
        end
        $fclose(fd);
        $finish;
    end
endmodule
