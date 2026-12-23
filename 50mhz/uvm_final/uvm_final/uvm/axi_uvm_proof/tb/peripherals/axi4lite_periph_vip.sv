`ifndef AXI4LITE_PERIPH_VIP_SV
`define AXI4LITE_PERIPH_VIP_SV

module axi4lite_periph_vip #(
    parameter logic [31:0] BASE_ADDR    = 32'h0001_0000,
    parameter logic [31:0] ADDR_MASK    = 32'h0000_00FF,
    parameter int          WAIT_CYCLES  = 0
)(
    input  logic        aclk,
    input  logic        aresetn,

    // AXI4-Lite Write Address
    input  logic        awvalid,
    output logic        awready,
    input  logic [31:0] awaddr,

    // AXI4-Lite Write Data
    input  logic        wvalid,
    output logic        wready,
    input  logic [31:0] wdata,
    input  logic [3:0]  wstrb,

    // AXI4-Lite Write Response
    output logic        bvalid,
    input  logic        bready,
    output logic [1:0]  bresp,

    // AXI4-Lite Read Address
    input  logic        arvalid,
    output logic        arready,
    input  logic [31:0] araddr,

    // AXI4-Lite Read Data
    output logic        rvalid,
    input  logic        rready,
    output logic [31:0] rdata,
    output logic [1:0]  rresp,

    // Interrupt outputs for IRQ VIP
    input  logic [3:0]  irq_sources,
    output logic        irq_out
);

    localparam logic [1:0] RESP_OKAY   = 2'b00;
    localparam logic [1:0] RESP_SLVERR = 2'b10;
    localparam logic [1:0] RESP_DECERR = 2'b11;

    // Example register offsets relative to BASE_ADDR:
    // 0x00: CTRL (RW)
    // 0x04: STATUS (RO)
    // 0x08: IRQ_EN (RW)
    // 0x0C: IRQ_STATUS (W1C)
    // 0x10..0x3C: SCRATCH RAM (RW, byte-strobe aware)
    logic [31:0] reg_ctrl;
    logic [31:0] reg_irq_en;
    logic [31:0] reg_irq_status;
    logic [31:0] scratch_mem [0:15];

    // Error injection controls (can be driven by test/plusargs or hierarchy)
    bit inject_slverr_wr;
    bit inject_slverr_rd;

    logic        aw_captured;
    logic [31:0] aw_addr_q;
    logic        w_captured;
    logic [31:0] w_data_q;
    logic [3:0]  w_strb_q;

    function automatic bit in_range(input logic [31:0] addr);
        return ((addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK));
    endfunction

    function automatic logic [31:0] apply_wstrb(
        input logic [31:0] old_val,
        input logic [31:0] new_val,
        input logic [3:0]  strb
    );
        logic [31:0] out_val;
        out_val = old_val;
        if (strb[0]) out_val[7:0]   = new_val[7:0];
        if (strb[1]) out_val[15:8]  = new_val[15:8];
        if (strb[2]) out_val[23:16] = new_val[23:16];
        if (strb[3]) out_val[31:24] = new_val[31:24];
        return out_val;
    endfunction

    assign irq_out = |(reg_irq_status & reg_irq_en);

    initial begin
        inject_slverr_wr = 1'b0;
        inject_slverr_rd = 1'b0;
        void'($value$plusargs("INJECT_SLVERR_WR=%b", inject_slverr_wr));
        void'($value$plusargs("INJECT_SLVERR_RD=%b", inject_slverr_rd));
    end

    // Write channel FSM
    always_ff @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            awready        <= 1'b0;
            wready         <= 1'b0;
            bvalid         <= 1'b0;
            bresp          <= RESP_OKAY;
            aw_captured    <= 1'b0;
            w_captured     <= 1'b0;
            aw_addr_q      <= '0;
            w_data_q       <= '0;
            w_strb_q       <= '0;
            reg_ctrl       <= '0;
            reg_irq_en     <= '0;
            reg_irq_status <= '0;
            for (int i = 0; i < 16; i++) scratch_mem[i] <= '0;
        end else begin
            // Latch external interrupt sources (W1C cleared on write to 0x0C)
            reg_irq_status <= reg_irq_status | {28'd0, irq_sources};

            awready <= (!aw_captured && !bvalid);
            wready  <= (!w_captured  && !bvalid);

            if (awvalid && awready) begin
                aw_addr_q   <= awaddr;
                aw_captured <= 1'b1;
            end

            if (wvalid && wready) begin
                w_data_q   <= wdata;
                w_strb_q   <= wstrb;
                w_captured <= 1'b1;
            end

            if (aw_captured && w_captured && !bvalid) begin
                logic [31:0] offset;
                offset = aw_addr_q - BASE_ADDR;

                if (!in_range(aw_addr_q)) begin
                    bresp <= RESP_DECERR;
                end else if (inject_slverr_wr || (offset == 32'h04)) begin
                    // Offset 0x04 is RO -> SLVERR on write
                    bresp <= RESP_SLVERR;
                end else begin
                    bresp <= RESP_OKAY;
                    case (offset)
                        32'h00: reg_ctrl       <= apply_wstrb(reg_ctrl, w_data_q, w_strb_q);
                        32'h08: reg_irq_en     <= apply_wstrb(reg_irq_en, w_data_q, w_strb_q);
                        32'h0C: reg_irq_status <= reg_irq_status & ~(apply_wstrb(32'h0, w_data_q, w_strb_q));
                        default: begin
                            if ((offset >= 32'h10) && (offset <= 32'h4C) && (offset[1:0] == 2'b00)) begin
                                int idx;
                                idx = (offset - 32'h10) >> 2;
                                scratch_mem[idx] <= apply_wstrb(scratch_mem[idx], w_data_q, w_strb_q);
                            end else begin
                                bresp <= RESP_SLVERR;
                            end
                        end
                    endcase
                end

                bvalid      <= 1'b1;
                aw_captured <= 1'b0;
                w_captured  <= 1'b0;
            end else if (bvalid && bready) begin
                bvalid <= 1'b0;
            end
        end
    end

    // Read channel FSM
    always_ff @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            arready <= 1'b0;
            rvalid  <= 1'b0;
            rdata   <= '0;
            rresp   <= RESP_OKAY;
        end else begin
            arready <= (!rvalid);

            if (arvalid && arready) begin
                logic [31:0] offset;
                offset = araddr - BASE_ADDR;

                if (!in_range(araddr)) begin
                    rdata <= 32'hDEAD_DEAD;
                    rresp <= RESP_DECERR;
                end else if (inject_slverr_rd) begin
                    rdata <= 32'hBAD0_BAD0;
                    rresp <= RESP_SLVERR;
                end else begin
                    rresp <= RESP_OKAY;
                    case (offset)
                        32'h00: rdata <= reg_ctrl;
                        32'h04: rdata <= {31'd0, irq_out};
                        32'h08: rdata <= reg_irq_en;
                        32'h0C: rdata <= reg_irq_status;
                        default: begin
                            if ((offset >= 32'h10) && (offset <= 32'h4C) && (offset[1:0] == 2'b00)) begin
                                int idx;
                                idx = (offset - 32'h10) >> 2;
                                rdata <= scratch_mem[idx];
                            end else begin
                                rdata <= 32'h0;
                                rresp <= RESP_SLVERR;
                            end
                        end
                    endcase
                end

                rvalid <= 1'b1;
            end else if (rvalid && rready) begin
                rvalid <= 1'b0;
            end
        end
    end

endmodule
`endif
