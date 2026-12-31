`timescale 1ns/1ps
// Pure Verilog-2001. Check all eight branch types for each operand pair.
module tb_br_cond;
    reg [31:0] rdata1, rdata2;
    reg [2:0] br_type;
    wire br_taken;
    reg expected;
    br_cond dut (.rdata1(rdata1), .rdata2(rdata2),
                 .br_type(br_type), .br_taken(br_taken));

    parameter RANDOM_PAIRS = 10000;
    localparam PER_TYPE = 16*16 + 2*32 + 2*RANDOM_PAIRS;
    reg [31:0] values [0:15];
    reg [31:0] a, b;
    integer taken [0:7];
    integer skipped [0:7];
    integer failed [0:7];
    integer i, j, total, errors, seed, fd, complete;
    reg [8*8-1:0] names [0:7];

    task check_pair;
        input [31:0] x, y;
        reg [32:0] difference;
        reg equal, less_u, less_s;
        integer op;
        begin
            // The high bit of a widened subtraction indicates borrow.
            // With opposite signs, only the negative operand is smaller.
            difference = {1'b0,x} - {1'b0,y};
            equal = ~|difference;
            less_u = difference[32];
            less_s = (x[31] ^ y[31]) ? x[31] : less_u;
            rdata1 = x;
            rdata2 = y;
            for (op=0; op<8; op=op+1) begin
                br_type = op[2:0];
                case (op)
                    0: expected = equal;
                    1: expected = ~equal;
                    4: expected = less_s;
                    5: expected = ~less_s;
                    6: expected = less_u;
                    7: expected = ~less_u;
                    default: expected = 1'b0;
                endcase
                #10;
                total = total + 1;
                if (br_taken === 1'b1) taken[op] = taken[op] + 1;
                if (br_taken === 1'b0) skipped[op] = skipped[op] + 1;
                if (br_taken !== expected) begin
                    errors = errors + 1;
                    failed[op] = failed[op] + 1;
                    if (errors <= 20)
                        $display("FAIL op=%b x=%h y=%h expected=%b got=%b",
                                 br_type,x,y,expected,br_taken);
                    if (errors <= 1000)
                        $fdisplay(fd,"FAIL op=%b x=%h y=%h expected=%b got=%b",
                                  br_type,x,y,expected,br_taken);
                end
            end
        end
    endtask

    initial begin
        fd = $fopen("br_cond_result.txt","w");
        if (fd == 0) begin
            $display("ERROR: Cannot open br_cond_result.txt");
            $finish;
        end
        seed = 20261231;
        total = 0;
        errors = 0;
        complete = 1;
        names[0]="BEQ"; names[1]="BNE"; names[2]="Reserved"; names[3]="Reserved";
        names[4]="BLT"; names[5]="BGE"; names[6]="BLTU"; names[7]="BGEU";
        for (i=0; i<8; i=i+1) begin
            taken[i]=0; skipped[i]=0; failed[i]=0;
        end
        values[0]=32'h00000000;  values[1]=32'h00000001;
        values[2]=32'h00000002;  values[3]=32'h7ffffffe;
        values[4]=32'h7fffffff;  values[5]=32'h80000000;
        values[6]=32'h80000001;  values[7]=32'hfffffffe;
        values[8]=32'hffffffff;  values[9]=32'haaaaaaaa;
        values[10]=32'h55555555; values[11]=32'h0000ffff;
        values[12]=32'h00010000; values[13]=32'hffff0000;
        values[14]=32'h40000000; values[15]=32'hc0000000;
        for (i=0; i<16; i=i+1)
            for (j=0; j<16; j=j+1)
                check_pair(values[i],values[j]);

        // Each bit must independently affect equality and ordering.
        for (i=0; i<32; i=i+1) begin
            check_pair(32'd0,32'd1 << i);
            check_pair(32'd1 << i,32'd0);
        end
        // Force equality regularly because independent random words rarely match.
        for (i=0; i<RANDOM_PAIRS; i=i+1) begin
            a = $random(seed);
            b = $random(seed);
            check_pair(a,b);
            check_pair(a,a);
        end

        for (i=0; i<8; i=i+1) begin
            if (taken[i]+skipped[i] != PER_TYPE) complete=0;
            if (i==2 || i==3) begin
                if (taken[i]!=0) complete=0;
            end else if (taken[i]==0 || skipped[i]==0) complete=0;
            $display("%b %s taken=%0d not_taken=%0d failed=%0d",
                     i[2:0],names[i],taken[i],skipped[i],failed[i]);
            $fdisplay(fd,"%b %s taken=%0d not_taken=%0d failed=%0d",
                      i[2:0],names[i],taken[i],skipped[i],failed[i]);
        end
        if (errors>1000) $fdisplay(fd,"Only the first 1000 mismatches are shown.");
        $display("TOTAL=%0d PASSED=%0d FAILED=%0d",total,total-errors,errors);
        $fdisplay(fd,"TOTAL=%0d PASSED=%0d FAILED=%0d",total,total-errors,errors);
        if (errors==0 && total==8*PER_TYPE && complete==1) begin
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
