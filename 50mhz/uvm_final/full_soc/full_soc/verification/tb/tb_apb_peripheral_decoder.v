`timescale 1ns/1ps

module tb_apb_peripheral_decoder;

    reg  [31:0] PADDR;
    reg         PSEL;
    reg         PENABLE;

    wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;

    wire timer_psel;
    wire gpio_psel;
    wire spi_psel;
    wire uart0_psel;
    wire uart1_psel;
    wire clint_psel;
    wire plic_psel;

    reg [31:0] timer_prdata;
    reg        timer_pready;
    reg        timer_pslverr;

    reg [31:0] gpio_prdata;
    reg        gpio_pready;
    reg        gpio_pslverr;

    reg [31:0] spi_prdata;
    reg        spi_pready;
    reg        spi_pslverr;

    reg [31:0] uart0_prdata;
    reg        uart0_pready;
    reg        uart0_pslverr;

    reg [31:0] uart1_prdata;
    reg        uart1_pready;
    reg        uart1_pslverr;

    reg [31:0] clint_prdata;
    reg        clint_pready;
    reg        clint_pslverr;

    reg [31:0] plic_prdata;
    reg        plic_pready;
    reg        plic_pslverr;

    integer pass_count;
    integer fail_count;

    wire [6:0] selected_vector = {
        plic_psel,
        clint_psel,
        uart1_psel,
        uart0_psel,
        spi_psel,
        gpio_psel,
        timer_psel
    };

    apb_peripheral_decoder dut (
        .PADDR(PADDR),
        .PSEL(PSEL),
        .PENABLE(PENABLE),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),

        .timer_psel(timer_psel),
        .gpio_psel(gpio_psel),
        .spi_psel(spi_psel),
        .uart0_psel(uart0_psel),
        .uart1_psel(uart1_psel),
        .clint_psel(clint_psel),
        .plic_psel(plic_psel),

        .timer_prdata(timer_prdata),
        .timer_pready(timer_pready),
        .timer_pslverr(timer_pslverr),

        .gpio_prdata(gpio_prdata),
        .gpio_pready(gpio_pready),
        .gpio_pslverr(gpio_pslverr),

        .spi_prdata(spi_prdata),
        .spi_pready(spi_pready),
        .spi_pslverr(spi_pslverr),

        .uart0_prdata(uart0_prdata),
        .uart0_pready(uart0_pready),
        .uart0_pslverr(uart0_pslverr),

        .uart1_prdata(uart1_prdata),
        .uart1_pready(uart1_pready),
        .uart1_pslverr(uart1_pslverr),

        .clint_prdata(clint_prdata),
        .clint_pready(clint_pready),
        .clint_pslverr(clint_pslverr),

        .plic_prdata(plic_prdata),
        .plic_pready(plic_pready),
        .plic_pslverr(plic_pslverr)
    );

    task report_check;
        input condition;
        input [8*96-1:0] description;
        begin
            if (condition) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s", description);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0s", description);
            end
        end
    endtask

    task check_route;
        input [31:0] address;
        input [6:0] expected_select;
        input [31:0] expected_data;
        input [8*48-1:0] test_name;
        begin
            PADDR   = address;
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            #1;

            report_check(
                selected_vector === expected_select,
                {test_name, " one-hot peripheral selection"}
            );

            report_check(
                PRDATA === expected_data,
                {test_name, " PRDATA routing"}
            );

            report_check(
                PREADY === 1'b1,
                {test_name, " PREADY routing"}
            );

            report_check(
                PSLVERR === 1'b0,
                {test_name, " no unexpected PSLVERR"}
            );
        end
    endtask

    task check_unmapped;
        input [31:0] address;
        input [8*48-1:0] test_name;
        begin
            PADDR   = address;
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            #1;

            report_check(
                selected_vector === 7'b0000000,
                {test_name, " no peripheral selected"}
            );

            report_check(
                PRDATA === 32'h00000000,
                {test_name, " unmapped PRDATA is zero"}
            );

            report_check(
                PREADY === 1'b1,
                {test_name, " unmapped PREADY is high"}
            );

            report_check(
                PSLVERR === 1'b0,
                {test_name, " no PSLVERR during APB setup phase"}
            );

            PENABLE = 1'b1;
            #1;

            report_check(
                PSLVERR === 1'b1,
                {test_name, " PSLVERR during APB access phase"}
            );
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;

        PADDR   = 32'h00000000;
        PSEL    = 1'b0;
        PENABLE = 1'b0;

        timer_prdata  = 32'hA0000000;
        gpio_prdata   = 32'hA1000001;
        spi_prdata    = 32'hA2000002;
        uart0_prdata  = 32'hA3000003;
        uart1_prdata  = 32'hA4000004;
        clint_prdata  = 32'hA5000005;
        plic_prdata   = 32'hA6000006;

        timer_pready  = 1'b1;
        gpio_pready   = 1'b1;
        spi_pready    = 1'b1;
        uart0_pready  = 1'b1;
        uart1_pready  = 1'b1;
        clint_pready  = 1'b1;
        plic_pready   = 1'b1;

        timer_pslverr = 1'b0;
        gpio_pslverr  = 1'b0;
        spi_pslverr   = 1'b0;
        uart0_pslverr = 1'b0;
        uart1_pslverr = 1'b0;
        clint_pslverr = 1'b0;
        plic_pslverr  = 1'b0;

        #5;

        $display("");
        $display("============================================================");
        $display("APB PERIPHERAL DECODER TEST STARTED");
        $display("============================================================");

        check_route(32'h10000000, 7'b0000001,
                    32'hA0000000, "Timer lower boundary");

        check_route(32'h10000FFF, 7'b0000001,
                    32'hA0000000, "Timer upper boundary");

        check_route(32'h10001000, 7'b0000010,
                    32'hA1000001, "GPIO lower boundary");

        check_route(32'h10001FFF, 7'b0000010,
                    32'hA1000001, "GPIO upper boundary");

        check_route(32'h10002000, 7'b0000100,
                    32'hA2000002, "SPI lower boundary");

        check_route(32'h10002FFF, 7'b0000100,
                    32'hA2000002, "SPI upper boundary");

        check_route(32'h10003000, 7'b0001000,
                    32'hA3000003, "UART0 lower boundary");

        check_route(32'h10003FFF, 7'b0001000,
                    32'hA3000003, "UART0 upper boundary");

        check_route(32'h10004000, 7'b0010000,
                    32'hA4000004, "UART1 lower boundary");

        check_route(32'h10004FFF, 7'b0010000,
                    32'hA4000004, "UART1 upper boundary");

        check_route(32'h10005000, 7'b0100000,
                    32'hA5000005, "CLINT lower boundary");

        check_route(32'h10005FFF, 7'b0100000,
                    32'hA5000005, "CLINT upper boundary");

        check_route(32'h10006000, 7'b1000000,
                    32'hA6000006, "PLIC lower boundary");

        check_route(32'h10009FFF, 7'b1000000,
                    32'hA6000006, "PLIC upper boundary");

        check_unmapped(32'h0FFFFFFF, "Address below APB window");
        check_unmapped(32'h1000A000, "First internal unmapped address");
        check_unmapped(32'h1000AFFF, "Last internal unmapped address");
        check_unmapped(32'h1000B000, "Address above APB window");
        check_unmapped(32'hDEADBEEF, "Random unmapped address");

        /*
         * PSEL low must suppress all selections and errors.
         */
        PADDR   = 32'h10000000;
        PSEL    = 1'b0;
        PENABLE = 1'b1;
        #1;

        report_check(
            selected_vector === 7'b0000000,
            "PSEL low suppresses every peripheral select"
        );

        report_check(
            PSLVERR === 1'b0,
            "PSEL low suppresses PSLVERR"
        );

        report_check(
            PREADY === 1'b1,
            "Idle decoder PREADY is high"
        );

        /*
         * Verify peripheral wait-state propagation.
         */
        uart0_pready = 1'b0;
        PADDR        = 32'h10003000;
        PSEL         = 1'b1;
        PENABLE      = 1'b1;
        #1;

        report_check(
            selected_vector === 7'b0001000,
            "UART0 remains selected during wait state"
        );

        report_check(
            PREADY === 1'b0,
            "UART0 low PREADY propagates to APB master"
        );

        report_check(
            PSLVERR === 1'b0,
            "UART0 wait state does not create PSLVERR"
        );

        uart0_pready = 1'b1;

        /*
         * Verify slave error propagation.
         */
        spi_pslverr = 1'b1;
        PADDR       = 32'h10002000;
        PSEL        = 1'b1;
        PENABLE     = 1'b1;
        #1;

        report_check(
            selected_vector === 7'b0000100,
            "SPI selected during slave error"
        );

        report_check(
            PRDATA === 32'hA2000002,
            "SPI PRDATA retained during slave error"
        );

        report_check(
            PREADY === 1'b1,
            "SPI PREADY retained during slave error"
        );

        report_check(
            PSLVERR === 1'b1,
            "SPI PSLVERR propagates to APB master"
        );

        $display("");
        $display("============================================================");
        $display("APB DECODER SUMMARY: PASS=%0d FAIL=%0d",
                 pass_count, fail_count);
        $display("============================================================");

        if (fail_count == 0)
            $display("[PASS] APB PERIPHERAL DECODER TEST PASSED");
        else
            $display("[FAIL] APB PERIPHERAL DECODER TEST FAILED");

        $finish(1);
    end

endmodule
