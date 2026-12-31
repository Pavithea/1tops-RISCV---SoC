`timescale 1ns/1ps
// Verilog-2001. The DUT extracts six raw fields for every 32-bit word.
module tb_inst_dec;
    reg [31:0] inst;
    wire [4:0] rs1, rs2, rd;
    wire [6:0] opcode, funct7;
    wire [2:0] funct3;
    reg [4:0] exp_rs1, exp_rs2, exp_rd;
    reg [6:0] exp_opcode, exp_funct7;
    reg [2:0] exp_funct3;
    wire [31:0] reconstructed;
    wire mismatch;
    integer i, j, k, seed, fd, total, errors, prev_total, prev_errors;
    reg [31:0] noise;
    localparam TARGET = 6 + 2 + 64 + 128*8*128 + 32*32*32 + 10000;

    inst_dec dut (.inst(inst), .rs1(rs1), .rs2(rs2), .rd(rd),
                  .opcode(opcode), .funct3(funct3), .funct7(funct7));
    assign reconstructed = {funct7,rs2,rs1,funct3,rd,opcode};
    assign mismatch = (reconstructed !== inst);

    // Drive a word constructed from known fields. Compare after settling.
    task check_fields;
        input [6:0] f7;
        input [4:0] s2, s1;
        input [2:0] f3;
        input [4:0] dest;
        input [6:0] op;
        begin
            exp_funct7=f7; exp_rs2=s2; exp_rs1=s1;
            exp_funct3=f3; exp_rd=dest; exp_opcode=op;
            inst={f7,s2,s1,f3,dest,op};
            #10;
            total=total+1;
            if (mismatch !== 1'b0) begin
                errors=errors+1;
                if (errors<=20)
                    $display("FAIL test=%0d inst=%h reconstructed=%h",total,inst,reconstructed);
                if (errors<=1000)
                    $fdisplay(fd,"FAIL test=%0d inst=%h expected/actual op=%h/%h rd=%d/%d f3=%h/%h rs1=%d/%d rs2=%d/%d f7=%h/%h",
                        total,inst,op,opcode,dest,rd,f3,funct3,s1,rs1,s2,rs2,f7,funct7);
            end
        end
    endtask

    task check_word;
        input [31:0] word;
        begin
            check_fields(word[31:25],word[24:20],word[19:15],
                         word[14:12],word[11:7],word[6:0]);
        end
    endtask

    task report;
        input [8*32-1:0] group_name;
        begin
            $display("%s tests=%0d failed=%0d",group_name,total-prev_total,errors-prev_errors);
            $fdisplay(fd,"%s tests=%0d failed=%0d",group_name,total-prev_total,errors-prev_errors);
            prev_total=total; prev_errors=errors;
        end
    endtask

    initial begin
        total=0; errors=0; prev_total=0; prev_errors=0; seed=20261231;
        fd=$fopen("inst_dec_result.txt","w");
        if (fd==0) begin
            $display("ERROR: Cannot create inst_dec_result.txt");
            $finish;
        end
        // First 60 ns: R, I, S, B, U, J. Some fields contain immediate bits.
        check_word(32'h003100B3); // ADD x1,x2,x3
        check_word(32'hFFF20193); // ADDI x3,x4,-1
        check_word(32'h00532423); // SW x5,8(x6)
        check_word(32'h00208463); // BEQ x1,x2,+8
        check_word(32'hABCDE3B7); // LUI x7,0xABCDE
        check_word(32'h010000EF); // JAL x1,+16
        report("Six instruction formats");
        check_word(32'h00000000);
        check_word(32'hFFFFFFFF);
        for (i=0;i<32;i=i+1) begin
            check_word(32'd1 << i);
            check_word(~(32'd1 << i));
        end
        report("Boundaries and walking bits");

        // Reserved encodings also produce raw fields in this RTL.
        for (i=0;i<128;i=i+1)
            for (j=0;j<8;j=j+1)
                for (k=0;k<128;k=k+1) begin
                    noise=$random(seed);
                    check_fields(k[6:0],noise[14:10],noise[9:5],j[2:0],noise[4:0],i[6:0]);
                end
        report("All opcode/funct3/funct7 tuples");
        for (i=0;i<32;i=i+1)
            for (j=0;j<32;j=j+1)
                for (k=0;k<32;k=k+1)
                    check_fields(7'h00,j[4:0],i[4:0],3'h0,k[4:0],7'h33);
        report("All rs1/rs2/rd tuples");
        repeat (10000) check_word($random(seed));
        report("Random instruction words");

        if (errors>1000) $fdisplay(fd,"Only first 1000 mismatches listed.");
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
