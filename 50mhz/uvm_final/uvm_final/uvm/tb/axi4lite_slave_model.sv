
`ifndef AXI4LITE_SLAVE_MODEL_SV
`define AXI4LITE_SLAVE_MODEL_SV

module axi4lite_slave_model (
    axi4lite_if.SLAVE axi
);

    // Simple 64-word memory
    logic [31:0] mem [0:63];

    // Write channel storage
    logic aw_pending;
    logic w_pending;

    logic [31:0] saved_awaddr;
    logic [31:0] saved_wdata;
    logic [3:0]  saved_wstrb;

    integer i;

    // AXI READY signals
    assign axi.AWREADY = !aw_pending && !axi.BVALID;
    assign axi.WREADY  = !w_pending  && !axi.BVALID;
    assign axi.ARREADY = !axi.RVALID;

    // Slave response logic
    always_ff @(posedge axi.ACLK or negedge axi.ARESETn) begin

        if (!axi.ARESETn) begin

            aw_pending  <= 1'b0;
            w_pending   <= 1'b0;

            saved_awaddr <= 32'b0;
            saved_wdata  <= 32'b0;
            saved_wstrb  <= 4'b0;

            axi.BVALID <= 1'b0;
            axi.BRESP  <= 2'b00;

            axi.RVALID <= 1'b0;
            axi.RDATA  <= 32'b0;
            axi.RRESP  <= 2'b00;

            for (i = 0; i < 64; i = i + 1)
                mem[i] <= 32'b0;

        end
        else begin

            // Capture write address
            if (axi.AWVALID && axi.AWREADY) begin
                saved_awaddr <= axi.AWADDR;
                aw_pending   <= 1'b1;
            end

            // Capture write data
            if (axi.WVALID && axi.WREADY) begin
                saved_wdata <= axi.WDATA;
                saved_wstrb <= axi.WSTRB;
                w_pending   <= 1'b1;
            end

            // Complete write after address and data are captured
            if (aw_pending && w_pending && !axi.BVALID) begin

                if (saved_wstrb[0])
                    mem[saved_awaddr[7:2]][7:0]
                        <= saved_wdata[7:0];

                if (saved_wstrb[1])
                    mem[saved_awaddr[7:2]][15:8]
                        <= saved_wdata[15:8];

                if (saved_wstrb[2])
                    mem[saved_awaddr[7:2]][23:16]
                        <= saved_wdata[23:16];

                if (saved_wstrb[3])
                    mem[saved_awaddr[7:2]][31:24]
                        <= saved_wdata[31:24];

                axi.BVALID <= 1'b1;
                axi.BRESP  <= 2'b00;

                aw_pending <= 1'b0;
                w_pending  <= 1'b0;
            end

            // Write response handshake
            if (axi.BVALID && axi.BREADY)
                axi.BVALID <= 1'b0;

            // Read address handshake
            if (axi.ARVALID && axi.ARREADY) begin

                axi.RDATA  <= mem[axi.ARADDR[7:2]];
                axi.RVALID <= 1'b1;
                axi.RRESP  <= 2'b00;

            end

            // Read response handshake
            if (axi.RVALID && axi.RREADY)
                axi.RVALID <= 1'b0;

        end

    end

endmodule

`endif

