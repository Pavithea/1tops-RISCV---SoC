
`timescale 1ns/1ps

module axi_random_memory (
    input  logic        clk,
    input  logic        rst,

    // Write address channel
    input  logic [31:0] awaddr,
    input  logic        awvalid,
    output logic        awready,

    // Write data channel
    input  logic [31:0] wdata,
    input  logic [3:0]  wstrb,
    input  logic        wvalid,
    output logic        wready,

    // Write response channel
    output logic [1:0]  bresp,
    output logic        bvalid,
    input  logic        bready,

    // Read address channel
    input  logic [31:0] araddr,
    input  logic        arvalid,
    output logic        arready,

    // Read response channel
    output logic [31:0] rdata,
    output logic [1:0]  rresp,
    output logic        rvalid,
    input  logic        rready
);

    // ------------------------------------------------
    // Memory storage: 256 KiB
    // ------------------------------------------------

    localparam MEM_WORDS = 65536;

    logic [31:0] mem [0:MEM_WORDS-1];

    // ------------------------------------------------
    // Configurable delay parameters
    // ------------------------------------------------

    integer max_grant;
    integer max_resp;

    initial begin
        if (!$value$plusargs("MAX_GRANT=%d", max_grant))
            max_grant = 0;

        if (!$value$plusargs("MAX_RESP=%d", max_resp))
            max_resp = 0;

        if (max_grant < 0 || max_resp < 0)
            $fatal(1, "Negative delay configuration");

        $display("[MEM] MAX_GRANT = %0d", max_grant);
        $display("[MEM] MAX_RESP  = %0d", max_resp);
    end

    // ------------------------------------------------
    // Random delay generation
    // ------------------------------------------------

    function automatic integer grant_delay();
        return $urandom_range(max_grant, 0);
    endfunction

    function automatic integer response_delay();
        return $urandom_range(max_resp, 0);
    endfunction

    // ------------------------------------------------
    // Read channel
    // ------------------------------------------------

    typedef enum logic [1:0] {
        RD_IDLE,
        RD_GRANT,
        RD_DELAY,
        RD_RESPONSE
    } read_state_t;

    read_state_t rd_state;

    integer rd_count;
    logic [31:0] saved_araddr;

    always @(posedge clk) begin

        if (rst) begin
            rd_state     <= RD_IDLE;
            arready      <= 0;
            rvalid       <= 0;
            rdata        <= 0;
            rresp        <= 0;
            rd_count     <= 0;
            saved_araddr <= 0;
        end

        else begin

            case (rd_state)

                RD_IDLE: begin
                    if (arvalid) begin
                        rd_count <= grant_delay();
                        rd_state <= RD_GRANT;
                    end
                end

                RD_GRANT: begin

                    if (arvalid && arready) begin
                        saved_araddr <= araddr;
                        arready      <= 0;
                        rd_count     <= response_delay();
                        rd_state     <= RD_DELAY;

                        if ($test$plusargs("AXI_TRACE")) $display("[%0t] AR handshake: %h",
                                 $time, araddr);
                    end

                    else if (rd_count == 0)
                        arready <= 1;

                    else
                        rd_count <= rd_count - 1;
                end

                RD_DELAY: begin

                    if (rd_count == 0) begin

                        if ((saved_araddr >> 2) < MEM_WORDS) begin
                            rdata <= mem[saved_araddr >> 2];
                            rresp <= 2'b00;
                        end
                        else begin
                            rdata <= 0;
                            rresp <= 2'b11;
                        end

                        rvalid   <= 1;
                        rd_state <= RD_RESPONSE;
                    end

                    else
                        rd_count <= rd_count - 1;
                end

                RD_RESPONSE: begin

                    if (rvalid && rready) begin
                        rvalid   <= 0;
                        rd_state <= RD_IDLE;

                        if ($test$plusargs("AXI_TRACE")) $display("[%0t] R handshake: %h",
                                 $time, rdata);
                    end
                end

                default: rd_state <= RD_IDLE;

            endcase
        end
    end

    // ------------------------------------------------
    // Independent write address and data channels
    // ------------------------------------------------

    logic aw_pending;
    logic w_pending;

    logic aw_waiting;
    logic w_waiting;

    logic [31:0] saved_awaddr;
    logic [31:0] saved_wdata;
    logic [3:0]  saved_wstrb;

    integer aw_count;
    integer w_count;
    integer b_count;

    logic write_response_pending;

    integer i;

    always @(posedge clk) begin

        if (rst) begin
            awready <= 0;
            wready  <= 0;
            bvalid  <= 0;
            bresp   <= 0;

            aw_pending <= 0;
            w_pending  <= 0;

            aw_waiting <= 0;
            w_waiting  <= 0;

            aw_count <= 0;
            w_count  <= 0;
            b_count  <= 0;

            saved_awaddr <= 0;
            saved_wdata  <= 0;
            saved_wstrb  <= 0;

            write_response_pending <= 0;
        end

        else begin

            // Write address acceptance

            if (!aw_pending &&
                !write_response_pending && !bvalid) begin

                if (awvalid && !aw_waiting) begin
                    aw_count   <= grant_delay();
                    aw_waiting <= 1;
                end

                else if (aw_waiting) begin

                    if (awvalid && awready) begin
                        saved_awaddr <= awaddr;
                        aw_pending   <= 1;
                        aw_waiting   <= 0;
                        awready      <= 0;

                        if ($test$plusargs("AXI_TRACE")) $display("[%0t] AW handshake: %h",
                                 $time, awaddr);
                    end

                    else if (aw_count == 0)
                        awready <= 1;

                    else
                        aw_count <= aw_count - 1;
                end
            end

            // Write data acceptance

            if (!w_pending &&
                !write_response_pending && !bvalid) begin

                if (wvalid && !w_waiting) begin
                    w_count   <= grant_delay();
                    w_waiting <= 1;
                end

                else if (w_waiting) begin

                    if (wvalid && wready) begin
                        saved_wdata <= wdata;
                        saved_wstrb <= wstrb;
                        w_pending   <= 1;
                        w_waiting   <= 0;
                        wready      <= 0;

                        if ($test$plusargs("AXI_TRACE")) $display("[%0t] W handshake: %h",
                                 $time, wdata);
                    end

                    else if (w_count == 0)
                        wready <= 1;

                    else
                        w_count <= w_count - 1;
                end
            end

            // Commit write only after both handshakes

            if (aw_pending && w_pending &&
                !write_response_pending && !bvalid) begin

                if ((saved_awaddr >> 2) < MEM_WORDS) begin

                    for (i = 0; i < 4; i = i + 1) begin

                        if (saved_wstrb[i])
                            mem[saved_awaddr >> 2][8*i +: 8]
                                <= saved_wdata[8*i +: 8];

                    end

                    bresp <= 2'b00;
                end
                else
                    bresp <= 2'b11;

                aw_pending <= 0;
                w_pending  <= 0;

                b_count <= response_delay();

                write_response_pending <= 1;

                if ($test$plusargs("AXI_TRACE")) $display("[%0t] WRITE: addr=%h data=%h strb=%b",
                         $time, saved_awaddr,
                         saved_wdata, saved_wstrb);
            end

            // Random write response delay

            if (write_response_pending) begin

                if (b_count == 0) begin
                    bvalid <= 1;
                    write_response_pending <= 0;
                end

                else
                    b_count <= b_count - 1;
            end

            // Complete write response handshake

            if (bvalid && bready) begin
                bvalid <= 0;

                if ($test$plusargs("AXI_TRACE")) $display("[%0t] B handshake", $time);
            end

        end
    end

endmodule

