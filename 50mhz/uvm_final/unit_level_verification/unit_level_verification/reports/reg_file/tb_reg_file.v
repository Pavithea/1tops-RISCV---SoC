`timescale 1ns/1fs

module tb_reg_file;

    reg         clk;
    reg         rst;
    reg         rf_en;
    reg  [4:0]  rs1;
    reg  [4:0]  rs2;
    reg  [4:0]  rd;
    reg  [31:0] wdata;

    wire [31:0] rdata1;
    wire [31:0] rdata2;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    integer reg_index;

    reg [31:0] reference_regs [0:31];

    reg         random_rst;
    reg         random_rf_en;
    reg  [4:0]  random_rs1;
    reg  [4:0]  random_rs2;
    reg  [4:0]  random_rd;
    reg  [31:0] random_wdata;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    reg_file dut (
        .clk    (clk),
        .rst    (rst),
        .rf_en  (rf_en),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .wdata  (wdata),
        .rdata1 (rdata1),
        .rdata2 (rdata2)
    );

    //------------------------------------------------------------
    // Clock: 10 ns period
    //------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    //------------------------------------------------------------
    // Clear reference model
    //------------------------------------------------------------
    task clear_reference_model;
        integer index;
        begin
            for (index = 0; index < 32; index = index + 1)
                reference_regs[index] = 32'h00000000;
        end
    endtask

    //------------------------------------------------------------
    // Compare both asynchronous read ports
    //------------------------------------------------------------
    task check_read_ports;
        input [4:0] test_rs1;
        input [4:0] test_rs2;
        input [8*48-1:0] test_name;

        reg [31:0] expected_rdata1;
        reg [31:0] expected_rdata2;

        begin
            @(negedge clk);

            rs1 = test_rs1;
            rs2 = test_rs2;

            #1;

            expected_rdata1 =
                (test_rs1 == 5'd0)
                ? 32'h00000000
                : reference_regs[test_rs1];

            expected_rdata2 =
                (test_rs2 == 5'd0)
                ? 32'h00000000
                : reference_regs[test_rs2];

            test_count = test_count + 1;

            if ((rdata1 === expected_rdata1) &&
                (rdata2 === expected_rdata2)) begin

                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-28s rs1=x%0d data1=%08h rs2=x%0d data2=%08h",
                        test_name,
                        test_rs1,
                        rdata1,
                        test_rs2,
                        rdata2
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s test=%0d",
                    test_name,
                    test_count
                );

                $display(
                    "       rs1=x%0d expected1=%08h actual1=%08h",
                    test_rs1,
                    expected_rdata1,
                    rdata1
                );

                $display(
                    "       rs2=x%0d expected2=%08h actual2=%08h",
                    test_rs2,
                    expected_rdata2,
                    rdata2
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Perform one synchronous write and check both read ports
    //------------------------------------------------------------
    task write_and_check;
        input [4:0]  test_rd;
        input [31:0] test_wdata;
        input [8*48-1:0] test_name;

        reg [31:0] expected_value;

        begin
            @(negedge clk);

            rst   = 1'b0;
            rf_en = 1'b1;
            rd    = test_rd;
            wdata = test_wdata;

            /*
             * Select the write destination on both asynchronous
             * read ports to check read-after-write behavior.
             */
            rs1 = test_rd;
            rs2 = test_rd;

            @(posedge clk);
            #1;

            if (test_rd != 5'd0)
                reference_regs[test_rd] = test_wdata;

            reference_regs[0] = 32'h00000000;

            expected_value =
                (test_rd == 5'd0)
                ? 32'h00000000
                : test_wdata;

            test_count = test_count + 1;

            if ((rdata1 === expected_value) &&
                (rdata2 === expected_value)) begin

                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-28s rd=x%0d wdata=%08h read1=%08h read2=%08h",
                        test_name,
                        test_rd,
                        test_wdata,
                        rdata1,
                        rdata2
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s test=%0d rd=x%0d wdata=%08h",
                    test_name,
                    test_count,
                    test_rd,
                    test_wdata
                );

                $display(
                    "       expected=%08h rdata1=%08h rdata2=%08h",
                    expected_value,
                    rdata1,
                    rdata2
                );
            end

            rf_en = 1'b0;
        end
    endtask

    //------------------------------------------------------------
    // Attempt a write while rf_en=0 and verify no update
    //------------------------------------------------------------
    task check_disabled_write;
        input [4:0]  test_rd;
        input [31:0] test_wdata;
        input [8*48-1:0] test_name;

        reg [31:0] previous_value;

        begin
            previous_value = reference_regs[test_rd];

            @(negedge clk);

            rst   = 1'b0;
            rf_en = 1'b0;
            rd    = test_rd;
            wdata = test_wdata;
            rs1   = test_rd;
            rs2   = test_rd;

            @(posedge clk);
            #1;

            test_count = test_count + 1;

            if ((rdata1 === previous_value) &&
                (rdata2 === previous_value)) begin

                pass_count = pass_count + 1;

                $display(
                    "[PASS] %-28s rd=x%0d retained=%08h",
                    test_name,
                    test_rd,
                    previous_value
                );
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] %-28s rd=x%0d expected_hold=%08h rdata1=%08h rdata2=%08h",
                    test_name,
                    test_rd,
                    previous_value,
                    rdata1,
                    rdata2
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Apply one random clocked transaction
    //------------------------------------------------------------
    task check_random_cycle;
        input        test_rst;
        input        test_rf_en;
        input [4:0]  test_rs1;
        input [4:0]  test_rs2;
        input [4:0]  test_rd;
        input [31:0] test_wdata;

        reg [31:0] expected_rdata1;
        reg [31:0] expected_rdata2;

        begin
            @(negedge clk);

            rst   = test_rst;
            rf_en = test_rf_en;
            rs1   = test_rs1;
            rs2   = test_rs2;
            rd    = test_rd;
            wdata = test_wdata;

            @(posedge clk);
            #1;

            if (test_rst) begin
                clear_reference_model;
            end
            else if (test_rf_en && (test_rd != 5'd0)) begin
                reference_regs[test_rd] = test_wdata;
            end

            reference_regs[0] = 32'h00000000;

            expected_rdata1 =
                (test_rs1 == 5'd0)
                ? 32'h00000000
                : reference_regs[test_rs1];

            expected_rdata2 =
                (test_rs2 == 5'd0)
                ? 32'h00000000
                : reference_regs[test_rs2];

            test_count = test_count + 1;

            if ((rdata1 === expected_rdata1) &&
                (rdata2 === expected_rdata2)) begin

                pass_count = pass_count + 1;
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "[FAIL] RANDOM test=%0d rst=%b rf_en=%b rd=x%0d wdata=%08h",
                    test_count,
                    test_rst,
                    test_rf_en,
                    test_rd,
                    test_wdata
                );

                $display(
                    "       rs1=x%0d expected1=%08h actual1=%08h",
                    test_rs1,
                    expected_rdata1,
                    rdata1
                );

                $display(
                    "       rs2=x%0d expected2=%08h actual2=%08h",
                    test_rs2,
                    expected_rdata2,
                    rdata2
                );
            end
        end
    endtask

    //------------------------------------------------------------
    // Main verification sequence
    //------------------------------------------------------------
    initial begin

        rst   = 1'b0;
        rf_en = 1'b0;
        rs1   = 5'd0;
        rs2   = 5'd0;
        rd    = 5'd0;
        wdata = 32'h00000000;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        /*
         * Directed count:
         * 32 reset-read checks
         * 31 register write/read checks
         * 1 write-x0 check
         * 1 disabled-write check
         * 1 independent dual-read check
         * 1 same-address dual-read check
         * 1 same-cycle write/read check
         * 2 back-to-back write checks
         * Total = 70
         */
        directed_count = 70;
        random_count   = 10000;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display(
                "Using command-line seed: %0d",
                initial_seed
            );
        else
            $display(
                "Using default seed: %0d",
                initial_seed
            );

        seed = initial_seed;

        clear_reference_model;

        $display("============================================================");
        $display(" RV32I REGISTER FILE UNIT VERIFICATION");
        $display("============================================================");
        $display("Registers  : x0-x31");
        $display("Read ports : 2 asynchronous");
        $display("Write port : 1 synchronous");
        $display("Reset      : synchronous active-high");
        $display("============================================================");

        //--------------------------------------------------------
        // Synchronous reset
        //--------------------------------------------------------
        @(negedge clk);

        rst   = 1'b1;
        rf_en = 1'b0;
        rd    = 5'd0;
        wdata = 32'hFFFFFFFF;

        @(posedge clk);
        #1;

        clear_reference_model;

        rst = 1'b0;

        //--------------------------------------------------------
        // Verify all register addresses read zero after reset
        // 32 directed checks
        //--------------------------------------------------------
        for (reg_index = 0;
             reg_index < 32;
             reg_index = reg_index + 1) begin

            check_read_ports(
                reg_index[4:0],
                reg_index[4:0],
                "RESET_READ_ZERO"
            );
        end

        //--------------------------------------------------------
        // Write and read every writable register x1-x31
        // 31 directed checks
        //--------------------------------------------------------
        for (reg_index = 1;
             reg_index < 32;
             reg_index = reg_index + 1) begin

            write_and_check(
                reg_index[4:0],
                32'hA5000000 + reg_index,
                "WRITE_READ_REGISTER"
            );
        end

        //--------------------------------------------------------
        // Writing x0 must have no architectural effect
        // Directed check 64
        //--------------------------------------------------------
        write_and_check(
            5'd0,
            32'hDEADBEEF,
            "WRITE_X0_IGNORED"
        );

        //--------------------------------------------------------
        // Disabled write must preserve the old value
        // Directed check 65
        //--------------------------------------------------------
        check_disabled_write(
            5'd5,
            32'hFFFFFFFF,
            "WRITE_DISABLED_HOLD"
        );

        //--------------------------------------------------------
        // Independent dual-read addresses
        // Directed check 66
        //--------------------------------------------------------
        check_read_ports(
            5'd10,
            5'd20,
            "INDEPENDENT_DUAL_READ"
        );

        //--------------------------------------------------------
        // Both ports reading the same address
        // Directed check 67
        //--------------------------------------------------------
        check_read_ports(
            5'd15,
            5'd15,
            "SAME_ADDRESS_DUAL_READ"
        );

        //--------------------------------------------------------
        // Explicit same-cycle write/read verification
        // Directed check 68
        //--------------------------------------------------------
        write_and_check(
            5'd7,
            32'h12345678,
            "SAME_CYCLE_WRITE_READ"
        );

        //--------------------------------------------------------
        // Back-to-back writes to different registers
        // Directed checks 69 and 70
        //--------------------------------------------------------
        write_and_check(
            5'd8,
            32'hCAFEBABE,
            "BACK_TO_BACK_WRITE_X8"
        );

        write_and_check(
            5'd9,
            32'hDEADC0DE,
            "BACK_TO_BACK_WRITE_X9"
        );

        //--------------------------------------------------------
        // Random transaction regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d random register-file cycles",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            random_rs1   = $random(seed);
            random_rs2   = $random(seed);
            random_rd    = $random(seed);
            random_wdata = $random(seed);
            random_rf_en = $random(seed);

            /*
             * Assert reset approximately once every 64 cycles.
             */
            random_rst =
                (($random(seed) & 32'h0000003F) == 0);

            check_random_cycle(
                random_rst,
                random_rf_en,
                random_rs1,
                random_rs2,
                random_rd,
                random_wdata
            );
        end

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" REG_FILE UNIT TEST SUMMARY");
        $display("============================================================");
        $display("Directed tests : %0d", directed_count);
        $display("Random cycles  : %0d", random_count);
        $display("Total tests    : %0d", test_count);
        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);
        $display("Initial seed   : %0d", initial_seed);
        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count) &&
            (test_count ==
             directed_count + random_count)) begin

            $display("[PASS] REG_FILE UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] REG_FILE UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
