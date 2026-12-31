`timescale 1ns/1fs
module tb_apb_clint;
    localparam [31:0] BASE = 32'h1000_5000;

    reg clk = 0;
    always #20 clk = ~clk;
    reg rst = 1;
    reg PSEL = 0, PENABLE = 0, PWRITE = 0;
    reg [31:0] PADDR = 0, PWDATA = 0;
    reg [3:0] PSTRB = 0;
    wire [31:0] PRDATA;
    wire PREADY, PSLVERR;
    reg [31:0] read_data;

    // APB setup/access are driven on falling edges. Sample response
    // before the completing rising edge (important for PLIC claim).
    task transfer(input bit wr, input [31:0] offset,
                  input [31:0] data, input [3:0] strobes,
                  input bit expected_err);
        begin
            @(negedge clk);
            PSEL = 1; PENABLE = 0; PWRITE = wr;
            PADDR = BASE + offset; PWDATA = data; PSTRB = strobes;
            @(negedge clk); PENABLE = 1;
            #1;
            if (PREADY !== 1'b1)
                check_value("APB PREADY (zero-wait slave)", PREADY, 1);
            if (PSLVERR !== expected_err)
                check_value("APB PSLVERR", PSLVERR, expected_err);
            read_data = PRDATA;
            @(posedge clk); #1;
            @(negedge clk);
            PSEL = 0; PENABLE = 0; PWRITE = 0;
            PSTRB = 0;
        end
    endtask

    task wr(input [31:0] offset, input [31:0] data);
        transfer(1, offset, data, 4'hF, 0);
    endtask
    task wr_mask(input [31:0] offset, input [31:0] data, input [3:0] strobes);
        transfer(1, offset, data, strobes, 0);
    endtask
    task rd(input [31:0] offset, input [31:0] expected, input string label);
        begin
            transfer(0, offset, 0, 0, 0);
            check_value(label, read_data, expected);
        end
    endtask
    task error_access(input bit is_write, input [31:0] offset, input string label);
        begin
            // Capture the error explicitly while PENABLE is asserted.
            @(negedge clk);
            PSEL = 1; PENABLE = 0; PWRITE = is_write;
            PADDR = BASE + offset; PWDATA = 32'hBAD0_BAD0; PSTRB = 4'hF;
            @(negedge clk); PENABLE = 1;
            #1;
            check_value(label, {PREADY, PSLVERR}, 2'b11);
            @(posedge clk); #1;
            @(negedge clk); PSEL = 0; PENABLE = 0; PWRITE = 0; PSTRB = 0;
        end
    endtask

    task reset_dut;
        begin
            @(negedge clk); rst = 1;
            clocks(3);
            @(negedge clk); rst = 0;
            clocks(2);
        end
    endtask
    wire timer_irq, software_irq; 
    apb_clint #(.BASE_ADDR(BASE)) dut (
        .clk(clk), .rst(rst),

        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR)
, .timer_irq(timer_irq), .software_irq(software_irq)
    );


    integer checks = 0, passed = 0, failed = 0;
    integer result_file;
    reg test_complete = 0;
    reg test_pass = 0;

    task check_value(input string label, input logic [63:0] actual,
                     input logic [63:0] expected);
        begin
            checks = checks + 1;
            if (actual === expected) begin
                passed = passed + 1;
                $display("PASS %02d | %s | got=0x%0h", checks, label, actual);
                $fdisplay(result_file, "PASS %02d | %s | got=0x%0h", checks, label, actual);
            end else begin
                failed = failed + 1;
                $display("FAIL %02d | %s | got=0x%0h expected=0x%0h", checks, label, actual, expected);
                $fdisplay(result_file, "FAIL %02d | %s | got=0x%0h expected=0x%0h", checks, label, actual, expected);
            end
        end
    endtask

    task start_report;
        begin
            result_file = $fopen("test_results.log", "w");
            if (result_file == 0) $fatal(1, "Cannot create test_results.log");
            $display("=== %m : RTL validation ===");
            $fdisplay(result_file, "=== %m : RTL validation ===");
            $fdisplay(result_file, "Clock: 25 MHz | Values: hexadecimal");
        end
    endtask

    task end_report;
        begin
            test_complete = 1;
            test_pass = (failed == 0 && checks > 0);
            $display("TOTAL: %0d | PASS: %0d | FAIL: %0d", checks, passed, failed);
            $fdisplay(result_file, "============================================");
            $fdisplay(result_file, "TOTAL: %0d | PASS: %0d | FAIL: %0d", checks, passed, failed);
            if (test_pass) begin
                $display("OVERALL RESULT: PASS");
                $fdisplay(result_file, "OVERALL RESULT: PASS");
            end else begin
                $display("OVERALL RESULT: FAIL");
                $fdisplay(result_file, "OVERALL RESULT: FAIL");
            end
            $fflush(result_file);
            #80; // Keep final verdict visible in the waveform.
            $fclose(result_file);
            if (test_pass) $finish;
            else $fatal(1, "One or more checks failed");
        end
    endtask

    task clocks(input integer n);
        repeat (n) begin @(posedge clk); #1; end
    endtask

    // Optional VCD, useful if running an independent simulator.
    initial begin
        if ($test$plusargs("DUMP_VCD")) begin
            $dumpfile("waveform.vcd");
            $dumpvars(0, tb_apb_clint);
        end
    end

    // Global watchdog, in addition to bounded transaction-specific waits.
    initial begin
        #2000000;
        if (!test_complete) begin
            check_value("Simulation watchdog", 0, 1);
            end_report();
        end
    end

    initial begin
        start_report();

        reset_dut();
        check_value("Reset IRQ outputs", {timer_irq,software_irq}, 0);
        rd('h00, 0, "MSIP reset");
        rd('h08, 32'hFFFFFFFF, "MTIMECMP low reset");
        rd('h0C, 32'hFFFFFFFF, "MTIMECMP high reset");
        rd('h18, 32'd25000000, "Timebase frequency");
        wr('h00, 32'hFFFFFFFF);
        rd('h00, 1, "MSIP reserved bits read zero");
        check_value("Software IRQ asserted", software_irq, 1);
        wr_mask('h00, 0, 4'b0010);
        check_value("MSIP ignores other lanes", software_irq, 1);
        wr('h00, 0);
        check_value("Software IRQ cleared", software_irq, 0);

        wr('h14, 0);
        wr('h10, 32'hFFFFFFFE);
        clocks(4);
        rd('h14, 1, "MTIME carry into high word");

        wr('h14, 0);
        wr('h10, 0);
        wr('h08, 32'd50);
        wr('h0C, 0);
        check_value("Timer before compare", timer_irq, 0);
        clocks(55);
        check_value("Timer compare interrupt", timer_irq, 1);
        wr('h0C, 32'hFFFFFFFF);
        clocks(2);
        check_value("Future compare clears IRQ", timer_irq, 0);
        wr('h08, 32'h11223344);
        wr_mask('h08, 32'h000000AA, 4'b0001);
        rd('h08, 32'h112233AA, "MTIMECMP byte strobe");
        wr('h18, 1);
        rd('h18, 32'd25000000, "Frequency register read-only");
        error_access(0, 'h04, "Invalid register error");
        error_access(0, 'h1000, "Out-of-range read error");

        end_report();
    end
endmodule
