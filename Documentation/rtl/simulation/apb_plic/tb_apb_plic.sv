`timescale 1ns/1fs
module tb_apb_plic;
    localparam [31:0] BASE = 32'h1000_6000;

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

    reg gpio_irq=0, timer_irq=0, uart0_irq=0, uart1_irq=0, spi_irq=0;
    wire machine_external_irq;
    localparam [31:0] PENDING = 'h1000, ENABLE = 'h2000,
                     THRESHOLD = 'h200000, CLAIM = 'h200004;

    apb_plic #(.BASE_ADDR(BASE)) dut (
        .clk(clk), .rst(rst),

        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR)
, .gpio_irq(gpio_irq), .timer_irq(timer_irq), .uart0_irq(uart0_irq),
        .uart1_irq(uart1_irq), .spi_irq(spi_irq),
        .machine_external_irq(machine_external_irq)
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
            $dumpvars(0, tb_apb_plic);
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
        rd(ENABLE, 0, "Reset enables");
        rd(PENDING, 0, "Reset pending");
        rd('h04, 1, "Default priority");
        wr('h00, 7);
        rd('h00, 0, "Source zero reserved");
        wr('h04, 3); wr('h08, 5); wr('h0C, 5);
        wr('h10, 2); wr('h14, 1);
        wr_mask('h04, 7, 4'b0010);
        rd('h04, 3, "Priority ignores other lanes");

        @(negedge clk); gpio_irq=1; timer_irq=1; uart0_irq=1; uart1_irq=1; spi_irq=1;
        clocks(3);
        @(negedge clk); gpio_irq=0; timer_irq=0; uart0_irq=0; uart1_irq=0; spi_irq=0;
        rd(PENDING, 'h3E, "All five pending requests");
        check_value("Disabled sources do not notify", machine_external_irq, 0);
        wr(ENABLE, 'hFFFFFFFF);
        rd(ENABLE, 'h3E, "Enable mask implemented IDs");
        check_value("Enabled requests notify CPU", machine_external_irq, 1);
        wr(THRESHOLD, 5);
        check_value("Threshold masks equal priority", machine_external_irq, 0);
        rd(CLAIM, 2, "Claim ignores threshold; lower ID wins tie");
        rd(PENDING, 'h3A, "Claim clears source 2 pending");
        // A claimed source cannot re-pend until completed.
        @(negedge clk); timer_irq=1;
        clocks(3);
        rd(PENDING, 'h3A, "In-service source cannot re-pend");
        wr(CLAIM, 2);
        clocks(2);
        @(negedge clk); timer_irq=0;
        rd(PENDING, 'h3E, "Completion permits re-pending");
        wr(THRESHOLD, 0);
        check_value("Lower threshold enables delivery", machine_external_irq, 1);
        rd(CLAIM, 2, "Reclaimed timer ID 2"); wr(CLAIM, 2);
        rd(CLAIM, 3, "Next priority UART0 ID 3"); wr(CLAIM, 3);
        rd(CLAIM, 1, "Next priority GPIO ID 1"); wr(CLAIM, 1);
        rd(CLAIM, 4, "Next priority UART1 ID 4"); wr(CLAIM, 4);
        rd(CLAIM, 5, "Next priority SPI ID 5"); wr(CLAIM, 5);
        rd(CLAIM, 0, "No more claimable sources");
        rd(PENDING, 0, "All pending cleared");
        check_value("External IRQ deasserted", machine_external_irq, 0);
        error_access(0, 'h18, "Unsupported priority address");
        error_access(1, 'h3000, "Invalid region write");

        end_report();
    end
endmodule
