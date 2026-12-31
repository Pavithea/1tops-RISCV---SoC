`timescale 1ns/1fs
module tb_spi_master;

    reg clk=0, rst=1, start=0;
    always #20 clk=~clk;
    reg [7:0] tx_data=0;
    reg [15:0] clk_div=1;
    wire [7:0] rx_data;
    wire busy, done, spi_sclk, spi_mosi;
    reg spi_miso=0;
    wire spi_cs_n;

    spi_master dut(.clk(clk), .rst(rst), .start(start), .tx_data(tx_data),
        .clk_div(clk_div), .rx_data(rx_data), .busy(busy), .done(done),
        .spi_sclk(spi_sclk), .spi_mosi(spi_mosi), .spi_miso(spi_miso)
        , .spi_cs_n(spi_cs_n));
    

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
            $dumpvars(0, tb_spi_master);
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

    task send_byte(input [7:0] tx, input [7:0] reply, input [15:0] divider,
                   input string label);
        integer timeout_count;
        begin
            @(negedge clk);
            prepare_slave(reply, (divider==0) ? 1 : divider);
            tx_data=tx; clk_div=divider; start=1;
            @(negedge clk); start=0;
            check_value({label, " BUSY"}, busy, 1);
            timeout_count=0;
            while (done !== 1'b1 && timeout_count<200) begin
                @(posedge clk); #1; timeout_count=timeout_count+1;
            end
            // Give event monitors time to settle before checking.
            #1;
            check_value({label, " DONE/idle"}, {done,busy,spi_sclk}, 3'b100);
            check_value({label, " MOSI byte"}, captured_tx, tx);
            check_value({label, " MISO byte"}, rx_data, reply);
            check_value({label, " eight rising edges"}, edge_count, 8);
            check_value({label, " SCLK divider"}, spacing_errors, 0);
            check_value({label, " CS idle/active"}, {spi_cs_n, (select_errors==0)}, 2'b11);
            transfer_active=0;
            clocks(1);
            check_value({label, " DONE pulse clears"}, done, 0);
            clocks(1);
        end
    endtask

    initial begin
        start_report();

        clocks(3);
        @(negedge clk); rst=0;
        clocks(1);
        check_value("Reset idle outputs", {busy,done,spi_sclk,rx_data}, 0);
        send_byte(8'hA5,8'h3C,16'd2,"A5/3C div2");
        send_byte(8'h00,8'hFF,16'd1,"00/FF div1");
        send_byte(8'hFF,8'h81,16'd4,"FF/81 div4");

        end_report();
    end
endmodule
