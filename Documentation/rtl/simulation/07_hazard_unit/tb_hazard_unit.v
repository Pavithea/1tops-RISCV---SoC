`timescale 1ns/1ps
// Verilog-2001. One combinational vector every 10 ns, no clock or reset.
module tb_hazard_unit;
    reg [4:0] rs1_DE, rs2_DE, rd_MW, rd_DE;
    reg rf_en_MW, load_valid_WB, br_taken;
    reg [31:0] inst_IF;
    reg [1:0] wb_sel_DE;
    wire forward_a, forward_b, stall_IF, flush_DE;
    hazard_unit dut (
        .rs1_DE(rs1_DE), .rs2_DE(rs2_DE), .rd_MW(rd_MW),
        .rf_en_MW(rf_en_MW), .load_valid_WB(load_valid_WB),
        .forward_a(forward_a), .forward_b(forward_b),
        .inst_IF(inst_IF), .rd_DE(rd_DE), .wb_sel_DE(wb_sel_DE),
        .br_taken(br_taken), .stall_IF(stall_IF), .flush_DE(flush_DE)
    );
    wire [6:0] opcode_IF;
    wire [4:0] rs1_IF, rs2_IF;
    assign opcode_IF=inst_IF[6:0];
    assign rs1_IF=inst_IF[19:15];
    assign rs2_IF=inst_IF[24:20];
    // Both buses use {forward_a, forward_b, stall_IF, flush_DE}.
    wire [3:0] actual;
    reg [3:0] expected;
    wire mismatch;
    assign actual={forward_a,forward_b,stall_IF,flush_DE};
    assign mismatch=(actual !== expected);
    integer i,j,k,m,n,seed,fd,total,errors,prev_total,prev_errors;
    integer hits [0:15];
    reg [31:0] noise;
    reg [31:0] random_inst;
    reg [4:0] s1,s2;
    localparam TARGET=16+32*32*32*4+128*8*4*4*4+32*32*32+10000;

    // One-hot register sets, with x0 excluded from every dependency.
    function [31:0] regset;
        input [4:0] addr;
        begin regset=(32'd1 << addr) & 32'hfffffffe; end
    endfunction

    function [3:0] predict;
        input [31:0] word;
        reg [31:0] readers, writer, src_a, src_b;
        reg hazard;
        begin
            src_a=regset(word[19:15]);
            src_b=regset(word[24:20]);
            case (word[6:0])
                7'h33,7'h23,7'h63: readers=src_a | src_b;
                7'h03,7'h13,7'h67: readers=src_a;
                7'h73: readers=(!word[14] && (|word[13:12])) ? src_a : 0;
                default: readers=0;
            endcase
            writer=rf_en_MW ? regset(rd_MW) : 0;
            hazard=(wb_sel_DE==2) && (|(readers & regset(rd_DE)));
            predict={|(writer & regset(rs1_DE)), |(writer & regset(rs2_DE)),
                     hazard, (br_taken || hazard)};
        end
    endfunction

    task check;
        input [3:0] want;
        begin
            expected=want;
            #10;
            total=total+1;
            hits[want]=hits[want]+1;
            if (mismatch !== 1'b0) begin
                errors=errors+1;
                if (errors<=20)
                    $display("FAIL test=%0d inst=%h expected=%b actual=%b",total,inst_IF,expected,actual);
                if (errors<=1000)
                    $fdisplay(fd,"FAIL test=%0d inst=%h rs1_DE=%d rs2_DE=%d rd_MW=%d en=%b valid=%b rd_DE=%d wb=%b branch=%b exp=%b got=%b",
                        total,inst_IF,rs1_DE,rs2_DE,rd_MW,rf_en_MW,load_valid_WB,rd_DE,wb_sel_DE,br_taken,expected,actual);
            end
        end
    endtask

    task report;
        input [8*40-1:0] label_text;
        begin
            $display("%s tests=%0d failed=%0d",label_text,total-prev_total,errors-prev_errors);
            $fdisplay(fd,"%s tests=%0d failed=%0d",label_text,total-prev_total,errors-prev_errors);
            prev_total=total; prev_errors=errors;
        end
    endtask

    initial begin
        fd=$fopen("hazard_unit_result.txt","w");
        if (fd==0) begin
            $display("ERROR: Cannot open hazard_unit_result.txt");
            $finish;
        end
        total=0; errors=0; prev_total=0; prev_errors=0; seed=20261231;
        for (i=0;i<16;i=i+1) hits[i]=0;
        // 0-60 ns: literal expectations for forwarding and inhibition.
        rs1_DE=5; rs2_DE=6; rd_MW=7; rf_en_MW=1; load_valid_WB=0;
        rd_DE=5; wb_sel_DE=1; br_taken=0; inst_IF=32'h006280b3;
        check(4'b0000);                         // No match
        rd_MW=5; check(4'b1000);                // A only
        rd_MW=6; check(4'b0100);                // B only
        rs1_DE=6; check(4'b1100);               // Both
        rf_en_MW=0; check(4'b0000);             // Write disabled
        rf_en_MW=1; rd_MW=0; rs1_DE=0; rs2_DE=0; check(4'b0000);
        // 60-160 ns: load to x5, source filtering, branch and overlap.
        wb_sel_DE=2; check(4'b0011);             // ADD uses x5 as rs1
        inst_IF=32'h00532023; check(4'b0011);    // SW uses x5 as rs2
        inst_IF=32'h00530093; check(4'b0000);    // ADDI immediate 5
        inst_IF=32'h300290f3; check(4'b0011);    // CSRRW reads x5
        inst_IF=32'h3002d0f3; check(4'b0000);    // CSRRWI uses literal 5
        br_taken=1; check(4'b0001);              // Flush only
        inst_IF=32'h006280b3; check(4'b0011);    // Branch plus load-use
        rd_MW=6; rs1_DE=6; rs2_DE=6; check(4'b1111);
        load_valid_WB=1; check(4'b1111);         // Only valid changes
        rd_DE=0; inst_IF=32'h00000033; br_taken=0; check(4'b1100);
        report("Directed waveform examples");

        // Every source/destination triple and both values of each enable.
        wb_sel_DE=1; rd_DE=0; inst_IF=0; br_taken=0;
        for (i=0;i<32;i=i+1)
            for (j=0;j<32;j=j+1)
                for (k=0;k<32;k=k+1)
                    for (m=0;m<4;m=m+1) begin
                        rs1_DE=i[4:0]; rs2_DE=j[4:0]; rd_MW=k[4:0];
                        rf_en_MW=m[1]; load_valid_WB=m[0];
                        check(predict(inst_IF));
                    end
        report("Forwarding and valid independence");

        // Cross every opcode and funct3 with four match patterns, all
        // writeback selectors, and both values of branch and load_valid.
        rd_DE=5; rf_en_MW=0;
        for (i=0;i<128;i=i+1)
            for (j=0;j<8;j=j+1)
                for (k=0;k<4;k=k+1)
                    for (m=0;m<4;m=m+1)
                        for (n=0;n<4;n=n+1) begin
                            s1=k[0] ? 5'd5 : 5'd6;
                            s2=k[1] ? 5'd5 : 5'd7;
                            inst_IF={7'd0,s2,s1,j[2:0],5'd5,i[6:0]};
                            wb_sel_DE=m[1:0]; br_taken=n[1]; load_valid_WB=n[0];
                            check(predict(inst_IF));
                        end
        report("IF source usage and stall/flush");

        wb_sel_DE=2; br_taken=0; load_valid_WB=0;
        for (i=0;i<32;i=i+1)
            for (j=0;j<32;j=j+1)
                for (k=0;k<32;k=k+1) begin
                    rd_DE=i[4:0];
                    inst_IF={7'd0,k[4:0],j[4:0],3'd0,5'd1,7'h33};
                    check(predict(inst_IF));
                end
        report("Load-use register triples including x0");

        repeat (10000) begin
            noise=$random(seed); random_inst=$random(seed);
            {rs1_DE,rs2_DE,rd_MW,rf_en_MW,load_valid_WB,rd_DE,wb_sel_DE,br_taken}=noise[24:0];
            inst_IF=random_inst;
            check(predict(inst_IF));
        end
        report("Random combinations");
        $fdisplay(fd,"Expected bins: forward_a forward_b stall_IF flush_DE");
        for (i=0;i<16;i=i+1)
            $fdisplay(fd,"%b count=%0d",i[3:0],hits[i]);
        if (errors>1000) $fdisplay(fd,"Only the first 1000 mismatches are listed.");
        $display("TOTAL=%0d PASSED=%0d FAILED=%0d",total,total-errors,errors);
        $fdisplay(fd,"TOTAL=%0d PASSED=%0d FAILED=%0d",total,total-errors,errors);
        if (total==TARGET && errors==0) begin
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
