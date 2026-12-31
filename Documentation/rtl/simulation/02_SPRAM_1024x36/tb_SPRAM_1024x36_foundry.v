`timescale 1ns/1fs

module tb_SPRAM_1024x36_foundry;

    reg         CE;
    reg  [ 9:0] A;
    reg         WEB;
    reg         OEB;
    reg         CSB;
    reg  [35:0] I;
    wire [35:0] O;

    integer pass_cnt;
    integer fail_cnt;

    SPRAM_1024x36 dut (
        .A   (A),
        .CE  (CE),
        .WEB (WEB),
        .OEB (OEB),
        .CSB (CSB),
        .I   (I),
        .O   (O)
    );

    initial CE = 1'b0;
    always #10 CE = ~CE; // 20 ns period (well above tCYC = 2.66 ns)

    task write_word;
        input [ 9:0] addr;
        input [35:0] data;
        begin
            @(negedge CE); // 10 ns setup margin before posedge CE
            A   = addr;
            I   = data;
            CSB = 1'b0;
            WEB = 1'b0;
            OEB = 1'b0;
            @(posedge CE);
            @(negedge CE); // 10 ns hold margin after posedge CE
            CSB = 1'b1;
            WEB = 1'b1;
        end
    endtask

    task read_and_check;
        input [ 9:0] addr;
        input [35:0] exp_data;
        input [8*32-1:0] label;
        begin
            @(negedge CE);
            A   = addr;
            CSB = 1'b0;
            WEB = 1'b1;
            OEB = 1'b0;
            @(posedge CE);
            @(negedge CE); // 10 ns > tACC (2.21 ns)
            if (O === exp_data) begin
                $display("[PASS] %0s | addr=0x%03h data=0x%09h", label, addr, O);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | addr=0x%03h exp=0x%09h got=0x%09h", label, addr, exp_data, O);
                fail_cnt = fail_cnt + 1;
            end
            CSB = 1'b1;
        end
    endtask

    initial begin
        $dumpfile("tb_SPRAM_1024x36_foundry.vcd");
        $dumpvars(0, tb_SPRAM_1024x36_foundry);

        pass_cnt = 0;
        fail_cnt = 0;
        A   = 10'd0;
        WEB = 1'b1;
        OEB = 1'b0;
        CSB = 1'b1;
        I   = 36'd0;

        // Let foundry internal startup settle across 2 clocks
        repeat (2) @(posedge CE);

        $display("============================================================");
        $display(" TB: SPRAM_1024x36 (Foundry Timing Model)");
        $display("============================================================");

        write_word(10'd0,    36'h3_A5A5_5A5A);
        write_word(10'd255,  36'hC_1122_3344);
        write_word(10'd1023, 36'h7_FEED_FACE);

        read_and_check(10'd0,    36'h3_A5A5_5A5A, "FOUNDRY_ADDR_0");
        read_and_check(10'd255,  36'hC_1122_3344, "FOUNDRY_ADDR_255");
        read_and_check(10'd1023, 36'h7_FEED_FACE, "FOUNDRY_ADDR_1023");

        // OEB=1 tri-state check (specific to foundry bufif1 model)
        @(negedge CE);
        OEB = 1'b1;
        #2;
        if (O === 36'bz) begin
            $display("[PASS] FOUNDRY_OEB_TRISTATE | O=36'bz when OEB=1");
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] FOUNDRY_OEB_TRISTATE | exp=36'bz got=%b", O);
            fail_cnt = fail_cnt + 1;
        end
        OEB = 1'b0;

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_SPRAM_1024x36_foundry: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_SPRAM_1024x36_foundry FAILED");
        $finish;
    end
endmodule
