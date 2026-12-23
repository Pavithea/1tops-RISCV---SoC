
`timescale 1ns/1fs
`include "reg_file.v"
module reg_file_tb;

    //================================================
    // 1. SIGNAL DECLARATIONS
    //================================================

    reg         clk;
    reg         rst;
    reg         we;

    reg  [4:0]  rd;
    reg  [4:0]  rs1;
    reg  [4:0]  rs2;
    reg  [31:0] wd;

    wire [31:0] rd1;
    wire [31:0] rd2;

    // Reference model: x1 to x31.
    // x0 is always expected to be zero.
    reg [31:0] expected_mem [1:31];

    integer pass_count;
    integer fail_count;
    integer i;

    reg [4:0]  random_rd;
    reg [4:0]  random_rs1;
    reg [4:0]  random_rs2;
    reg [31:0] random_wdata;
    reg [31:0] random_exp1;
    reg [31:0] random_exp2;

    //================================================
    // 2. DUT INSTANTIATION
    //================================================

 reg_file dut(
    .clk(clk),
    .rst(rst),
    .rf_en(we),
    .rd(rd),
    .wdata(wd),
    .rs1(rs1),
    .rs2(rs2),
    .rdata1(rd1),
    .rdata2(rd2)
);
    //================================================
    // 3. CLOCK GENERATION
    //================================================

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    //================================================
    // 4. FSDB WAVEFORM GENERATION
    //================================================

    initial begin
        $fsdbDumpfile("reg_file.fsdb");
        $fsdbDumpvars(0, reg_file_tb, "+all");
    end

    //================================================
    // 5. REFERENCE MODEL INITIALIZATION
    //================================================

    task initialize_reference_model;
        integer k;
        begin
            for (k = 1; k < 32; k = k + 1)
                expected_mem[k] = 32'd0;
        end
    endtask

    //================================================
    // 6. WRITE TASK
    //================================================

    task write_reg;
        input         enable;
        input [4:0]   address;
        input [31:0]  data;
        input [8*40-1:0] test_name;

        begin
            @(negedge clk);

            we = enable;
            rd = address;
            wd = data;

            @(posedge clk);
            #1;

            // Update reference model only after a valid write.
            if (enable && address != 0)
                expected_mem[address] = data;

            if (enable && address == 0) begin
                $display("X0 WRITE ATTEMPT: %0s | WDATA=%h",
                         test_name, data);
            end
            else if (enable) begin
                $display("WRITE: %0s | RD=%0d WDATA=%h",
                         test_name, address, data);
            end
            else begin
                $display("WRITE DISABLED: %0s", test_name);
            end

            @(negedge clk);
            we = 1'b0;
        end
    endtask

    //================================================
    // 7. SELF-CHECKING READ TASK
    //================================================

    task check_read;
        input [4:0]  address1;
        input [4:0]  address2;
        input [31:0] expected1;
        input [31:0] expected2;
        input [8*40-1:0] test_name;

        begin
            // Drive read addresses away from active clock edge.
            @(negedge clk);

            rs1 = address1;
            rs2 = address2;

            // Allow combinational read outputs to settle.
            #1;

            if ((rd1 === expected1) &&
                (rd2 === expected2)) begin

                pass_count = pass_count + 1;

                $display(
                    "PASS: %0s | RS1=%0d DATA1=%h | RS2=%0d DATA2=%h",
                    test_name, address1, rd1, address2, rd2
                );
            end
            else begin

                fail_count = fail_count + 1;

                $display("FAIL: %0s", test_name);

                $display(
                    "RS1=%0d Expected=%h Actual=%h",
                    address1, expected1, rd1
                );

                $display(
                    "RS2=%0d Expected=%h Actual=%h",
                    address2, expected2, rd2
                );
            end
        end
    endtask

    //================================================
    // 8. MAIN TEST SEQUENCE
    //================================================

    initial begin

        pass_count = 0;
        fail_count = 0;

        rst = 1'b0;
        we  = 1'b0;
        rd  = 5'd0;
        rs1 = 5'd0;
        rs2 = 5'd0;
        wd  = 32'd0;

        initialize_reference_model();

        $display("\n======================================");
        $display(" REGISTER FILE UNIT TEST STARTED");
        $display("======================================");

        // --------------------------------------------
        // TEST 1: RESET
        // --------------------------------------------

        $display("\nTEST 1: RESET");

        @(negedge clk);
        rst = 1'b1;

        @(posedge clk);
        #1;

        initialize_reference_model();

        @(negedge clk);
        rst = 1'b0;

        check_read(
            5'd1, 5'd31,
            32'd0, 32'd0,
            "Reset verification"
        );

        // --------------------------------------------
        // TEST 2: X0 REGISTER VERIFICATION
        // --------------------------------------------

        $display("\nTEST 2: X0 REGISTER VERIFICATION");

        check_read(
            5'd0, 5'd0,
            32'd0, 32'd0,
            "Read x0 on both ports"
        );

        write_reg(
            1'b1, 5'd0, 32'hFFFFFFFF,
            "Attempt to write x0"
        );

        check_read(
            5'd0, 5'd0,
            32'd0, 32'd0,
            "x0 remains zero after write attempt"
        );

        // --------------------------------------------
        // TEST 3: WRITE ALL REGISTERS
        // --------------------------------------------

        $display("\nTEST 3: WRITE ALL REGISTERS");

        for (i = 1; i < 32; i = i + 1) begin

            write_reg(
                1'b1,
                i,
                32'h10000000 + i,
                "Write register"
            );

        end

        // --------------------------------------------
        // TEST 4: READ ALL REGISTERS
        // --------------------------------------------

        $display("\nTEST 4: READ ALL REGISTERS");

        for (i = 1; i < 31; i = i + 2) begin

            check_read(
                i,
                i + 1,
                expected_mem[i],
                expected_mem[i+1],
                "Read register pair"
            );

        end

        // x31 and x0 are checked separately.
        check_read(
            5'd31, 5'd0,
            expected_mem[31], 32'd0,
            "Read x31 and x0"
        );

        // --------------------------------------------
        // TEST 5: DUAL READ PORT
        // --------------------------------------------

        $display("\nTEST 5: DUAL READ PORT");

        check_read(
            5'd5, 5'd20,
            expected_mem[5], expected_mem[20],
            "Read two different registers"
        );

        check_read(
            5'd10, 5'd10,
            expected_mem[10], expected_mem[10],
            "Read same register on both ports"
        );

        check_read(
            5'd0, 5'd15,
            32'd0, expected_mem[15],
            "Read x0 and valid register"
        );

        // --------------------------------------------
        // TEST 6: REGISTER OVERWRITE
        // --------------------------------------------

        $display("\nTEST 6: REGISTER OVERWRITE");

        write_reg(
            1'b1, 5'd10, 32'hABCDEF12,
            "Overwrite x10"
        );

        check_read(
            5'd10, 5'd10,
            32'hABCDEF12, 32'hABCDEF12,
            "Verify overwritten x10"
        );

        // --------------------------------------------
        // TEST 7: WRITE ENABLE DISABLED
        // --------------------------------------------

        $display("\nTEST 7: WRITE ENABLE DISABLED");

        write_reg(
            1'b0, 5'd10, 32'h12345678,
            "Write disabled"
        );

        check_read(
            5'd10, 5'd10,
            32'hABCDEF12, 32'hABCDEF12,
            "Register retains old value"
        );

        // --------------------------------------------
        // TEST 8: RESET AFTER WRITING
        // --------------------------------------------

        $display("\nTEST 8: RESET AFTER WRITING");

        @(negedge clk);
        rst = 1'b1;
        we  = 1'b0;

        @(posedge clk);
        #1;

        initialize_reference_model();

        @(negedge clk);
        rst = 1'b0;

        check_read(
            5'd10, 5'd20,
            32'd0, 32'd0,
            "Reset clears register contents"
        );

        // --------------------------------------------
        // TEST 9: RANDOM REGISTER TEST
        // --------------------------------------------

        $display("\nTEST 9: RANDOM REGISTER TEST");

        for (i = 0; i < 1000; i = i + 1) begin

            // Generate random write transaction.
            random_rd    = ($urandom % 31) + 1;
            random_wdata = $urandom;

            write_reg(
                1'b1,
                random_rd,
                random_wdata,
                "Random register write"
            );

            // Generate independent read addresses.
            random_rs1 = $urandom % 32;
            random_rs2 = $urandom % 32;

            // Calculate expected values from reference model.
            if (random_rs1 == 0)
                random_exp1 = 32'd0;
            else
                random_exp1 = expected_mem[random_rs1];

            if (random_rs2 == 0)
                random_exp2 = 32'd0;
            else
                random_exp2 = expected_mem[random_rs2];

            // Compare both read ports.
            check_read(
                random_rs1,
                random_rs2,
                random_exp1,
                random_exp2,
                "Random register read"
            );

        end

        // --------------------------------------------
        // TEST 10: FINAL X0 CHECK
        // --------------------------------------------

        $display("\nTEST 10: FINAL X0 CHECK");

        check_read(
            5'd0, 5'd0,
            32'd0, 32'd0,
            "Final x0 verification"
        );

        // --------------------------------------------
        // FINAL SUMMARY
        // --------------------------------------------

        $display("\n======================================");
        $display(" REGISTER FILE TEST SUMMARY");
        $display("======================================");

        $display("PASS COUNT : %0d", pass_count);
        $display("FAIL COUNT : %0d", fail_count);
        $display("TOTAL      : %0d", pass_count + fail_count);

        if (fail_count == 0) begin
            $display("\n*** REGISTER FILE TEST PASSED ***");
        end
        else begin
            $display("\n*** REGISTER FILE TEST FAILED ***");
        end

        $display("======================================");

        $finish;

    end

endmodule

