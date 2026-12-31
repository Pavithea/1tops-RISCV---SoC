`timescale 1ns/1fs
module tb_apb_spi_slave;
    localparam [31:0] BASE = 32'h1000_2000;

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

    wire spi_sclk, spi_mosi, spi_cs_n, spi_irq;
    reg spi_miso=0;

    apb_spi_slave #(.BASE_ADDR(BASE)) dut (
        .PCLK(clk), .PRESETn(~rst),

        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR)
, .spi_sclk(spi_sclk), .spi_mosi(spi_mosi), .spi_miso(spi_miso),
        .spi_cs_n(spi_cs_n), .spi_irq(spi_irq)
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
            $dumpvars(0, tb_apb_spi_slave);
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

    reg transfer_active=0;
    reg [7:0] slave_reply=0, captured_tx=0;
    integer edge_count=0;
    integer spacing_errors=0;
    integer select_errors=0;
    time last_rise=0;
    integer half_period_cycles=1;

    always @(posedge spi_sclk) begin
        if (transfer_active) begin
            if (edge_count > 0 && ($time-last_rise) != 80*half_period_cycles)
                spacing_errors = spacing_errors+1;
            last_rise=$time;
            captured_tx={captured_tx[6:0],spi_mosi};
            edge_count=edge_count+1;
            if (spi_cs_n !== 0) select_errors=select_errors+1;
        end
    end
    always @(negedge spi_sclk) begin
        if (transfer_active && edge_count>0 && edge_count<8)
            spi_miso=slave_reply[7-edge_count];
    end

    task prepare_slave(input [7:0] reply, input integer div_cycles);
        begin
            slave_reply=reply; captured_tx=0; edge_count=0;
            spacing_errors=0; select_errors=0; last_rise=0;
            half_period_cycles=div_cycles;
            spi_miso=reply[7]; transfer_active=1;
        end
    endtask

    task await_irq;
        integer count;
        begin
            count=0;
            while (spi_irq !== 1'b1 && count<300) begin
                @(posedge clk); #1; count=count+1;
            end
            check_value("Transfer completion IRQ", spi_irq, 1);
            clocks(2);
        end
    endtask

    initial begin
        start_report();

        reset_dut();
        rd('h04, 0, "Reset status");
        rd('h10, 10, "Default CLKDIV");
        check_value("Reset CS/IRQ", {spi_cs_n,spi_irq}, 2'b10);
        wr('h10, 3);
        wr('h08, 32'h000000A5);
        wr_mask('h08, 32'h0000B000, 4'b0010);
        rd('h08, 32'h0000B0A5, "TX byte strobe");
        @(negedge clk); prepare_slave(8'h3C,3);
        wr_mask('h00,1,4'b0010);
        check_value("Wrong lane cannot start", spi_cs_n, 1);
        wr('h00, 1);
        transfer(0, 'h04, 0, 0, 0);
        check_value("STATUS busy", read_data[0], 1);
        await_irq();
        check_value("MOSI transmitted byte", captured_tx, 8'hA5);
        check_value("SPI edge count", edge_count, 8);
        check_value("SCLK divider / CS errors", spacing_errors+select_errors, 0);
        transfer_active=0;
        rd('h04, 2, "STATUS DONE=1 BUSY=0");
        rd('h0C, 'h3C, "RX data");
        check_value("Sticky completion IRQ", spi_irq, 1);
        wr('h00, 0);
        check_value("CTRL clears IRQ", spi_irq, 0);
        rd('h04, 0, "CTRL clears DONE");

        wr('h10, 0); // Wrapper clamps effective divider to one.
        wr('h08, 'h96);
        @(negedge clk); prepare_slave(8'h69,1);
        wr('h00, 1);
        await_irq();
        transfer_active=0;
        rd('h0C, 'h69, "Zero divider transfer RX");
        check_value("Zero divider transfer MOSI", captured_tx, 8'h96);
        check_value("Zero divider edges/timing", {edge_count[15:0],spacing_errors[15:0]}, 32'h00080000);
        error_access(1, 'h04, "STATUS write rejected");
        error_access(1, 'h0C, "RX write rejected");
        error_access(0, 'h100, "Offset alias rejected");
        error_access(1, 'h1000, "Out-of-range write rejected");
        rd('h0C, 'h69, "Invalid accesses preserve RX");

        end_report();
    end
endmodule
