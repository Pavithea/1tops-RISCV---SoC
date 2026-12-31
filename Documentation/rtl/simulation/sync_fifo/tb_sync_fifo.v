
`timescale 1ns/1fs

module tb_sync_fifo;

    parameter WIDTH = 8;
    parameter DEPTH = 16;

    localparam PTR_W = $clog2(DEPTH);

    //------------------------------------------------------------
    // DUT signals
    //------------------------------------------------------------
    reg clk;
    reg rst_n;
    reg flush;

    reg wr_en;
    reg [WIDTH-1:0] wr_data;

    wire full;

    reg rd_en;
    wire [WIDTH-1:0] rd_data;

    wire empty;

    reg [PTR_W:0] trigger_level;

    wire at_or_above_trigger;
    wire [PTR_W:0] count;

    //------------------------------------------------------------
    // Verification counters
    //------------------------------------------------------------
    integer pass_count;
    integer fail_count;
    integer test_count;

    integer directed_count;
    integer random_count;

    integer i;
    integer seed;
    integer initial_seed;

    //------------------------------------------------------------
    // Reference model
    //------------------------------------------------------------
    reg [WIDTH-1:0] reference_mem [0:DEPTH-1];

    integer ref_wr_ptr;
    integer ref_rd_ptr;
    integer ref_count;

    reg [WIDTH-1:0] expected_data;

    reg expected_full;
    reg expected_empty;
    reg expected_trigger;

    reg [WIDTH-1:0] random_data;

    //------------------------------------------------------------
    // DUT
    //------------------------------------------------------------
    sync_fifo #(
        .WIDTH (WIDTH),
        .DEPTH (DEPTH)
    ) dut (
        .clk                 (clk),
        .rst_n               (rst_n),
        .flush               (flush),
        .wr_en               (wr_en),
        .wr_data             (wr_data),
        .full                (full),
        .rd_en               (rd_en),
        .rd_data             (rd_data),
        .empty               (empty),
        .trigger_level       (trigger_level),
        .at_or_above_trigger (at_or_above_trigger),
        .count               (count)
    );

    //------------------------------------------------------------
    // Clock generation
    //------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    //------------------------------------------------------------
    // Reference model reset
    //------------------------------------------------------------
    task reset_reference_model;
        begin
            ref_wr_ptr = 0;
            ref_rd_ptr = 0;
            ref_count  = 0;
            expected_data = 0;
        end
    endtask

    //------------------------------------------------------------
    // Compare FIFO outputs against reference model
    //------------------------------------------------------------
    task check_fifo;
        input [8*48-1:0] test_name;

        begin
            #1;

            expected_full    = (ref_count == DEPTH);
            expected_empty   = (ref_count == 0);
            expected_trigger = (ref_count >= trigger_level);

            test_count = test_count + 1;

            if ((full === expected_full) &&
                (empty === expected_empty) &&
                (count === ref_count) &&
                (at_or_above_trigger === expected_trigger)) begin

                pass_count = pass_count + 1;

                if (test_count <= directed_count) begin
                    $display(
                        "[PASS] %-28s count=%0d full=%b empty=%b trigger=%b",
                        test_name,
                        count,
                        full,
                        empty,
                        at_or_above_trigger
                    );
                end
            end
            else begin
                fail_count = fail_count + 1;

                $display("[FAIL] %-28s test=%0d", test_name, test_count);

                $display(
                    "       Expected count=%0d full=%b empty=%b trigger=%b",
                    ref_count,
                    expected_full,
                    expected_empty,
                    expected_trigger
                );

                $display(
                    "       Actual   count=%0d full=%b empty=%b trigger=%b",
                    count,
                    full,
                    empty,
                    at_or_above_trigger
                );
            end

            // Check asynchronous read data when FIFO is non-empty.
            if (ref_count > 0) begin
                if (rd_data !== reference_mem[ref_rd_ptr]) begin

                    fail_count = fail_count + 1;

                    $display(
                        "[FAIL] READ_DATA_MISMATCH expected=%02h actual=%02h",
                        reference_mem[ref_rd_ptr],
                        rd_data
                    );
                end
            end
        end
    endtask

    //------------------------------------------------------------
    // Apply one FIFO transaction
    //------------------------------------------------------------
    task fifo_transaction;
        input wr;
        input rd;
        input [WIDTH-1:0] data;
        input [PTR_W:0] trigger;
        input [8*48-1:0] test_name;

        reg do_write;
        reg do_read;

        begin
            @(negedge clk);

            wr_en         = wr;
            rd_en         = rd;
            wr_data       = data;
            trigger_level = trigger;

            // Determine operations using PRE-clock FIFO status.
            do_write = wr && (ref_count < DEPTH);
            do_read  = rd && (ref_count > 0);

            if (do_write) begin
                reference_mem[ref_wr_ptr] = data;
                ref_wr_ptr = (ref_wr_ptr + 1) % DEPTH;
            end

            if (do_read) begin
                ref_rd_ptr = (ref_rd_ptr + 1) % DEPTH;
            end

            case ({do_write, do_read})
                2'b10: ref_count = ref_count + 1;
                2'b01: ref_count = ref_count - 1;
                default: ref_count = ref_count;
            endcase

            @(posedge clk);
            #2;

            check_fifo(test_name);

            @(negedge clk);

            wr_en = 0;
            rd_en = 0;
        end
    endtask

    //------------------------------------------------------------
    // Apply reset
    //------------------------------------------------------------
    task apply_reset;
        begin
            @(negedge clk);

            rst_n = 0;
            flush = 0;
            wr_en = 0;
            rd_en = 0;

            reset_reference_model();

            repeat (3) @(posedge clk);

            #1;

            if ((count === 0) &&
                (empty === 1'b1) &&
                (full === 1'b0)) begin

                pass_count = pass_count + 1;
                test_count = test_count + 1;

                $display("[PASS] RESET_INITIALIZATION");
            end
            else begin
                fail_count = fail_count + 1;
                test_count = test_count + 1;

                $display("[FAIL] RESET_INITIALIZATION");
            end

            @(negedge clk);
            rst_n = 1;
        end
    endtask

    //------------------------------------------------------------
    // Flush operation
    //------------------------------------------------------------
    task apply_flush;
        input [8*48-1:0] test_name;

        begin
            @(negedge clk);

            flush = 1;

            @(posedge clk);
            #2;

            reset_reference_model();

            flush = 0;

            check_fifo(test_name);

            @(negedge clk);
        end
    endtask

    //------------------------------------------------------------
    // Main test sequence
    //------------------------------------------------------------
    initial begin

        rst_n = 0;
        flush = 0;

        wr_en = 0;
        rd_en = 0;

        wr_data = 0;
        trigger_level = 1;

        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        directed_count = 0;
        random_count = 100000;

        initial_seed = 1;

        if ($value$plusargs("SEED=%d", initial_seed))
            $display("Using command-line seed: %0d", initial_seed);
        else
            $display("Using default seed: %0d", initial_seed);

        seed = initial_seed;

        $display("============================================================");
        $display(" SYNC FIFO UNIT VERIFICATION");
        $display(" WIDTH=%0d DEPTH=%0d", WIDTH, DEPTH);
        $display("============================================================");

        //--------------------------------------------------------
        // Reset verification
        //--------------------------------------------------------
        apply_reset();

        //--------------------------------------------------------
        // Empty FIFO checks
        //--------------------------------------------------------
        fifo_transaction(
            0, 0, 8'h00, 1,
            "EMPTY_FIFO_IDLE"
        );

        fifo_transaction(
            0, 1, 8'h00, 1,
            "EMPTY_FIFO_UNDERFLOW"
        );

        //--------------------------------------------------------
        // Single write and read
        //--------------------------------------------------------
        fifo_transaction(
            1, 0, 8'hA5, 1,
            "SINGLE_WRITE"
        );

        fifo_transaction(
            0, 0, 8'h00, 1,
            "SINGLE_WRITE_HOLD"
        );

        fifo_transaction(
            0, 1, 8'h00, 1,
            "SINGLE_READ"
        );

        fifo_transaction(
            0, 0, 8'h00, 1,
            "EMPTY_AFTER_READ"
        );

        //--------------------------------------------------------
        // Sequential writes
        //--------------------------------------------------------
        for (i = 0; i < DEPTH; i = i + 1) begin
            fifo_transaction(
                1, 0, i,
                1,
                "SEQUENTIAL_WRITE"
            );
        end

        //--------------------------------------------------------
        // Full FIFO verification
        //--------------------------------------------------------
        fifo_transaction(
            0, 0, 8'h00, DEPTH,
            "FIFO_FULL_CHECK"
        );

        fifo_transaction(
            1, 0, 8'hFF, DEPTH,
            "FIFO_OVERFLOW_PROTECTION"
        );

        //--------------------------------------------------------
        // Sequential reads
        //--------------------------------------------------------
        for (i = 0; i < DEPTH; i = i + 1) begin
            fifo_transaction(
                0, 1, 8'h00,
                1,
                "SEQUENTIAL_READ"
            );
        end

        //--------------------------------------------------------
        // Trigger-level testing
        //--------------------------------------------------------
        for (i = 1; i <= DEPTH; i = i + 1) begin
            fifo_transaction(
                1, 0, i,
                i,
                "TRIGGER_LEVEL_WRITE"
            );
        end

        fifo_transaction(
            0, 0, 8'h00,
            DEPTH,
            "TRIGGER_AT_FULL"
        );

        fifo_transaction(
            0, 1, 8'h00,
            DEPTH,
            "TRIGGER_BELOW_LEVEL"
        );

        //--------------------------------------------------------
        // Simultaneous read/write
        //--------------------------------------------------------
        apply_flush("FLUSH_BEFORE_SIMULTANEOUS");

        for (i = 0; i < 8; i = i + 1) begin
            fifo_transaction(
                1, 0, 8'h30 + i,
                4,
                "SIMULTANEOUS_SETUP"
            );
        end

        for (i = 0; i < 10; i = i + 1) begin
            fifo_transaction(
                1, 1, 8'h80 + i,
                4,
                "SIMULTANEOUS_READ_WRITE"
            );
        end

        //--------------------------------------------------------
        // Pointer wraparound
        //--------------------------------------------------------
        apply_flush("FLUSH_BEFORE_WRAPAROUND");

        for (i = 0; i < DEPTH; i = i + 1) begin
            fifo_transaction(
                1, 0, 8'h40 + i,
                1,
                "WRAPAROUND_INITIAL_WRITE"
            );
        end

        for (i = 0; i < DEPTH/2; i = i + 1) begin
            fifo_transaction(
                0, 1, 8'h00,
                1,
                "WRAPAROUND_INITIAL_READ"
            );
        end

        for (i = 0; i < DEPTH/2; i = i + 1) begin
            fifo_transaction(
                1, 0, 8'hC0 + i,
                1,
                "WRAPAROUND_NEW_WRITE"
            );
        end

        for (i = 0; i < DEPTH; i = i + 1) begin
            fifo_transaction(
                0, 1, 8'h00,
                1,
                "WRAPAROUND_FINAL_READ"
            );
        end

        //--------------------------------------------------------
        // Flush verification
        //--------------------------------------------------------
        for (i = 0; i < 8; i = i + 1) begin
            fifo_transaction(
                1, 0, 8'h50 + i,
                1,
                "WRITE_BEFORE_FLUSH"
            );
        end

        apply_flush("FIFO_FLUSH_CHECK");

        fifo_transaction(
            0, 0, 8'h00, 1,
            "EMPTY_AFTER_FLUSH"
        );

        //--------------------------------------------------------
        // Randomized regression
        //--------------------------------------------------------
        $display("------------------------------------------------------------");
        $display(
            "Starting %0d random FIFO transactions",
            random_count
        );
        $display("------------------------------------------------------------");

        for (i = 0; i < random_count; i = i + 1) begin

            random_data = $random(seed);

            fifo_transaction(
                $random(seed),
                $random(seed),
                random_data,
                $random(seed) % (DEPTH + 1),
                "RANDOM_TRANSACTION"
            );
        end

        //--------------------------------------------------------
        // Final summary
        //--------------------------------------------------------
        $display("============================================================");
        $display(" SYNC_FIFO UNIT TEST SUMMARY");
        $display("============================================================");

        $display("Directed tests : %0d", test_count - random_count);
        $display("Random tests   : %0d", random_count);
        $display("Total tests    : %0d", test_count);

        $display("Pass count     : %0d", pass_count);
        $display("Fail count     : %0d", fail_count);

        $display("Initial seed   : %0d", initial_seed);

        $display("============================================================");

        if ((fail_count == 0) &&
            (pass_count == test_count)) begin

            $display("[PASS] SYNC_FIFO UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin

            $display("[FAIL] SYNC_FIFO UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end

    end

endmodule

