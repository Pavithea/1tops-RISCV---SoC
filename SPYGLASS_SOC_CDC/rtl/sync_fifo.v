// =============================================================================
// Module      : sync_fifo
// Description : Generic single-clock FIFO used by the UART TX/RX paths.
//               Reset/flush clears only control state; storage bits are not
//               placed on the reset tree because empty/count define validity.
// =============================================================================
`timescale 1ns/1ps
module sync_fifo #(
    parameter integer WIDTH = 8,
    parameter integer DEPTH = 16
) (
    input  wire                   clk,
    input  wire                   rst_n,
    input  wire                   flush,
    input  wire                   wr_en,
    input  wire [WIDTH-1:0]       wr_data,
    output wire                   full,
    input  wire                   rd_en,
    output wire [WIDTH-1:0]       rd_data,
    output wire                   empty,
    input  wire [$clog2(DEPTH):0] trigger_level,
    output wire                   at_or_above_trigger,
    output wire [$clog2(DEPTH):0] count
);
    localparam integer PTR_W = $clog2(DEPTH);

    reg [WIDTH-1:0] mem [0:DEPTH-1];
    reg [PTR_W-1:0] wr_ptr;
    reg [PTR_W-1:0] rd_ptr;
    reg [PTR_W:0]   fill_count;

    wire do_write = wr_en && !full;
    wire do_read  = rd_en && !empty;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr     <= {PTR_W{1'b0}};
            rd_ptr     <= {PTR_W{1'b0}};
            fill_count <= {(PTR_W+1){1'b0}};
        end else if (flush) begin
            wr_ptr     <= {PTR_W{1'b0}};
            rd_ptr     <= {PTR_W{1'b0}};
            fill_count <= {(PTR_W+1){1'b0}};
        end else begin
            if (do_write) begin
                mem[wr_ptr] <= wr_data;
                wr_ptr      <= wr_ptr + 1'b1;
            end
            if (do_read)
                rd_ptr <= rd_ptr + 1'b1;

            case ({do_write, do_read})
                2'b10: fill_count <= fill_count + 1'b1;
                2'b01: fill_count <= fill_count - 1'b1;
                default: fill_count <= fill_count;
            endcase
        end
    end

    assign rd_data             = mem[rd_ptr];
    assign full                = (fill_count == DEPTH);
    assign empty               = (fill_count == 0);
    assign count               = fill_count;
    assign at_or_above_trigger = (fill_count >= trigger_level);
endmodule
