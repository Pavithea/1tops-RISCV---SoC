`timescale 1ns/1ps
// Verilog-2001 unit test. Drive coherent fields from a single instruction.
// The reference describes this project's control interface, including mux
// selections on rejected encodings. It does not model downstream CSR state.
module tb_controller;
    reg [31:0] inst;
    reg br_taken;
    wire [6:0] opcode, funct7;
    wire [2:0] funct3;
    wire [11:0] funct12;
    wire [4:0] rs1, rd;
    assign {funct12,rs1,funct3,rd,opcode}=inst;
    assign funct7=inst[31:25];
    wire [3:0] aluop;
    wire rf_en, sel_a, sel_b, rd_en, wr_en, br_take;
    wire [1:0] wb_sel;
    wire [2:0] mem_acc_mode, br_type;
    wire csr_rd, csr_wr, is_mret, is_ecall, is_ebreak, illegal_inst;
    controller dut (
        .opcode(opcode), .funct3(funct3), .funct7(funct7), .funct12(funct12),
        .rs1(rs1), .rd(rd), .br_taken(br_taken), .aluop(aluop), .rf_en(rf_en),
        .sel_a(sel_a), .sel_b(sel_b), .rd_en(rd_en), .wr_en(wr_en),
        .wb_sel(wb_sel), .mem_acc_mode(mem_acc_mode), .br_type(br_type),
        .br_take(br_take), .csr_rd(csr_rd), .csr_wr(csr_wr), .is_mret(is_mret),
        .is_ecall(is_ecall), .is_ebreak(is_ebreak), .illegal_inst(illegal_inst)
    );

    // Packed control bits: 23:20 ALU, 19 RF, 18:17 A/B, 16:15 load/store,
    // 14:13 WB, 12:10 memory mode, 9:7 branch type, 6 take, 5:4 CSR R/W,
    // 3:0 MRET/ECALL/EBREAK/illegal.
    wire [23:0] actual;
    reg [23:0] expected;
    wire mismatch;
    assign actual={aluop,rf_en,sel_a,sel_b,rd_en,wr_en,wb_sel,mem_acc_mode,
                   br_type,br_take,csr_rd,csr_wr,is_mret,is_ecall,is_ebreak,illegal_inst};
    assign mismatch=(actual !== expected);
    integer i,j,k,t,fd,seed,total,errors,prev_total,prev_errors,illegal_count;
    reg [31:0] noise;
    localparam TARGET=20+128*8*128*2+4096+8*32*32+10000;

    function [23:0] predict;
        input [31:0] w;
        input taken;
        reg [6:0] op, hi;
        reg [2:0] f, mode, branch;
        reg [3:0] alu;
        reg [1:0] wb;
        reg rf,a,b,load,store,jump,cr,cw,ret,ec,eb,bad;
        reg [31:0] alu_table;
        reg [23:0] load_table;
        begin
            op=w[6:0]; hi=w[31:25]; f=w[14:12];
            alu=0; rf=0; a=1; b=0; load=0; store=0; wb=1;
            mode=7; branch=3; jump=0; cr=0; cw=0; ret=0; ec=0; eb=0; bad=0;
            // Index by funct3, least significant entry first.
            alu_table=32'h98654320;
            load_table={3'd7,3'd7,3'd4,3'd3,3'd7,3'd2,3'd1,3'd0};
            case (op)
                7'h33,7'h13: begin
                    b=(op==7'h13);
                    alu=alu_table[4*f +: 4];
                    if (!b || f==1 || f==5) begin
                        if (hi==7'h20 && (f==5 || (!b && f==0)))
                            alu=alu+4'd1;
                        else if (hi!=0) begin bad=1; alu=0; end
                    end
                    rf=!bad;
                end
                7'h03: begin
                    b=1; wb=2; mode=load_table[3*f +: 3];
                    bad=(mode==7); load=!bad; rf=!bad;
                end
                7'h23: begin
                    b=1; bad=(f>2); store=!bad;
                    if (store) mode=f;
                end
                7'h63: begin
                    a=0; b=1; branch=f; bad=(f[2:1]==2'b01);
                    jump=taken && !bad;
                end
                7'h37,7'h17: begin
                    a=0; b=1; rf=1;
                    if (op==7'h37) alu=10;
                end
                7'h6f,7'h67: begin
                    a=(op==7'h67); b=1; wb=0;
                    bad=a && (f!=0); jump=!bad; rf=!bad;
                end
                7'h0f: bad=(f!=0); // FENCE is a NOP; FENCE.I unsupported.
                7'h73: begin
                    if (f==0) begin
                        ec=(w==32'h00000073); eb=(w==32'h00100073);
                        ret=(w==32'h30200073);
                        bad=!(ec || eb || ret || (w==32'h10500073));
                    end else if (f==4) bad=1;
                    else begin
                        rf=1; wb=3; cw=1;
                        // CSRRW[I] with rd=x0 skips the read. csr_reg handles
                        // zero-source write suppression for CSRRS/RC variants.
                        cr=(f[1:0]!=1 || w[11:7]!=0);
                    end
                end
                default: bad=1;
            endcase
            predict={alu,rf,a,b,load,store,wb,mode,branch,jump,cr,cw,ret,ec,eb,bad};
        end
    endfunction

    task check;
        input [31:0] word;
        input taken;
        begin
            inst=word; br_taken=taken; expected=predict(word,taken);
            #10;
            total=total+1;
            if (expected[0]) illegal_count=illegal_count+1;
            if (mismatch !== 1'b0) begin
                errors=errors+1;
                if (errors<=20)
                    $display("FAIL inst=%h taken=%b expected=%h actual=%h",inst,br_taken,expected,actual);
                if (errors<=1000)
                    $fdisplay(fd,"FAIL test=%0d inst=%h taken=%b expected=%h actual=%h xor=%h",
                              total,inst,br_taken,expected,actual,expected^actual);
            end
        end
    endtask

    task report;
        input [8*36-1:0] title;
        begin
            $display("%s tests=%0d failed=%0d",title,total-prev_total,errors-prev_errors);
            $fdisplay(fd,"%s tests=%0d failed=%0d",title,total-prev_total,errors-prev_errors);
            prev_total=total; prev_errors=errors;
        end
    endtask

    initial begin
        fd=$fopen("controller_result.txt","w");
        if (fd==0) begin
            $display("ERROR: Cannot create controller_result.txt");
            $finish;
        end
        total=0; errors=0; prev_total=0; prev_errors=0; illegal_count=0; seed=20261231;
        // SimVision: 0-100 ns datapath, 100-200 ns system and illegal cases.
        check(32'h003100b3,0); // ADD
        check(32'h403100b3,0); // SUB
        check(32'hfff20193,0); // ADDI
        check(32'h00412083,0); // LW
        check(32'h00532423,0); // SW
        check(32'h00208463,0); // BEQ not taken
        check(32'h00208463,1); // BEQ taken
        check(32'h010000ef,0); // JAL
        check(32'h000100e7,0); // JALR
        check(32'habcde3b7,0); // LUI
        check(32'h30011073,0); // CSRRW rd=x0
        check(32'h300020f3,0); // CSRRS rs1=x0
        check(32'h00000073,0); // ECALL
        check(32'h00100073,0); // EBREAK
        check(32'h30200073,0); // MRET
        check(32'h10500073,0); // WFI
        check(32'h0000000f,0); // FENCE
        check(32'h0000100f,0); // unsupported FENCE.I
        check(32'h00002063,1); // reserved branch
        check(32'hffffffff,1); // unknown opcode
        report("Directed examples");

        for (i=0;i<128;i=i+1)
            for (j=0;j<8;j=j+1)
                for (k=0;k<128;k=k+1) begin
                    noise=$random(seed);
                    for (t=0;t<2;t=t+1)
                        check({k[6:0],noise[24:15],j[2:0],noise[11:7],i[6:0]},t[0]);
                end
        report("Opcode/funct3/funct7/both outcomes");

        for (i=0;i<4096;i=i+1)
            check({i[11:0],5'd0,3'd0,5'd0,7'h73},0);
        report("SYSTEM funct12 with rs1=rd=0");
        for (i=0;i<8;i=i+1)
            for (j=0;j<32;j=j+1)
                for (k=0;k<32;k=k+1)
                    check({(i==0 ? 12'h302 : 12'h300),j[4:0],i[2:0],k[4:0],7'h73},1);
        report("SYSTEM funct3/rs1/rd combinations");
        repeat (10000) begin
            noise=$random(seed);
            check($random(seed),noise[0]);
        end
        report("Random instructions");
        if (errors>1000) $fdisplay(fd,"Only first 1000 mismatches listed.");
        $display("Expected illegal encodings tested=%0d",illegal_count);
        $fdisplay(fd,"Expected illegal encodings tested=%0d",illegal_count);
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
