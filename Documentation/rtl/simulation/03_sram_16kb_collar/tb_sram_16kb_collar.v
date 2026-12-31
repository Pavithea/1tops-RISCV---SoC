`timescale 1ns/1fs

module tb_sram_16kb_collar;

    reg         clk;
    reg  [ 9:0] mem_addr;
    reg  [ 1:0] mem_bank;
    reg  [35:0] mem_wdata;
    reg         mem_csb;
    reg         mem_web;
    wire [35:0] mem_rdata;

    integer pass_cnt;
    integer fail_cnt;
    integer b;

    sram_16kb_collar dut (
        .clk       (clk),
        .mem_addr  (mem_addr),
        .mem_bank  (mem_bank),
        .mem_wdata (mem_wdata),
        .mem_csb   (mem_csb),
        .mem_web   (mem_web),
        .mem_rdata (mem_rdata)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    task collar_write;
        input [ 1:0] bank;
        input [ 9:0] addr;
        input [35:0] data;
        begin
            @(negedge clk);
            mem_bank  = bank;
            mem_addr  = addr;
            mem_wdata = data;
            mem_csb   = 1'b0;
            mem_web   = 1'b0;
            @(posedge clk);
            @(negedge clk);
            mem_csb   = 1'b1;
            mem_web   = 1'b1;
        end
    endtask

    task collar_read_check;
        input [ 1:0] bank;
        input [ 9:0] addr;
        input [35:0] exp_data;
        input [8*32-1:0] label;
        begin
            @(negedge clk);
            mem_bank = bank;
            mem_addr = addr;
            mem_csb  = 1'b0;
            mem_web  = 1'b1;
            @(posedge clk);
            @(negedge clk); // keep mem_bank steady while sampling mem_rdata
            if (mem_rdata === exp_data) begin
                $display("[PASS] %0s | bank=%0d addr=0x%03h data=0x%09h", label, bank, addr, mem_rdata);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | bank=%0d addr=0x%03h exp=0x%09h got=0x%09h", label, bank, addr, exp_data, mem_rdata);
                fail_cnt = fail_cnt + 1;
            end
            mem_csb = 1'b1;
        end
    endtask

    initial begin
        $dumpfile("tb_sram_16kb_collar.vcd");
        $dumpvars(0, tb_sram_16kb_collar);

        pass_cnt  = 0;
        fail_cnt  = 0;
        mem_addr  = 10'd0;
        mem_bank  = 2'd0;
        mem_wdata = 36'd0;
        mem_csb   = 1'b1;
        mem_web   = 1'b1;

        $display("============================================================");
        $display(" TB: sram_16kb_collar (4 x SPRAM_1024x36 = 16 KiB)");
        $display("============================================================");

        // 1. Write distinct patterns to same offset across all 4 banks (bank isolation)
        for (b = 0; b < 4; b = b + 1) begin
            collar_write(b[1:0], 10'd0,    {b[3:0], 32'hB000_0000 | (b << 16)});
            collar_write(b[1:0], 10'd511,  {b[3:0], 32'hC000_0511 | (b << 16)});
            collar_write(b[1:0], 10'd1023, {b[3:0], 32'hD000_1023 | (b << 16)});
        end

        for (b = 0; b < 4; b = b + 1) begin
            collar_read_check(b[1:0], 10'd0,    {b[3:0], 32'hB000_0000 | (b << 16)}, "BANK_BASE");
            collar_read_check(b[1:0], 10'd511,  {b[3:0], 32'hC000_0511 | (b << 16)}, "BANK_MID");
            collar_read_check(b[1:0], 10'd1023, {b[3:0], 32'hD000_1023 | (b << 16)}, "BANK_TOP");
        end

        // 2. Verify mem_csb=1 blocks writes to all banks
        @(negedge clk);
        mem_bank  = 2'd2;
        mem_addr  = 10'd0;
        mem_wdata = 36'hF_FFFF_FFFF;
        mem_csb   = 1'b1;
        mem_web   = 1'b0;
        @(posedge clk);
        @(negedge clk);
        mem_web   = 1'b1;
        collar_read_check(2'd2, 10'd0, {4'd2, 32'hB002_0000}, "CSB_BLOCK");

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_sram_16kb_collar: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_sram_16kb_collar FAILED");
        $finish;
    end
endmodule
