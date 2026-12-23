`timescale 1ns/1fs

// ============================================================================
// Module : spi_flash_model
// Purpose:
//   Simulation-only SPI NOR flash model for command 0x03 READ.
//   Loads byte-addressed memory from +FLASH_HEX=<file> or hierarchical preload.
//   SPI mode 0:
//     - sample MOSI on rising SCLK
//     - change MISO on falling SCLK
// ============================================================================

module spi_flash_model #(
    parameter ADDR_WIDTH = 16,
    parameter INIT_VALUE = 8'hFF
)(
    input  wire spi_sclk,
    input  wire spi_mosi,
    output reg  spi_miso,
    input  wire spi_cs_n
);

    localparam MEM_BYTES = (1 << ADDR_WIDTH);
    localparam PH_CMD    = 2'd0;
    localparam PH_ADDR   = 2'd1;
    localparam PH_READ   = 2'd2;
    localparam PH_IGNORE = 2'd3;

    reg [7:0]  mem [0:MEM_BYTES-1];
    reg [1:0]  phase;
    reg [7:0]  cmd_shift;
    reg [23:0] addr_shift;
    reg [23:0] cur_addr;
    reg [7:0]  out_byte;
    reg [2:0]  bit_cnt;
    reg [4:0]  addr_bit_count;
    reg        first_read_edge;

    integer i;
    reg [1023:0] init_file;

    initial begin
        for (i = 0; i < MEM_BYTES; i = i + 1)
            mem[i] = INIT_VALUE;

        if ($value$plusargs("FLASH_HEX=%s", init_file)) begin
            $display("[SPI_FLASH_MODEL] Loading %0s", init_file);
            $readmemh(init_file, mem);
        end

        phase           = PH_IGNORE;
        cmd_shift       = 8'h00;
        addr_shift      = 24'h000000;
        cur_addr        = 24'h000000;
        out_byte        = 8'hFF;
        bit_cnt         = 3'd7;
        addr_bit_count  = 5'd23;
        first_read_edge = 1'b0;
        spi_miso        = 1'b1;
    end

    always @(negedge spi_cs_n) begin
        phase           <= PH_CMD;
        cmd_shift       <= 8'h00;
        addr_shift      <= 24'h000000;
        cur_addr        <= 24'h000000;
        out_byte        <= 8'hFF;
        bit_cnt         <= 3'd7;
        addr_bit_count  <= 5'd23;
        first_read_edge <= 1'b0;
        spi_miso        <= 1'b0;
    end

    always @(posedge spi_cs_n) begin
        phase           <= PH_IGNORE;
        first_read_edge <= 1'b0;
        spi_miso        <= 1'b1;
    end

    always @(posedge spi_sclk) begin
        if (!spi_cs_n) begin
            case (phase)
                PH_CMD: begin
                    cmd_shift[bit_cnt] <= spi_mosi;

                    if (bit_cnt == 3'd0) begin
                        if ({cmd_shift[7:1], spi_mosi} == 8'h03) begin
                            phase          <= PH_ADDR;
                            bit_cnt        <= 3'd7;
                            addr_bit_count <= 5'd23;
                            addr_shift     <= 24'h000000;
                        end
                        else begin
                            phase <= PH_IGNORE;
                        end
                    end
                    else begin
                        bit_cnt <= bit_cnt - 3'd1;
                    end
                end

                PH_ADDR: begin
                    addr_shift[addr_bit_count] <= spi_mosi;

                    if (addr_bit_count == 5'd0) begin
                        cur_addr        <= {addr_shift[23:1], spi_mosi};
                        out_byte        <= mem[{addr_shift[ADDR_WIDTH-1:1], spi_mosi}];
                        bit_cnt         <= 3'd7;
                        first_read_edge <= 1'b1;
                        phase           <= PH_READ;
                    end
                    else begin
                        addr_bit_count <= addr_bit_count - 5'd1;
                    end
                end

                default: begin
                    phase <= phase;
                end
            endcase
        end
    end

    always @(negedge spi_sclk) begin
        if (!spi_cs_n && phase == PH_READ) begin
            if (first_read_edge) begin
                spi_miso        <= out_byte[7];
                bit_cnt         <= 3'd7;
                first_read_edge <= 1'b0;
            end
            else if (bit_cnt == 3'd0) begin
                cur_addr <= cur_addr + 24'd1;
                out_byte <= mem[(cur_addr + 24'd1) & ((1 << ADDR_WIDTH)-1)];
                spi_miso <= mem[(cur_addr + 24'd1) & ((1 << ADDR_WIDTH)-1)][7];
                bit_cnt  <= 3'd7;
            end
            else begin
                bit_cnt  <= bit_cnt - 3'd1;
                spi_miso <= out_byte[bit_cnt - 3'd1];
            end
        end
    end

endmodule
