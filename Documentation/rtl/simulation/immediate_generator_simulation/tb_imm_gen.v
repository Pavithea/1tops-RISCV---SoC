`timescale 1ns/1ps
// Verilog-2001. Encode known immediates, then compare the DUT with
// the original value. Randomize register fields to check isolation.
module tb_imm_gen;
    reg [31:0] inst;
    wire [31:0] imm_val;
    reg [31:0] expected, noise;
    integer n, f, op, k, seed, fd;
    integer total, failures, start_total, start_fail;
    localparam TEST_COUNT = 3198720;

    imm_gen dut (.inst(inst), .imm_val(imm_val));

    task check;
        input [31:0] word;
        input [31:0] want;
        begin
            inst = word;
            expected = want;
            #10;
            total = total + 1;
            if (imm_val !== expected) begin
                failures = failures + 1;
                if (failures <= 30)
                    $display("FAIL inst=%h expected=%h actual=%h", inst, expected, imm_val);
                if (failures <= 1000)
                    $fdisplay(fd,"FAIL inst=%h expected=%h actual=%h", inst, expected, imm_val);
            end
        end
    endtask

    task report;
        input [8*24-1:0] label_text;
        begin
            $display("%s | tests=%0d failed=%0d", label_text, total-start_total, failures-start_fail);
            $fdisplay(fd,"%s | tests=%0d failed=%0d", label_text, total-start_total, failures-start_fail);
            start_total = total;
            start_fail = failures;
        end
    endtask

    initial begin
        total = 0;
        failures = 0;
        start_total = 0;
        start_fail = 0;
        seed = 20261231;
        fd = $fopen("imm_gen_result.txt","w");
        if (fd == 0) begin
            $display("ERROR: cannot open imm_gen_result.txt");
            $finish;
        end
        // OP-IMM: all funct3 values, including SLTIU. For shifts the
        // RTL ignores bits 31:25, even for reserved encodings.
        for (f=0; f<8; f=f+1) begin
            for (n=-2048; n<2048; n=n+1) begin
                noise = $random(seed);
                check({n[11:0],noise[19:15],f[2:0],noise[11:7],7'h13},
                      (f==1 || f==5) ? (n & 31) : n);
            end
            case (f)
                0: report("ADDI");
                1: report("SLLI field");
                2: report("SLTI");
                3: report("SLTIU");
                4: report("XORI");
                5: report("SRLI/SRAI field");
                6: report("ORI");
                7: report("ANDI");
            endcase
        end
        for (n=-2048; n<2048; n=n+1) begin
            noise = $random(seed);
            check({n[11:0],noise[19:7],7'h03},n);
        end
        report("Load");
        for (n=-2048; n<2048; n=n+1) begin
            noise = $random(seed);
            check({n[11:0],noise[19:15],3'b000,noise[11:7],7'h67},n);
        end
        report("JALR");
        for (n=-2048; n<2048; n=n+1) begin
            noise = $random(seed);
            check({n[11:5],noise[24:12],n[4:0],7'h23},n);
        end
        report("Store");
        // Branch and jump displacements are measured in bytes.
        for (n=-4096; n<4096; n=n+2) begin
            noise = $random(seed);
            check({n[12],n[10:5],noise[24:12],n[4:1],n[11],7'h63},n);
        end
        report("Branch");
        for (n=-1048576; n<1048576; n=n+2) begin
            noise = $random(seed);
            check({n[20],n[10:1],n[11],n[19:12],noise[11:7],7'h6f},n);
        end
        report("JAL");
        for (n=0; n<1048576; n=n+1) begin
            noise = $random(seed);
            check({n[19:0],noise[11:7],7'h37},n << 12);
        end
        report("LUI");
        for (n=0; n<1048576; n=n+1) begin
            noise = $random(seed);
            check({n[19:0],noise[11:7],7'h17},n << 12);
        end
        report("AUIPC");
        // All other opcodes must produce zero for this module.
        for (op=0; op<128; op=op+1) begin
            case (op[6:0])
                7'h13,7'h03,7'h67,7'h23,7'h63,7'h6f,7'h37,7'h17: ;
                default: for (k=0; k<32; k=k+1) begin
                    noise = $random(seed);
                    check({noise[31:7],op[6:0]},32'd0);
                end
            endcase
        end
        report("Default opcode");
        $display("TOTAL=%0d PASSED=%0d FAILED=%0d",total,total-failures,failures);
        $fdisplay(fd,"TOTAL=%0d PASSED=%0d FAILED=%0d",total,total-failures,failures);
        if (failures > 1000) $fdisplay(fd,"Only the first 1000 mismatches are listed.");
        if (total == TEST_COUNT && failures == 0) begin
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
