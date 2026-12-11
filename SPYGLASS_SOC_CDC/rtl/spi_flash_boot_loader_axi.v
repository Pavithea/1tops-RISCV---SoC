`timescale 1ns/1fs

// ============================================================================
// Module : spi_flash_boot_loader_axi
// Purpose:
//   Deterministic stage-0 SPI-NOR boot preloader for the RV32I SoC.
//
// Boot image format at FLASH_BASE_ADDR, little-endian 32-bit words:
//   word 0 : BOOT_MAGIC (default bytes "RV32")
//   word 1 : payload word count, 1..MAX_WORDS
//   word 2 : load address, must equal PROG_SRAM_BASE
//   word 3 : entry address, must equal PROG_SRAM_BASE
//   word 4 : CRC32/ISO-HDLC of all payload bytes
//   word 5+: payload words
//
// CRC convention:
//   polynomial 0x04C11DB7, reflected implementation 0xEDB88320,
//   initial value 0xFFFFFFFF, final XOR 0xFFFFFFFF. Bytes are processed in the
//   same little-endian order in which they are received from SPI flash.
//
// Error codes:
//   0 : no error
//   1 : hardware timeout
//   2 : invalid header
//   3 : AXI write response error
//   4 : payload CRC mismatch
//   F : internal/default state error
// ============================================================================

module spi_flash_boot_loader_axi #(
    parameter [31:0] PROG_SRAM_BASE       = 32'h0001_0000,
    parameter [31:0] FLASH_BASE_ADDR      = 32'h0000_0000,
    parameter [15:0] SPI_CLK_DIV          = 16'd1,
    parameter [31:0] BOOT_MAGIC           = 32'h3233_5652,
    parameter [12:0] MAX_WORDS            = 13'd4096,
    parameter integer SYS_CLK_HZ           = 25_000_000,
    parameter integer BOOT_TIMEOUT_MS      = 100,
    parameter [31:0] BOOT_TIMEOUT_CYCLES  =
        (SYS_CLK_HZ / 1000) * BOOT_TIMEOUT_MS
)(
    input             clk,
    input             rst,
    input             boot_en,

    output            spi_sclk,
    output            spi_mosi,
    input             spi_miso,
    output reg        spi_cs_n,

    output            loader_done,
    output reg        loader_error,
    output reg [ 3:0] loader_error_code,
    output reg        loader_busy,
    output reg [12:0] words_loaded,

    output reg [31:0] M_AXI_AWADDR,
    output reg        M_AXI_AWVALID,
    input             M_AXI_AWREADY,

    output reg [31:0] M_AXI_WDATA,
    output reg [ 3:0] M_AXI_WSTRB,
    output reg        M_AXI_WVALID,
    input             M_AXI_WREADY,

    input      [ 1:0] M_AXI_BRESP,
    input             M_AXI_BVALID,
    output reg        M_AXI_BREADY
);

    localparam [7:0] CMD_READ = 8'h03;

    localparam [4:0] ST_IDLE      = 5'd0;
    localparam [4:0] ST_CMD       = 5'd1;
    localparam [4:0] ST_ADDR2     = 5'd2;
    localparam [4:0] ST_ADDR1     = 5'd3;
    localparam [4:0] ST_ADDR0     = 5'd4;
    localparam [4:0] ST_HEADER    = 5'd5;
    localparam [4:0] ST_CHECK_HDR = 5'd6;
    localparam [4:0] ST_DATA      = 5'd7;
    localparam [4:0] ST_AXI       = 5'd8;
    localparam [4:0] ST_DONE      = 5'd9;
    localparam [4:0] ST_ERROR     = 5'd10;

    localparam [3:0] ERR_NONE     = 4'd0;
    localparam [3:0] ERR_TIMEOUT  = 4'd1;
    localparam [3:0] ERR_HEADER   = 4'd2;
    localparam [3:0] ERR_AXI      = 4'd3;
    localparam [3:0] ERR_CRC      = 4'd4;
    localparam [3:0] ERR_INTERNAL = 4'hF;

    reg [4:0]  state;
    reg [4:0]  next_state;
    reg        done_reg;
    reg        byte_start;
    reg [7:0]  byte_tx;
    wire [7:0] byte_rx;
    wire       byte_done;

    reg [4:0]  header_byte_idx;
    reg [4:0]  header_byte_idx_next;
    reg [2:0]  header_word_idx;
    reg [31:0] byte_accum;
    reg [31:0] magic_q;
    reg [31:0] word_count_q;
    reg [31:0] load_addr_q;
    reg [31:0] entry_addr_q;
    reg [31:0] expected_crc_q;
    reg [31:0] crc_reg;
    reg [12:0] word_index;
    reg [31:0] boot_timeout_count;
    reg        M_AXI_BREADY_next;

    wire [31:0] assembled_word = {byte_rx, byte_accum[23:0]};
    wire [23:0] flash_addr24   = FLASH_BASE_ADDR[23:0];

    wire timeout_enabled = (BOOT_TIMEOUT_CYCLES != 32'd0);
    wire timeout_active  = boot_en &&
                           (state != ST_IDLE) &&
                           (state != ST_DONE) &&
                           (state != ST_ERROR);
    wire timeout_hit     = timeout_enabled && timeout_active &&
                           (boot_timeout_count >=
                            (BOOT_TIMEOUT_CYCLES - 32'd1));

    assign loader_done = boot_en ? done_reg : 1'b1;

    function [31:0] crc32_next_byte;
        input [31:0] crc_in;
        input [ 7:0] data_in;
        reg   [31:0] crc_work;
        integer i;
        begin
            crc_work = crc_in ^ {24'd0, data_in};
            for (i = 0; i < 8; i = i + 1) begin
                if (crc_work[0])
                    crc_work = (crc_work >> 1) ^ 32'hEDB8_8320;
                else
                    crc_work = crc_work >> 1;
            end
            crc32_next_byte = crc_work;
        end
    endfunction

    spi_byte_master_cont byte_engine_i (
        .clk      (clk),
        .rst      (rst),
        .start    (byte_start),
        .tx_data  (byte_tx),
        .clk_div  (SPI_CLK_DIV),
        .rx_data  (byte_rx),
        .busy     (),
        .done     (byte_done),
        .spi_sclk (spi_sclk),
        .spi_mosi (spi_mosi),
        .spi_miso (spi_miso)
    );

    // AXI B-channel READY next-value logic.
    // One assignment preserves default-low behavior and handshake clear priority.
    always @* begin
        M_AXI_BREADY_next =
            boot_en &&
            !timeout_hit &&
            (state == ST_AXI) &&
            !M_AXI_AWVALID &&
            !M_AXI_WVALID &&
            !(M_AXI_BVALID && M_AXI_BREADY);
    end


    // ---------------------------------------------------------
    // FSM next-state logic
    // ---------------------------------------------------------
    always @* begin
        next_state = state;

        if (!boot_en) begin
            next_state = ST_DONE;
        end
        else if (timeout_hit) begin
            next_state = ST_ERROR;
        end
        else begin
            case (state)
                ST_IDLE: begin
                    next_state = ST_CMD;
                end

                ST_CMD: begin
                    if (byte_done)
                        next_state = ST_ADDR2;
                end

                ST_ADDR2: begin
                    if (byte_done)
                        next_state = ST_ADDR1;
                end

                ST_ADDR1: begin
                    if (byte_done)
                        next_state = ST_ADDR0;
                end

                ST_ADDR0: begin
                    if (byte_done)
                        next_state = ST_HEADER;
                end

                ST_HEADER: begin
                    if (byte_done && (header_byte_idx == 5'd19))
                        next_state = ST_CHECK_HDR;
                end

                ST_CHECK_HDR: begin
                    if ((magic_q != BOOT_MAGIC) ||
                        (word_count_q == 32'd0) ||
                        (word_count_q > {19'd0, MAX_WORDS}) ||
                        (load_addr_q != PROG_SRAM_BASE) ||
                        (entry_addr_q != PROG_SRAM_BASE))
                        next_state = ST_ERROR;
                    else
                        next_state = ST_DATA;
                end

                ST_DATA: begin
                    if (byte_done && (header_byte_idx[1:0] == 2'b11))
                        next_state = ST_AXI;
                end

                ST_AXI: begin
                    if (!M_AXI_AWVALID && !M_AXI_WVALID &&
                        M_AXI_BVALID && M_AXI_BREADY) begin
                        if (M_AXI_BRESP != 2'b00)
                            next_state = ST_ERROR;
                        else if ((word_index + 13'd1) >= word_count_q) begin
                            if ((~crc_reg) != expected_crc_q)
                                next_state = ST_ERROR;
                            else
                                next_state = ST_DONE;
                        end
                        else
                            next_state = ST_DATA;
                    end
                end

                ST_DONE: begin
                    next_state = ST_DONE;
                end

                ST_ERROR: begin
                    next_state = ST_ERROR;
                end

                default: begin
                    next_state = ST_ERROR;
                end
            endcase
        end
    end

    // ---------------------------------------------------------
    // Header/data byte index next-state logic
    // ---------------------------------------------------------
    always @* begin
        header_byte_idx_next = header_byte_idx;

        if (boot_en && !timeout_hit) begin
            case (state)
                ST_IDLE: begin
                    header_byte_idx_next = 5'd0;
                end

                ST_HEADER: begin
                    if (byte_done && (header_byte_idx != 5'd19))
                        header_byte_idx_next = header_byte_idx + 5'd1;
                end

                ST_CHECK_HDR: begin
                    if (!((magic_q != BOOT_MAGIC) ||
                          (word_count_q == 32'd0) ||
                          (word_count_q > {19'd0, MAX_WORDS}) ||
                          (load_addr_q != PROG_SRAM_BASE) ||
                          (entry_addr_q != PROG_SRAM_BASE)))
                        header_byte_idx_next = 5'd0;
                end

                ST_DATA: begin
                    if (byte_done) begin
                        if (header_byte_idx[1:0] == 2'b11)
                            header_byte_idx_next = 5'd0;
                        else
                            header_byte_idx_next = header_byte_idx + 5'd1;
                    end
                end

                default: begin
                    header_byte_idx_next = header_byte_idx;
                end
            endcase
        end
    end

    // ---------------------------------------------------------
    // Dedicated sequential FSM and byte-index registers
    // ---------------------------------------------------------
    always @(posedge clk) begin
        if (rst)
            state <= ST_IDLE;
        else
            state <= next_state;
    end

    always @(posedge clk) begin
        if (rst)
            header_byte_idx <= 5'd0;
        else
            header_byte_idx <= header_byte_idx_next;
    end

    always @(posedge clk) begin
        if (rst) begin
            done_reg           <= 1'b0;
            loader_error       <= 1'b0;
            loader_error_code  <= ERR_NONE;
            loader_busy        <= 1'b0;
            words_loaded       <= 13'd0;
            byte_start         <= 1'b0;
            byte_tx            <= 8'h00;
            spi_cs_n           <= 1'b1;
            header_word_idx    <= 3'd0;
            byte_accum         <= 32'h0000_0000;
            magic_q            <= 32'h0000_0000;
            word_count_q       <= 32'h0000_0000;
            load_addr_q        <= 32'h0000_0000;
            entry_addr_q       <= 32'h0000_0000;
            expected_crc_q     <= 32'h0000_0000;
            crc_reg            <= 32'hFFFF_FFFF;
            word_index         <= 13'd0;
            boot_timeout_count <= 32'd0;

            M_AXI_AWADDR       <= 32'h0000_0000;
            M_AXI_AWVALID      <= 1'b0;
            M_AXI_WDATA        <= 32'h0000_0000;
            M_AXI_WSTRB        <= 4'h0;
            M_AXI_WVALID       <= 1'b0;
            M_AXI_BREADY       <= 1'b0;
        end else begin
            M_AXI_BREADY <= M_AXI_BREADY_next;
            byte_start   <= 1'b0;

            if (!boot_en) begin
                done_reg           <= 1'b1;
                loader_error       <= 1'b0;
                loader_error_code  <= ERR_NONE;
                loader_busy        <= 1'b0;
                spi_cs_n           <= 1'b1;
                boot_timeout_count <= 32'd0;
                M_AXI_AWVALID      <= 1'b0;
                M_AXI_WVALID       <= 1'b0;
            end else if (timeout_hit) begin
                done_reg           <= 1'b1;
                loader_error       <= 1'b1;
                loader_error_code  <= ERR_TIMEOUT;
                loader_busy        <= 1'b0;
                spi_cs_n           <= 1'b1;
                byte_start         <= 1'b0;
                M_AXI_AWVALID      <= 1'b0;
                M_AXI_WVALID       <= 1'b0;
            end else begin
                if (timeout_active)
                    boot_timeout_count <= boot_timeout_count + 32'd1;
                else
                    boot_timeout_count <= 32'd0;

                case (state)
                    ST_IDLE: begin
                        // boot_timeout_count is already cleared by the
                        // timeout_active == 0 path above.
                        done_reg           <= 1'b0;
                        loader_error       <= 1'b0;
                        loader_error_code  <= ERR_NONE;
                        loader_busy        <= 1'b1;
                        words_loaded       <= 13'd0;
                        header_word_idx    <= 3'd0;
                        word_index         <= 13'd0;
                        byte_accum         <= 32'h0000_0000;
                        crc_reg            <= 32'hFFFF_FFFF;
                        spi_cs_n           <= 1'b0;
                        byte_tx            <= CMD_READ;
                        byte_start         <= 1'b1;
                    end

                    ST_CMD: begin
                        if (byte_done) begin
                            byte_tx    <= flash_addr24[23:16];
                            byte_start <= 1'b1;
                        end
                    end

                    ST_ADDR2: begin
                        if (byte_done) begin
                            byte_tx    <= flash_addr24[15:8];
                            byte_start <= 1'b1;
                        end
                    end

                    ST_ADDR1: begin
                        if (byte_done) begin
                            byte_tx    <= flash_addr24[7:0];
                            byte_start <= 1'b1;
                        end
                    end

                    ST_ADDR0: begin
                        if (byte_done) begin
                            byte_tx    <= 8'h00;
                            byte_start <= 1'b1;
                        end
                    end

                    ST_HEADER: begin
                        if (byte_done) begin
                            case (header_byte_idx[1:0])
                                2'd0: byte_accum[ 7: 0] <= byte_rx;
                                2'd1: byte_accum[15: 8] <= byte_rx;
                                2'd2: byte_accum[23:16] <= byte_rx;
                                default: begin
                                    byte_accum[31:24] <= byte_rx;
                                    case (header_word_idx)
                                        3'd0: magic_q        <= assembled_word;
                                        3'd1: word_count_q   <= assembled_word;
                                        3'd2: load_addr_q    <= assembled_word;
                                        3'd3: entry_addr_q   <= assembled_word;
                                        3'd4: expected_crc_q <= assembled_word;
                                        default: begin
                                        end
                                    endcase
                                    header_word_idx <= header_word_idx + 3'd1;
                                end
                            endcase

                            if (header_byte_idx == 5'd19) begin
                            end else begin
                                byte_tx         <= 8'h00;
                                byte_start      <= 1'b1;
                            end
                        end
                    end

                    ST_CHECK_HDR: begin
                        if ((magic_q != BOOT_MAGIC) ||
                            (word_count_q == 32'd0) ||
                            (word_count_q > {19'd0, MAX_WORDS}) ||
                            (load_addr_q != PROG_SRAM_BASE) ||
                            (entry_addr_q != PROG_SRAM_BASE)) begin
                            loader_error_code <= ERR_HEADER;
                        end else begin
                            word_index      <= 13'd0;
                            byte_accum      <= 32'h0000_0000;
                            crc_reg         <= 32'hFFFF_FFFF;
                            byte_tx         <= 8'h00;
                            byte_start      <= 1'b1;
                        end
                    end

                    ST_DATA: begin
                        if (byte_done) begin
                            crc_reg <= crc32_next_byte(crc_reg, byte_rx);

                            case (header_byte_idx[1:0])
                                2'd0: begin
                                    byte_accum[ 7: 0] <= byte_rx;
                                    byte_tx           <= 8'h00;
                                    byte_start        <= 1'b1;
                                end
                                2'd1: begin
                                    byte_accum[15: 8] <= byte_rx;
                                    byte_tx           <= 8'h00;
                                    byte_start        <= 1'b1;
                                end
                                2'd2: begin
                                    byte_accum[23:16] <= byte_rx;
                                    byte_tx           <= 8'h00;
                                    byte_start        <= 1'b1;
                                end
                                default: begin
                                    M_AXI_AWADDR    <= PROG_SRAM_BASE +
                                                       {17'd0, word_index, 2'b00};
                                    M_AXI_WDATA     <= assembled_word;
                                    M_AXI_WSTRB     <= 4'hF;
                                    M_AXI_AWVALID   <= 1'b1;
                                    M_AXI_WVALID    <= 1'b1;
                                end
                            endcase
                        end
                    end

                    ST_AXI: begin
                        if (M_AXI_AWVALID && M_AXI_AWREADY)
                            M_AXI_AWVALID <= 1'b0;

                        if (M_AXI_WVALID && M_AXI_WREADY)
                            M_AXI_WVALID <= 1'b0;

                        if (!M_AXI_AWVALID && !M_AXI_WVALID)

                        if (M_AXI_BVALID && M_AXI_BREADY) begin

                            if (M_AXI_BRESP != 2'b00) begin
                                loader_error_code <= ERR_AXI;
                            end else begin
                                words_loaded <= word_index + 13'd1;

                                if ((word_index + 13'd1) >= word_count_q) begin
                                    if ((~crc_reg) != expected_crc_q) begin
                                        loader_error_code <= ERR_CRC;
                                    end else begin
                                    end
                                end else begin
                                    word_index <= word_index + 13'd1;
                                    byte_tx    <= 8'h00;
                                    byte_start <= 1'b1;
                                end
                            end
                        end
                    end

                    ST_DONE: begin
                        spi_cs_n      <= 1'b1;
                        loader_busy   <= 1'b0;
                        done_reg      <= 1'b1;
                        M_AXI_AWVALID <= 1'b0;
                        M_AXI_WVALID  <= 1'b0;
                    end

                    ST_ERROR: begin
                        spi_cs_n      <= 1'b1;
                        loader_busy   <= 1'b0;
                        loader_error  <= 1'b1;
                        done_reg      <= 1'b1;
                        M_AXI_AWVALID <= 1'b0;
                        M_AXI_WVALID  <= 1'b0;
                    end

                    default: begin
                        loader_error_code <= ERR_INTERNAL;
                    end
                endcase
            end
        end
    end

endmodule
