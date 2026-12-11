`timescale 1ns/1fs

// ============================================================================
// Module : apb_plic
// Purpose:
//   Compact single-context, five-source RISC-V PLIC implementation.
//
// Implemented interrupt sources:
//   ID 0 : Reserved / does not exist
//   ID 1 : GPIO
//   ID 2 : General timer
//   ID 3 : UART0
//   ID 4 : UART1
//   ID 5 : SPI peripheral
//
// PLIC base address:
//   0x1000_6000
//
// Standard RISC-V PLIC offsets:
//
//   +0x000000 : Source 0 priority (reserved, reads zero)
//   +0x000004 : Source 1 priority
//   +0x000008 : Source 2 priority
//   +0x00000C : Source 3 priority
//   +0x000010 : Source 4 priority
//   +0x000014 : Source 5 priority
//
//   +0x001000 : Pending bits 0..31
//
//   +0x002000 : Context-0 enable bits 0..31
//
//   +0x200000 : Context-0 priority threshold
//   +0x200004 : Context-0 claim / complete
//
// Priority implementation:
//   - APB/MMIO registers remain 32-bit.
//   - Only priority bits [2:0] are implemented.
//   - Priority range = 0..7.
//   - Priority 0 means "never interrupt".
//   - Unsupported upper bits read as zero.
//
// Claim semantics:
//   - Claim arbitration ignores threshold.
//   - Highest priority pending + enabled interrupt wins.
//   - Lower interrupt ID wins equal-priority ties.
//   - Successful claim atomically clears its pending bit.
//
// Notification semantics:
//   - machine_external_irq requires priority > threshold.
//
// Completion semantics:
//   - Write interrupt ID to CLAIM/COMPLETE register.
//   - Completion is accepted only if that source is enabled.
// ============================================================================

module apb_plic #(
    parameter [31:0] BASE_ADDR = 32'h1000_6000
)(
    input             clk,
    input             rst,

    // APB4
    input             PSEL,
    input             PENABLE,
    input             PWRITE,
    input      [31:0] PADDR,
    input      [31:0] PWDATA,
    input      [ 3:0] PSTRB,

    output reg [31:0] PRDATA,
    output            PREADY,
    output            PSLVERR,

    // Interrupt sources
    input             gpio_irq,
    input             timer_irq,
    input             uart0_irq,
    input             uart1_irq,
    input             spi_irq,

    // Machine external interrupt notification
    output            machine_external_irq
);

    // ========================================================================
    // Standard PLIC register offsets
    // ========================================================================

    localparam [31:0] PRIORITY0_OFFSET = 32'h0000_0000;
    localparam [31:0] PRIORITY1_OFFSET = 32'h0000_0004;
    localparam [31:0] PRIORITY2_OFFSET = 32'h0000_0008;
    localparam [31:0] PRIORITY3_OFFSET = 32'h0000_000C;
    localparam [31:0] PRIORITY4_OFFSET = 32'h0000_0010;
    localparam [31:0] PRIORITY5_OFFSET = 32'h0000_0014;

    localparam [31:0] PENDING_OFFSET   = 32'h0000_1000;
    localparam [31:0] ENABLE_OFFSET    = 32'h0000_2000;

    localparam [31:0] THRESHOLD_OFFSET = 32'h0020_0000;
    localparam [31:0] CLAIM_OFFSET     = 32'h0020_0004;

    // Interrupt IDs 1..5 implemented.
    localparam [31:0] SOURCE_MASK      = 32'h0000_003E;


    // ========================================================================
    // Priority registers
    //
    // Three priority bits are implemented:
    //
    // 0 = never interrupt
    // 1 = lowest active priority
    // ...
    // 7 = highest implemented priority
    // ========================================================================

    reg [2:0] priority1_reg;
    reg [2:0] priority2_reg;
    reg [2:0] priority3_reg;
    reg [2:0] priority4_reg;
    reg [2:0] priority5_reg;


    // ========================================================================
    // PLIC state
    // ========================================================================

    reg [31:0] pending_reg;
    reg [31:0] enable_reg;

    reg [2:0] threshold_reg;

    // Models gateway service state for the five project interrupt sources.
    reg [31:0] in_service_reg;

    reg [31:0] pending_next;
    reg [31:0] in_service_next;


    // ========================================================================
    // Address decode
    // ========================================================================

    wire [31:0] addr_offset =
    (PADDR >= BASE_ADDR) ?
        (PADDR - BASE_ADDR) :
        32'hFFFF_FFFF;


    // Low PLIC region:
    //
    // BASE + 0x000000 .. BASE + 0x002FFF
    //
    wire low_region =
        (PADDR >= BASE_ADDR) &&
        (PADDR < (BASE_ADDR + 32'h0000_3000));


    // Context-0 region:
    //
    // BASE + 0x200000 .. BASE + 0x200007
    //
    wire context0_region =
        (PADDR >= (BASE_ADDR + 32'h0020_0000)) &&
        (PADDR <  (BASE_ADDR + 32'h0020_0008));


    wire addr_in_range =
        low_region ||
        context0_region;


    wire valid_offset =
        (addr_offset == PRIORITY0_OFFSET) ||
        (addr_offset == PRIORITY1_OFFSET) ||
        (addr_offset == PRIORITY2_OFFSET) ||
        (addr_offset == PRIORITY3_OFFSET) ||
        (addr_offset == PRIORITY4_OFFSET) ||
        (addr_offset == PRIORITY5_OFFSET) ||
        (addr_offset == PENDING_OFFSET)   ||
        (addr_offset == ENABLE_OFFSET)    ||
        (addr_offset == THRESHOLD_OFFSET) ||
        (addr_offset == CLAIM_OFFSET);


    // ========================================================================
    // APB transfer qualification
    // ========================================================================

    wire apb_access =
        PSEL &&
        PENABLE;


    wire apb_write =
        apb_access &&
        PWRITE &&
        !PSLVERR;


    assign PREADY = 1'b1;


    assign PSLVERR =
        apb_access &&
        (!addr_in_range || !valid_offset);


    // ========================================================================
    // Claim transfer
    //
    // A claim occurs only on the completed APB read access.
    // ========================================================================

    wire claim_read =
        apb_access &&
        !PWRITE &&
        !PSLVERR &&
        (addr_offset == CLAIM_OFFSET);


    // ========================================================================
    // Completion transfer
    // ========================================================================

    wire complete_write =
        apb_write &&
        (addr_offset == CLAIM_OFFSET) &&
        PSTRB[0];


    wire [2:0] complete_id =
        PWDATA[2:0];


    // ========================================================================
    // 32-bit PSTRB helper
    //
    // Used for ENABLE.
    // ========================================================================

    function [31:0] merge_pstrb;

        input [31:0] old_data;
        input [31:0] new_data;
        input [ 3:0] strb;

        begin

            merge_pstrb = old_data;

            if (strb[0])
                merge_pstrb[7:0] =
                    new_data[7:0];

            if (strb[1])
                merge_pstrb[15:8] =
                    new_data[15:8];

            if (strb[2])
                merge_pstrb[23:16] =
                    new_data[23:16];

            if (strb[3])
                merge_pstrb[31:24] =
                    new_data[31:24];

        end

    endfunction


    // ========================================================================
    // CLAIM ARBITRATION
    //
    // IMPORTANT:
    // Threshold is NOT considered here.
    //
    // Conditions:
    //
    //   pending
    //     &&
    //   enabled
    //     &&
    //   priority > current best priority
    //
    // Starting best priority = 0 automatically excludes priority-zero
    // sources.
    //
    // Strict ">" means an equal-priority later source cannot replace an
    // earlier source, therefore lower source ID wins ties.
    // ========================================================================

    reg [2:0] claim_irq_id;
    reg [2:0] claim_priority;


    always @(*) begin

        claim_irq_id   = 3'd0;
        claim_priority = 3'd0;


        // ------------------------------------------------------------
        // Source 1 : GPIO
        // ------------------------------------------------------------

        if (pending_reg[1] &&
            enable_reg[1] &&
            (priority1_reg > claim_priority)) begin

            claim_irq_id   = 3'd1;
            claim_priority = priority1_reg;

        end


        // ------------------------------------------------------------
        // Source 2 : General timer
        // ------------------------------------------------------------

        if (pending_reg[2] &&
            enable_reg[2] &&
            (priority2_reg > claim_priority)) begin

            claim_irq_id   = 3'd2;
            claim_priority = priority2_reg;

        end


        // ------------------------------------------------------------
        // Source 3 : UART0
        // ------------------------------------------------------------

        if (pending_reg[3] &&
            enable_reg[3] &&
            (priority3_reg > claim_priority)) begin

            claim_irq_id   = 3'd3;
            claim_priority = priority3_reg;

        end


        // ------------------------------------------------------------
        // Source 4 : UART1
        // ------------------------------------------------------------

        if (pending_reg[4] &&
            enable_reg[4] &&
            (priority4_reg > claim_priority)) begin

            claim_irq_id   = 3'd4;
            claim_priority = priority4_reg;

        end


        // ------------------------------------------------------------
        // Source 5 : SPI
        // ------------------------------------------------------------

        if (pending_reg[5] &&
            enable_reg[5] &&
            (priority5_reg > claim_priority)) begin

            claim_irq_id   = 3'd5;
            claim_priority = priority5_reg;

        end

    end


    // ========================================================================
    // EXTERNAL INTERRUPT NOTIFICATION
    //
    // Threshold applies ONLY here.
    //
    // priority <= threshold : notification masked
    // priority >  threshold : notification asserted
    //
    // Claim remains possible even while notification is masked.
    // ========================================================================

    wire irq1_eligible =
        pending_reg[1] &&
        enable_reg[1] &&
        (priority1_reg > threshold_reg);

    wire irq2_eligible =
        pending_reg[2] &&
        enable_reg[2] &&
        (priority2_reg > threshold_reg);

    wire irq3_eligible =
        pending_reg[3] &&
        enable_reg[3] &&
        (priority3_reg > threshold_reg);

    wire irq4_eligible =
        pending_reg[4] &&
        enable_reg[4] &&
        (priority4_reg > threshold_reg);

    wire irq5_eligible =
        pending_reg[5] &&
        enable_reg[5] &&
        (priority5_reg > threshold_reg);

    assign machine_external_irq =
        irq1_eligible |
        irq2_eligible |
        irq3_eligible |
        irq4_eligible |
        irq5_eligible;


    // ========================================================================
    // APB read mux
    // ========================================================================

    always @(*) begin

        PRDATA = 32'h0000_0000;


        if (PSEL &&
            !PWRITE &&
            addr_in_range) begin

            case (addr_offset)

                // ------------------------------------------------------------
                // Source 0 does not exist.
                // ------------------------------------------------------------

                PRIORITY0_OFFSET:
                    PRDATA = 32'h0000_0000;


                // ------------------------------------------------------------
                // Priority registers
                // ------------------------------------------------------------

                PRIORITY1_OFFSET:
                    PRDATA =
                        {29'd0, priority1_reg};

                PRIORITY2_OFFSET:
                    PRDATA =
                        {29'd0, priority2_reg};

                PRIORITY3_OFFSET:
                    PRDATA =
                        {29'd0, priority3_reg};

                PRIORITY4_OFFSET:
                    PRDATA =
                        {29'd0, priority4_reg};

                PRIORITY5_OFFSET:
                    PRDATA =
                        {29'd0, priority5_reg};


                // ------------------------------------------------------------
                // Pending
                // ------------------------------------------------------------

                PENDING_OFFSET:
                    PRDATA =
                        pending_reg &
                        SOURCE_MASK;


                // ------------------------------------------------------------
                // Context-0 enable
                // ------------------------------------------------------------

                ENABLE_OFFSET:
                    PRDATA =
                        enable_reg &
                        SOURCE_MASK;


                // ------------------------------------------------------------
                // Context-0 threshold
                // ------------------------------------------------------------

                THRESHOLD_OFFSET:
                    PRDATA =
                        {29'd0, threshold_reg};


                // ------------------------------------------------------------
                // Context-0 claim
                //
                // Threshold is intentionally ignored.
                // ------------------------------------------------------------

                CLAIM_OFFSET:
                    PRDATA =
                        {29'd0, claim_irq_id};


                default:
                    PRDATA =
                        32'h0000_0000;

            endcase
        end

    end


    // ========================================================================
    // Pending / gateway-service next-state logic
    // ========================================================================

    always @(*) begin

        pending_next    =
            pending_reg;

        in_service_next =
            in_service_reg;


        // ====================================================================
        // Interrupt requests
        //
        // A source already in service cannot produce another request until
        // completion.
        // ====================================================================

        if (gpio_irq &&
            !in_service_reg[1])

            pending_next[1] = 1'b1;


        if (timer_irq &&
            !in_service_reg[2])

            pending_next[2] = 1'b1;


        if (uart0_irq &&
            !in_service_reg[3])

            pending_next[3] = 1'b1;


        if (uart1_irq &&
            !in_service_reg[4])

            pending_next[4] = 1'b1;


        if (spi_irq &&
            !in_service_reg[5])

            pending_next[5] = 1'b1;


        // ====================================================================
        // INTERRUPT CLAIM
        //
        // APB CLAIM read:
        //
        // 1. PRDATA returns claim_irq_id.
        // 2. Corresponding pending bit is atomically cleared.
        // 3. Source is marked in service.
        //
        // Threshold does NOT participate.
        // ====================================================================

        if (claim_read &&
            (claim_irq_id != 3'd0)) begin

            pending_next[claim_irq_id] =
                1'b0;

            in_service_next[claim_irq_id] =
                1'b1;

        end


        // ====================================================================
        // Source zero is permanently nonexistent.
        // ====================================================================

        pending_next[0] =
            1'b0;

        in_service_next[0] =
            1'b0;


        pending_next =
            pending_next &
            SOURCE_MASK;

        in_service_next =
            in_service_next &
            SOURCE_MASK;


        // ====================================================================
        // INTERRUPT COMPLETION
        //
        // Completion ID does not have to equal the most recent claim.
        //
        // If that source is not currently enabled for context 0,
        // completion is ignored.
        // ====================================================================

        if (complete_write &&
            (complete_id >= 3'd1) &&
            (complete_id <= 3'd5) &&
            enable_reg[complete_id]) begin

            in_service_next[complete_id] =
                1'b0;

        end

    end


    // ========================================================================
    // Sequential state
    // ========================================================================

    always @(posedge clk) begin

        if (rst) begin

            // ------------------------------------------------------------
            // Default priorities
            // ------------------------------------------------------------

            priority1_reg <= 3'd1;
            priority2_reg <= 3'd1;
            priority3_reg <= 3'd1;
            priority4_reg <= 3'd1;
            priority5_reg <= 3'd1;


            // ------------------------------------------------------------
            // No pending interrupt after reset
            // ------------------------------------------------------------

            pending_reg <=
                32'h0000_0000;


            // ------------------------------------------------------------
            // All interrupt sources disabled for context 0
            // ------------------------------------------------------------

            enable_reg <=
                32'h0000_0000;


            // ------------------------------------------------------------
            // Threshold zero permits every non-zero priority
            // ------------------------------------------------------------

            threshold_reg <=
                3'd0;


            in_service_reg <=
                32'h0000_0000;

        end
        else begin

            pending_reg <=
                pending_next;

            in_service_reg <=
                in_service_next;


            // =================================================================
            // APB register writes
            // =================================================================

            if (apb_write) begin

                case (addr_offset)

                    // --------------------------------------------------------
                    // Source 0 priority is reserved.
                    // Writes are ignored.
                    // --------------------------------------------------------

                    PRIORITY0_OFFSET: begin
                    end


                    // --------------------------------------------------------
                    // Source 1 priority
                    // --------------------------------------------------------

                    PRIORITY1_OFFSET: begin

                        if (PSTRB[0])
                            priority1_reg <=
                                PWDATA[2:0];

                    end


                    // --------------------------------------------------------
                    // Source 2 priority
                    // --------------------------------------------------------

                    PRIORITY2_OFFSET: begin

                        if (PSTRB[0])
                            priority2_reg <=
                                PWDATA[2:0];

                    end


                    // --------------------------------------------------------
                    // Source 3 priority
                    // --------------------------------------------------------

                    PRIORITY3_OFFSET: begin

                        if (PSTRB[0])
                            priority3_reg <=
                                PWDATA[2:0];

                    end


                    // --------------------------------------------------------
                    // Source 4 priority
                    // --------------------------------------------------------

                    PRIORITY4_OFFSET: begin

                        if (PSTRB[0])
                            priority4_reg <=
                                PWDATA[2:0];

                    end


                    // --------------------------------------------------------
                    // Source 5 priority
                    // --------------------------------------------------------

                    PRIORITY5_OFFSET: begin

                        if (PSTRB[0])
                            priority5_reg <=
                                PWDATA[2:0];

                    end


                    // --------------------------------------------------------
                    // Context-0 enable
                    // --------------------------------------------------------

                    ENABLE_OFFSET: begin

                        enable_reg <=
                            merge_pstrb(
                                enable_reg,
                                PWDATA,
                                PSTRB
                            ) &
                            SOURCE_MASK;

                    end


                    // --------------------------------------------------------
                    // Context-0 threshold
                    // --------------------------------------------------------

                    THRESHOLD_OFFSET: begin

                        if (PSTRB[0])
                            threshold_reg <=
                                PWDATA[2:0];

                    end


                    // --------------------------------------------------------
                    // PENDING is read-only.
                    //
                    // CLAIM/COMPLETE writes are handled through
                    // complete_write above.
                    // --------------------------------------------------------

                    default: begin
                    end

                endcase
            end
        end
    end

endmodule
