`timescale 1ns/1fs
module tb_spi_flash_boot_loader_axi;

    reg clk=0, rst=1, boot_en=1;
    always #20 clk=~clk;
    wire spi_sclk, spi_mosi, spi_cs_n;
    reg spi_miso=0;
    wire loader_done, loader_error, loader_busy;
    wire [3:0] loader_error_code;
    wire [12:0] words_loaded;
    wire [31:0] M_AXI_AWADDR, M_AXI_WDATA;
    wire M_AXI_AWVALID, M_AXI_WVALID, M_AXI_BREADY;
    wire [3:0] M_AXI_WSTRB;
    wire M_AXI_AWREADY, M_AXI_WREADY;
    reg [1:0] M_AXI_BRESP=0;
    reg M_AXI_BVALID=0;
    localparam [31:0] LOAD_BASE=32'h00010000, FLASH_BASE=32'h00123456;
    localparam [31:0] PAYLOAD0=32'h00500093, PAYLOAD1=32'h00100073;
    localparam [31:0] PAYLOAD_CRC=32'hFBEB79AF;
    reg [3:0] scenario=0;
    reg bad_response=0, stall_axi=0;

    spi_flash_boot_loader_axi #(
        .PROG_SRAM_BASE(LOAD_BASE), .FLASH_BASE_ADDR(FLASH_BASE),
        .SPI_CLK_DIV(1), .BOOT_TIMEOUT_CYCLES(1200)
    ) dut (
        .clk(clk), .rst(rst), .boot_en(boot_en),
        .spi_sclk(spi_sclk), .spi_mosi(spi_mosi), .spi_miso(spi_miso), .spi_cs_n(spi_cs_n),
        .loader_done(loader_done), .loader_error(loader_error), .loader_error_code(loader_error_code),
        .loader_busy(loader_busy), .words_loaded(words_loaded),
        .M_AXI_AWADDR(M_AXI_AWADDR), .M_AXI_AWVALID(M_AXI_AWVALID), .M_AXI_AWREADY(M_AXI_AWREADY),
        .M_AXI_WDATA(M_AXI_WDATA), .M_AXI_WSTRB(M_AXI_WSTRB), .M_AXI_WVALID(M_AXI_WVALID), .M_AXI_WREADY(M_AXI_WREADY),
        .M_AXI_BRESP(M_AXI_BRESP), .M_AXI_BVALID(M_AXI_BVALID), .M_AXI_BREADY(M_AXI_BREADY)
    );

    // Bit-level SPI flash model. READ (03h) followed by a 24-bit address.
    // Data is sent MSB-first within each byte, little-endian within each word.
    reg [7:0] flash_image [0:27];
    integer spi_bit_index=0;
    reg [31:0] spi_command=0;
    always @(negedge spi_cs_n) begin
        spi_bit_index=0; spi_command=0; spi_miso=0;
    end
    always @(posedge spi_sclk) begin
        if (spi_cs_n === 1'b0) begin
            if (spi_bit_index<32) spi_command={spi_command[30:0],spi_mosi};
            spi_bit_index=spi_bit_index+1;
        end
    end
    always @(negedge spi_sclk) begin
        if (spi_cs_n === 1'b0 && spi_bit_index>=32 && spi_bit_index<256)
            spi_miso=flash_image[(spi_bit_index-32)/8][7-((spi_bit_index-32)%8)];
        else spi_miso=0;
    end

    // Independent AXI4-Lite responder. Accept AW and W on different cycles;
    // hold BVALID until BREADY, record every actual address/data/byte-strobe.
    reg aw_seen=0, w_seen=0;
    reg [31:0] aw_saved=0, w_saved=0;
    reg [3:0] strb_saved=0;
    integer cycle_count=0, write_count=0;
    reg [31:0] written_addr0=0, written_addr1=0, written_data0=0, written_data1=0;
    reg [3:0] written_strb0=0, written_strb1=0;
    assign M_AXI_AWREADY=(!rst && !stall_axi && !aw_seen && !M_AXI_BVALID && cycle_count%3==0);
    assign M_AXI_WREADY =(!rst && !stall_axi && !w_seen  && !M_AXI_BVALID && cycle_count%3==1);

    always @(posedge clk) begin
        if (rst) begin
            aw_seen<=0; w_seen<=0; aw_saved<=0; w_saved<=0; strb_saved<=0;
            cycle_count<=0; write_count<=0; M_AXI_BVALID<=0; M_AXI_BRESP<=0;
            written_addr0<=0; written_addr1<=0; written_data0<=0; written_data1<=0;
            written_strb0<=0; written_strb1<=0;
        end else begin
            cycle_count<=cycle_count+1;
            if (M_AXI_AWVALID && M_AXI_AWREADY) begin
                aw_seen<=1; aw_saved<=M_AXI_AWADDR;
            end
            if (M_AXI_WVALID && M_AXI_WREADY) begin
                w_seen<=1; w_saved<=M_AXI_WDATA; strb_saved<=M_AXI_WSTRB;
            end
            if (aw_seen && w_seen && !M_AXI_BVALID) begin
                if (write_count==0) begin
                    written_addr0<=aw_saved; written_data0<=w_saved; written_strb0<=strb_saved;
                end else if (write_count==1) begin
                    written_addr1<=aw_saved; written_data1<=w_saved; written_strb1<=strb_saved;
                end
                write_count<=write_count+1;
                M_AXI_BRESP<=bad_response ? 2'b10 : 2'b00;
                M_AXI_BVALID<=1;
            end
            if (M_AXI_BVALID && M_AXI_BREADY) begin
                aw_seen<=0; w_seen<=0; M_AXI_BVALID<=0;
            end
        end
    end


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
            $dumpvars(0, tb_spi_flash_boot_loader_axi);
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

    task flash_word(input integer n, input [31:0] word_data);
        begin
            flash_image[n*4]=word_data[7:0];
            flash_image[n*4+1]=word_data[15:8];
            flash_image[n*4+2]=word_data[23:16];
            flash_image[n*4+3]=word_data[31:24];
        end
    endtask

    task setup_case(input [3:0] id, input bit enable_boot, input bit invalid_magic,
                    input bit invalid_crc, input bit axi_error, input bit stall);
        begin
            @(negedge clk);
            rst=1; boot_en=enable_boot; scenario=id;
            bad_response=axi_error; stall_axi=stall;
            flash_word(0, invalid_magic ? 32'h0BADCAFE : 32'h32335652);
            flash_word(1, 2);
            flash_word(2, LOAD_BASE); flash_word(3, LOAD_BASE);
            flash_word(4, invalid_crc ? (PAYLOAD_CRC ^ 32'h1) : PAYLOAD_CRC);
            flash_word(5, PAYLOAD0); flash_word(6, PAYLOAD1);
            clocks(3);
            @(negedge clk); rst=0;
        end
    endtask

    task wait_completion(input string label);
        integer count;
        begin
            count=0;
            while (loader_done !== 1'b1 && count<1600) begin
                @(posedge clk); #1; count=count+1;
            end
            check_value({label," done"},loader_done,1);
            check_value({label," idle CS/busy"}, {spi_cs_n,loader_busy},2'b10);
        end
    endtask

    initial begin
        start_report();

        setup_case(1,1,0,0,0,0);
        wait_completion("Valid image");
        check_value("Valid image no error", {loader_error,loader_error_code},0);
        check_value("SPI READ command/address",spi_command,32'h03123456);
        check_value("SPI command+image bits",spi_bit_index,256);
        check_value("Two words loaded",words_loaded,2);
        check_value("Two AXI writes observed",write_count,2);
        check_value("AXI word 0 address",written_addr0,LOAD_BASE);
        check_value("AXI word 0 data",written_data0,PAYLOAD0);
        check_value("AXI word 1 address",written_addr1,LOAD_BASE+4);
        check_value("AXI word 1 data",written_data1,PAYLOAD1);
        check_value("AXI full word strobes",{written_strb0,written_strb1},8'hFF);

        setup_case(2,1,1,0,0,0);
        wait_completion("Invalid magic");
        check_value("Header error code",{loader_error,loader_error_code},5'h12);
        check_value("Bad header prevents AXI writes",write_count,0);

        setup_case(3,1,0,1,0,0);
        wait_completion("Corrupt CRC");
        check_value("CRC error code",{loader_error,loader_error_code},5'h14);
        check_value("CRC checked after writes",words_loaded,2);

        setup_case(4,1,0,0,1,0);
        wait_completion("AXI SLVERR");
        check_value("AXI error code",{loader_error,loader_error_code},5'h13);
        check_value("No successful word on SLVERR",words_loaded,0);
        check_value("One AXI write attempted",write_count,1);

        setup_case(5,1,0,0,0,1);
        wait_completion("Stalled AXI");
        check_value("Timeout error code",{loader_error,loader_error_code},5'h11);
        check_value("Timeout clears AXI valid",{M_AXI_AWVALID,M_AXI_WVALID,M_AXI_BREADY},0);
        check_value("Timeout no completed AXI writes",write_count,0);

        setup_case(6,0,0,0,0,0);
        clocks(4);
        check_value("Boot disabled bypass",{loader_done,loader_error,loader_busy,spi_cs_n},4'b1001);
        check_value("Boot disabled no writes",write_count,0);

        end_report();
    end
endmodule
