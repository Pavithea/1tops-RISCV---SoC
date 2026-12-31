
`timescale 1ns/1fs

module tb_apb_peripheral_decoder;

    // ---------------------------------------------------------
    // DUT inputs
    // ---------------------------------------------------------
    reg [31:0] PADDR;
    reg        PSEL;
    reg        PENABLE;

    // ---------------------------------------------------------
    // DUT outputs
    // ---------------------------------------------------------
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

    // ---------------------------------------------------------
    // Peripheral response inputs
    // ---------------------------------------------------------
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

    // ---------------------------------------------------------
    // DUT instantiation
    // ---------------------------------------------------------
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

    // ---------------------------------------------------------
    // Test counters
    // ---------------------------------------------------------
    integer total_tests;
    integer passed_tests;
    integer failed_tests;
    integer random_tests;
    integer i;

    integer selected_count;
    reg [6:0] expected_select;

    // ---------------------------------------------------------
    // Check task
    // ---------------------------------------------------------
    task check;
        input condition;
        input [8*100-1:0] test_name;
        begin
            total_tests = total_tests + 1;

            if (condition === 1'b1) begin
                passed_tests = passed_tests + 1;
                $display("[PASS] %0s", test_name);
            end
            else begin
                failed_tests = failed_tests + 1;
                $display("[FAIL] %0s at time %0t",
                         test_name, $time);
            end
        end
    endtask

    // ---------------------------------------------------------
    // Check peripheral selection and response
    // ---------------------------------------------------------
    task check_peripheral;
        input [31:0] address;
        input [6:0] expected;
        input [8*100-1:0] test_name;

        reg [6:0] actual;
        begin
            PADDR = address;
            PSEL = 1'b1;
            PENABLE = 1'b0;

            #5;

            actual = {
                plic_psel,
                clint_psel,
                uart1_psel,
                uart0_psel,
                spi_psel,
                gpio_psel,
                timer_psel
            };

            check(actual === expected, test_name);

            selected_count = 0;

            if (timer_psel) selected_count = selected_count + 1;
            if (gpio_psel)  selected_count = selected_count + 1;
            if (spi_psel)   selected_count = selected_count + 1;
            if (uart0_psel) selected_count = selected_count + 1;
            if (uart1_psel) selected_count = selected_count + 1;
            if (clint_psel) selected_count = selected_count + 1;
            if (plic_psel)  selected_count = selected_count + 1;

            if (expected != 7'b0000000)
                check(selected_count == 1,
                      "One-hot selection check");
            else
                check(selected_count == 0,
                      "No peripheral selected check");
        end
    endtask

    // ---------------------------------------------------------
    // Check response mux
    // ---------------------------------------------------------
    task check_response;
        input [31:0] expected_data;
        input expected_ready;
        input expected_error;
        input [8*100-1:0] test_name;
        begin
            #5;

            check(PRDATA === expected_data,
                  "PRDATA response check");

            check(PREADY === expected_ready,
                  "PREADY response check");

            check(PSLVERR === expected_error,
                  test_name);
        end
    endtask

    // ---------------------------------------------------------
    // Initialize
    // ---------------------------------------------------------
    initial begin

        total_tests = 0;
        passed_tests = 0;
        failed_tests = 0;
        random_tests = 0;
        selected_count = 0;

        PADDR = 0;
        PSEL = 0;
        PENABLE = 0;

        // Timer response
        timer_prdata = 32'h11111111;
        timer_pready = 1;
        timer_pslverr = 0;

        // GPIO response
        gpio_prdata = 32'h22222222;
        gpio_pready = 1;
        gpio_pslverr = 0;

        // SPI response
        spi_prdata = 32'h33333333;
        spi_pready = 1;
        spi_pslverr = 0;

        // UART0 response
        uart0_prdata = 32'h44444444;
        uart0_pready = 1;
        uart0_pslverr = 0;

        // UART1 response
        uart1_prdata = 32'h55555555;
        uart1_pready = 1;
        uart1_pslverr = 0;

        // CLINT response
        clint_prdata = 32'h66666666;
        clint_pready = 1;
        clint_pslverr = 0;

        // PLIC response
        plic_prdata = 32'h77777777;
        plic_pready = 1;
        plic_pslverr = 0;

        #10;

        $display("\n========================================");
        $display(" APB PERIPHERAL DECODER TESTBENCH");
        $display("========================================");

        // -----------------------------------------------------
        // TEST 1: Timer
        // -----------------------------------------------------
        $display("\n--- TIMER TEST ---");

        check_peripheral(
            32'h10000000, 7'b0000001,
            "Timer base address");

        check_response(
            32'h11111111, 1'b1, 1'b0,
            "Timer response");

        check_peripheral(
            32'h10000FFF, 7'b0000001,
            "Timer end address");

        // -----------------------------------------------------
        // TEST 2: GPIO
        // -----------------------------------------------------
        $display("\n--- GPIO TEST ---");

        check_peripheral(
            32'h10001000, 7'b0000010,
            "GPIO base address");

        check_response(
            32'h22222222, 1'b1, 1'b0,
            "GPIO response");

        check_peripheral(
            32'h10001FFF, 7'b0000010,
            "GPIO end address");

        // -----------------------------------------------------
        // TEST 3: SPI
        // -----------------------------------------------------
        $display("\n--- SPI TEST ---");

        check_peripheral(
            32'h10002000, 7'b0000100,
            "SPI base address");

        check_response(
            32'h33333333, 1'b1, 1'b0,
            "SPI response");

        check_peripheral(
            32'h10002FFF, 7'b0000100,
            "SPI end address");

        // -----------------------------------------------------
        // TEST 4: UART0
        // -----------------------------------------------------
        $display("\n--- UART0 TEST ---");

        check_peripheral(
            32'h10003000, 7'b0001000,
            "UART0 base address");

        check_response(
            32'h44444444, 1'b1, 1'b0,
            "UART0 response");

        check_peripheral(
            32'h10003FFF, 7'b0001000,
            "UART0 end address");

        // -----------------------------------------------------
        // TEST 5: UART1
        // -----------------------------------------------------
        $display("\n--- UART1 TEST ---");

        check_peripheral(
            32'h10004000, 7'b0010000,
            "UART1 base address");

        check_response(
            32'h55555555, 1'b1, 1'b0,
            "UART1 response");

        check_peripheral(
            32'h10004FFF, 7'b0010000,
            "UART1 end address");

        // -----------------------------------------------------
        // TEST 6: CLINT
        // -----------------------------------------------------
        $display("\n--- CLINT TEST ---");

        check_peripheral(
            32'h10005000, 7'b0100000,
            "CLINT base address");

        check_response(
            32'h66666666, 1'b1, 1'b0,
            "CLINT response");

        check_peripheral(
            32'h10005FFF, 7'b0100000,
            "CLINT end address");

        // -----------------------------------------------------
        // TEST 7: PLIC low region
        // -----------------------------------------------------
        $display("\n--- PLIC LOW REGION TEST ---");

        check_peripheral(
            32'h10006000, 7'b1000000,
            "PLIC base address");

        check_response(
            32'h77777777, 1'b1, 1'b0,
            "PLIC response");

        check_peripheral(
            32'h10008FFF, 7'b1000000,
            "PLIC low region end");

        // -----------------------------------------------------
        // TEST 8: PLIC context region
        // -----------------------------------------------------
        $display("\n--- PLIC CONTEXT TEST ---");

        check_peripheral(
            32'h10206000, 7'b1000000,
            "PLIC context base");

        check_peripheral(
            32'h10206007, 7'b1000000,
            "PLIC context end");

        // -----------------------------------------------------
        // TEST 9: Unmapped addresses
        // -----------------------------------------------------
        $display("\n--- UNMAPPED ADDRESS TEST ---");

        check_peripheral(
            32'h00000000, 7'b0000000,
            "Address zero unmapped");

        check_peripheral(
            32'h10009000, 7'b0000000,
            "Address after PLIC low region");

        check_peripheral(
            32'h10206008, 7'b0000000,
            "Address after PLIC context");

        check_peripheral(
            32'h10010000, 7'b0000000,
            "Outside peripheral map");

        PENABLE = 1'b1;
        #5;

        check(PRDATA === 32'h00000000,
              "Unmapped PRDATA is zero");

        check(PREADY === 1'b1,
              "Unmapped PREADY is high");

        check(PSLVERR === 1'b1,
              "Unmapped PSLVERR asserted");

        // -----------------------------------------------------
        // TEST 10: PSEL disabled
        // -----------------------------------------------------
        $display("\n--- PSEL DISABLED TEST ---");

        PADDR = 32'h10000000;
        PSEL = 0;
        PENABLE = 0;

        #5;

        check(
            {plic_psel,clint_psel,uart1_psel,
             uart0_psel,spi_psel,gpio_psel,timer_psel}
             === 7'b0000000,
            "No peripheral selected when PSEL is low");

        check(PRDATA === 32'h00000000,
              "PRDATA zero when PSEL low");

        check(PREADY === 1'b1,
              "Default PREADY when PSEL low");

        check(PSLVERR === 1'b0,
              "No error when PSEL low");

        // -----------------------------------------------------
        // TEST 11: Wait-state propagation
        // -----------------------------------------------------
        $display("\n--- WAIT STATE TEST ---");

        PSEL = 1;
        PENABLE = 1;
        PADDR = 32'h10000000;

        timer_pready = 0;

        #5;

        check(PREADY === 1'b0,
              "Timer wait state propagated");

        timer_pready = 1;

        #5;

        check(PREADY === 1'b1,
              "Timer ready propagated");

        // -----------------------------------------------------
        // TEST 12: Error propagation
        // -----------------------------------------------------
        $display("\n--- ERROR PROPAGATION TEST ---");

        timer_pslverr = 1;

        #5;

        check(PSLVERR === 1'b1,
              "Timer PSLVERR propagated");

        timer_pslverr = 0;

        // Test another peripheral
        PADDR = 32'h10001000;
        gpio_pslverr = 1;

        #5;

        check(PSLVERR === 1'b1,
              "GPIO PSLVERR propagated");

        gpio_pslverr = 0;

        // -----------------------------------------------------
        // TEST 13: PENABLE does not affect peripheral select
        // -----------------------------------------------------
        $display("\n--- APB ENABLE TEST ---");

        PADDR = 32'h10002000;
        PSEL = 1;
        PENABLE = 0;

        #5;

        check(spi_psel === 1'b1,
              "SPI selected during setup phase");

        PENABLE = 1;

        #5;

        check(spi_psel === 1'b1,
              "SPI selected during access phase");

        // -----------------------------------------------------
        // TEST 14: PLIC context gap
        // -----------------------------------------------------
        $display("\n--- PLIC GAP TEST ---");

        PADDR = 32'h10100000;
        PSEL = 1;

        #5;

        check(
            {plic_psel,clint_psel,uart1_psel,
             uart0_psel,spi_psel,gpio_psel,timer_psel}
             === 7'b0000000,
            "PLIC unused address gap not decoded");

        PENABLE = 1;

        #5;

        check(PSLVERR === 1'b1,
              "PLIC gap produces PSLVERR");

        // -----------------------------------------------------
        // TEST 15: Randomized address tests
        // -----------------------------------------------------
        $display("\n--- RANDOMIZED TEST ---");

        random_tests = 0;

        for (i = 0; i < 1000; i = i + 1) begin

            PSEL = 1;
            PENABLE = $random;
            PADDR = $random;

            #2;

            // Check one-hot property
            selected_count = 0;

            if (timer_psel) selected_count = selected_count + 1;
            if (gpio_psel)  selected_count = selected_count + 1;
            if (spi_psel)   selected_count = selected_count + 1;
            if (uart0_psel) selected_count = selected_count + 1;
            if (uart1_psel) selected_count = selected_count + 1;
            if (clint_psel) selected_count = selected_count + 1;
            if (plic_psel)  selected_count = selected_count + 1;

            check(selected_count <= 1,
                  "Random one-hot decoder check");

            random_tests = random_tests + 1;

        end

        // -----------------------------------------------------
        // Final summary
        // -----------------------------------------------------
        $display("\n========================================");
        $display("       TESTBENCH SUMMARY");
        $display("========================================");

        $display("Total tests  : %0d", total_tests);
        $display("Passed tests : %0d", passed_tests);
        $display("Failed tests : %0d", failed_tests);
        $display("Random tests : %0d", random_tests);

        if (failed_tests == 0)
            $display("\n*** ALL TESTS PASSED ***");
        else
            $display("\n*** TESTBENCH FAILED ***");

        $display("========================================");

        #20;
        $finish;

    end

    // ---------------------------------------------------------
    // Watchdog
    // ---------------------------------------------------------
    initial begin
        #1000000;
        $display("[FAIL] Simulation watchdog timeout");
        $finish;
    end

endmodule

