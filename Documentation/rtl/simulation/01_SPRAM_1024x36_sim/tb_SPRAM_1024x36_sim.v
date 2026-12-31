`timescale 1ns/1fs

module tb_SPRAM_1024x36_sim;

    reg         CE;
    reg  [ 9:0] A;
    reg         WEB;
    reg         OEB;
    reg         CSB;
    reg  [35:0] I;
    wire [35:0] O;

    integer pass_cnt;
    integer fail_cnt;
    integer k;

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
    always #10 CE = ~CE; // 50 MHz (20 ns period)

    task write_word;
        input [ 9:0] addr;
        input [35:0] data;
        begin
            @(negedge CE);
            A   = addr;
            I   = data;
            CSB = 1'b0;
            WEB = 1'b0;
            OEB = 1'b0;
            @(posedge CE);
            @(negedge CE);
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
            @(negedge CE);
            CSB = 1'b1;
            if (O === exp_data) begin
                $display("[PASS] %0s | addr=0x%03h data=0x%09h", label, addr, O);
                pass_cnt = pass_cnt + 1;
            end else begin
                $display("[FAIL] %0s | addr=0x%03h exp=0x%09h got=0x%09h", label, addr, exp_data, O);
                fail_cnt = fail_cnt + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_SPRAM_1024x36_sim.vcd");
        $dumpvars(0, tb_SPRAM_1024x36_sim);

        pass_cnt = 0;
        fail_cnt = 0;
        A   = 10'd0;
        WEB = 1'b1;
        OEB = 1'b0;
        CSB = 1'b1;
        I   = 36'd0;

        $display("============================================================");
        $display(" TB: SPRAM_1024x36_sim (Behavioral 1024x36 SRAM Model)");
        $display("============================================================");

        // 1. Boundary address write/read including upper 4 parity/extra bits
        write_word(10'd0,    36'hA_1234_5678);
        write_word(10'd1,    36'h5_DEAD_BEEF);
        write_word(10'd512,  36'hF_55AA_AA55);
        write_word(10'd1023, 36'h9_CAFE_BABE);

        read_and_check(10'd0,    36'hA_1234_5678, "ADDR_0");
        read_and_check(10'd1,    36'h5_DEAD_BEEF, "ADDR_1");
        read_and_check(10'd512,  36'hF_55AA_AA55, "ADDR_512");
        read_and_check(10'd1023, 36'h9_CAFE_BABE, "ADDR_1023");

        // 2. CSB=1 write inhibit check
        @(negedge CE);
        A   = 10'd0;
        I   = 36'h0_0000_0000;
        CSB = 1'b1;
        WEB = 1'b0;
        @(posedge CE);
        @(negedge CE);
        WEB = 1'b1;
        read_and_check(10'd0, 36'hA_1234_5678, "CSB_INHIBIT");

        // 3. OEB=1 read hold check (sim model holds previous O when OEB=1)
        @(negedge CE);
        A   = 10'd1;
        CSB = 1'b0;
        WEB = 1'b1;
        OEB = 1'b1;
        @(posedge CE);
        @(negedge CE);
        CSB = 1'b1;
        OEB = 1'b0;
        if (O === 36'hA_1234_5678) begin
            $display("[PASS] OEB_HOLD | O held previous value 0x%09h", O);
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] OEB_HOLD | exp=0x%09h got=0x%09h", 36'hA_1234_5678, O);
            fail_cnt = fail_cnt + 1;
        end

        // 4. Walking pattern across 32 addresses
        for (k = 0; k < 32; k = k + 1) begin
            write_word(k[9:0], {k[3:0], 32'h1111_0000 + k});
        end
        for (k = 0; k < 32; k = k + 1) begin
            read_and_check(k[9:0], {k[3:0], 32'h1111_0000 + k}, "WALK_PATTERN");
        end

        $display("------------------------------------------------------------");
        $display("SUMMARY tb_SPRAM_1024x36_sim: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");
        if (fail_cnt != 0) $fatal(1, "tb_SPRAM_1024x36_sim FAILED");
        $finish;
    end
endmodule
