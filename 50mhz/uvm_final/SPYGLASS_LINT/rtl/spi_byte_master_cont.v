/*`timescale 1ns/1fs

// ============================================================================
// Module : spi_byte_master_cont
// Purpose:
//   One-byte SPI mode-0 transfer engine without chip-select control.
//   A parent boot-loader keeps CS# low across command/address/data bytes.
//   MOSI changes on falling SCLK, MISO is sampled on rising SCLK.
// ============================================================================

module spi_byte_master_cont (
    input             clk,
    input             rst,
    input             start,
    input      [ 7:0] tx_data,
    input      [15:0] clk_div,
    output reg [ 7:0] rx_data,
    output reg        busy,
    output reg        done,
    output reg        spi_sclk,
    output reg        spi_mosi,
    input             spi_miso
);

    localparam ST_IDLE  = 2'd0;
    localparam ST_TRANS = 2'd1;
    localparam ST_DONE  = 2'd2;

    reg [1:0]  state;
    reg [7:0]  shift_tx;
    reg [7:0]  shift_rx;
    reg [3:0]  bit_cnt;
    reg [15:0] clk_cnt;
    wire [15:0] div_eff = (clk_div == 16'd0) ? 16'd1 : clk_div;

    always @(posedge clk) begin
        if (rst) begin
            state    <= ST_IDLE;
            rx_data  <= 8'h00;
            busy     <= 1'b0;
            done     <= 1'b0;
            spi_sclk <= 1'b0;
            spi_mosi <= 1'b0;
            shift_tx <= 8'h00;
            shift_rx <= 8'h00;
            bit_cnt  <= 4'd0;
            clk_cnt  <= 16'd0;
        end
        else begin
            done <= 1'b0;

            case (state)
                ST_IDLE: begin
                    busy     <= 1'b0;
                    spi_sclk <= 1'b0;
                    clk_cnt  <= 16'd0;
                    if (start) begin
                        busy     <= 1'b1;
                        shift_tx <= tx_data;
                        shift_rx <= 8'h00;
                        bit_cnt  <= 4'd7;
                        spi_mosi <= tx_data[7];
                        state    <= ST_TRANS;
                    end
                end

                ST_TRANS: begin
                    busy <= 1'b1;
                    if (clk_cnt == (div_eff - 16'd1)) begin
                        clk_cnt  <= 16'd0;
                        spi_sclk <= ~spi_sclk;

                        // Old SCLK=0 means this transition is rising edge.
                        if (spi_sclk == 1'b0) begin
                            shift_rx[bit_cnt] <= spi_miso;
                            if (bit_cnt == 4'd0) begin
                                rx_data <= {shift_rx[7:1], spi_miso};
                                state   <= ST_DONE;
                            end
                        end
                        else begin
                            // Falling edge: prepare next MOSI bit.
                            if (bit_cnt != 4'd0) begin
                                bit_cnt  <= bit_cnt - 4'd1;
                                spi_mosi <= shift_tx[bit_cnt - 4'd1];
                            end
                        end
                    end
                    else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                ST_DONE: begin
                    busy     <= 1'b0;
                    done     <= 1'b1;
                    spi_sclk <= 1'b0;
                    state    <= ST_IDLE;
                end

                default: begin
                    state <= ST_IDLE;
                end
            endcase
        end
    end

endmodule*/

`timescale 1ns/1fs

// ============================================================================
// Module : spi_byte_master_cont
// Purpose:
//   One-byte SPI mode-0 transfer engine without chip-select control.
//   A parent boot-loader keeps CS# low across command/address/data bytes.
//   MOSI changes on falling SCLK, MISO is sampled on rising SCLK.
// ============================================================================

module spi_byte_master_cont (
    input             clk,
    input             rst,
    input             start,
    input      [ 7:0] tx_data,
    input      [15:0] clk_div,
    output reg [ 7:0] rx_data,
    output reg        busy,
    output reg        done,
    output reg        spi_sclk,
    output reg        spi_mosi,
    input             spi_miso
);

    localparam ST_IDLE  = 2'd0;
    localparam ST_TRANS = 2'd1;
    localparam ST_DONE  = 2'd2;

    reg [1:0]  state;
    reg [1:0]  next_state;
    reg [7:0]  shift_tx;
    reg [7:0]  shift_rx;
    reg [3:0]  bit_cnt;
    reg [15:0] clk_cnt;
    wire [15:0] div_eff = (clk_div == 16'd0) ? 16'd1 : clk_div;

    // ------------------------------------------------------------------------
    // FSM combinational next-state logic.
    // ------------------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            ST_IDLE: begin
                if (start)
                    next_state = ST_TRANS;
            end

            ST_TRANS: begin
                // Old SCLK=0 identifies the rising edge. MISO is sampled
                // on this edge; the final bit completes the byte transfer.
                if ((clk_cnt == (div_eff - 16'd1)) &&
                    (spi_sclk == 1'b0) &&
                    (bit_cnt == 4'd0))
                    next_state = ST_DONE;
            end

            ST_DONE: begin
                next_state = ST_IDLE;
            end

            default: begin
                next_state = ST_IDLE;
            end
        endcase
    end

    // Dedicated sequential FSM state register.
    always @(posedge clk) begin
        if (rst)
            state <= ST_IDLE;
        else
            state <= next_state;
    end

    always @(posedge clk) begin
        if (rst) begin
            rx_data  <= 8'h00;
            busy     <= 1'b0;
            done     <= 1'b0;
            spi_sclk <= 1'b0;
            spi_mosi <= 1'b0;
            shift_tx <= 8'h00;
            shift_rx <= 8'h00;
            bit_cnt  <= 4'd0;
            clk_cnt  <= 16'd0;
        end
        else begin
            done <= 1'b0;

            case (state)
                ST_IDLE: begin
                    busy     <= 1'b0;
                    spi_sclk <= 1'b0;
                    clk_cnt  <= 16'd0;
                    if (start) begin
                        busy     <= 1'b1;
                        shift_tx <= tx_data;
                        shift_rx <= 8'h00;
                        bit_cnt  <= 4'd7;
                        spi_mosi <= tx_data[7];
                    end
                end

                ST_TRANS: begin
                    busy <= 1'b1;
                    if (clk_cnt == (div_eff - 16'd1)) begin
                        clk_cnt  <= 16'd0;
                        spi_sclk <= ~spi_sclk;

                        // Old SCLK=0 means this transition is rising edge.
                        if (spi_sclk == 1'b0) begin
                            shift_rx[bit_cnt] <= spi_miso;
                            if (bit_cnt == 4'd0) begin
                                rx_data <= {shift_rx[7:1], spi_miso};
                            end
                        end
                        else begin
                            // Falling edge: prepare next MOSI bit.
                            if (bit_cnt != 4'd0) begin
                                bit_cnt  <= bit_cnt - 4'd1;
                                spi_mosi <= shift_tx[bit_cnt - 4'd1];
                            end
                        end
                    end
                    else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                ST_DONE: begin
                    busy     <= 1'b0;
                    done     <= 1'b1;
                    spi_sclk <= 1'b0;
                end

                default: begin
                end
            endcase
        end
    end

endmodule
