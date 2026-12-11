
`timescale 1ns/1ps

// Machine-mode CSR file with standards-oriented Zicsr semantics.
// Implemented CSRs:
//   mstatus, misa, mie, mtvec, mstatush, mscratch, mepc, mcause, mtval,
//   mip, mvendorid, marchid, mimpid, mhartid and mconfigptr.
//
// Supported CSR instructions:
//   CSRRW, CSRRS, CSRRC, CSRRWI, CSRRSI, CSRRCI
//
// Notes:
//   - CSR address legality is checked in processor_soc.v.
//   - This block implements direct-mode mtvec redirection only.

module csr_reg (
    input             clk,
    input             rst,

    input      [31:0] wdata,
    input      [31:0] pc,

    input             timer_irq_pending,
    input             software_irq_pending,
    input             external_irq_pending,

    input             exception,
    input      [31:0] exception_cause,
    input      [31:0] exception_value,

    input             csr_rd,
    input             csr_wr,
    input             is_mret,
    input      [31:0] inst,

    output reg [31:0] rdata,
    output reg [31:0] epc,
    output reg        epc_taken,
    output            irq_taken,
    output            timer_irq_taken,
    output            software_irq_taken,
    output            external_irq_taken
);

    // ---------------------------------------------------------
    // CSR storage
    // 0 = mstatus
    // 1 = mie
    // 2 = mtvec
    // 3 = mepc
    // 4 = mcause
    // 5 = mtval
    // ---------------------------------------------------------

    reg [31:0] csr_mem [0:5];
    reg [31:0] mscratch;

    // Declare mip_value before its first use.
    wire [31:0] mip_value;
    wire [31:0] selected_irq_cause;

    // ---------------------------------------------------------
    // Constant CSR values
    // ---------------------------------------------------------

    localparam [31:0] MISA_VALUE       = 32'h00000000;
    localparam [31:0] MSTATUSH_VALUE   = 32'h00000000;

    localparam [31:0] MVENDORID_VALUE  = 32'h00000000;
    localparam [31:0] MARCHID_VALUE    = 32'h00000000;
    localparam [31:0] MIMPID_VALUE     = 32'h00000000;
    localparam [31:0] MHARTID_VALUE    = 32'h00000000;
    localparam [31:0] MCONFIGPTR_VALUE = 32'h00000000;

    // ---------------------------------------------------------
    // Instruction fields
    // ---------------------------------------------------------

    wire [11:0] csr_addr;
    wire [2:0]  csr_funct3;
    wire [4:0]  csr_rs1;
    wire [31:0] csr_zimm;

    assign csr_addr   = inst[31:20];
    assign csr_funct3 = inst[14:12];
    assign csr_rs1    = inst[19:15];
    assign csr_zimm   = {27'b0, inst[19:15]};

    // ---------------------------------------------------------
    // CSR write control and write values
    // ---------------------------------------------------------
    // ---------------------------------------------------------
    // Interrupt enable and pending logic
    // ---------------------------------------------------------

    wire global_int_en;
    wire software_int_en;
    wire timer_int_en;
    wire ext_int_en;

    wire timer_irq_take;
    wire software_irq_take;
    wire ext_irq_take;
    wire interrupt_take;

    assign global_int_en   = csr_mem[0][3];
    assign software_int_en = csr_mem[1][3];
    assign timer_int_en    = csr_mem[1][7];
    assign ext_int_en      = csr_mem[1][11];

    // mip directly reflects platform interrupt inputs.
    // MSIP = bit 3, MTIP = bit 7, MEIP = bit 11.

    assign mip_value =
        (software_irq_pending ? 32'h00000008 : 32'b0) |
        (timer_irq_pending    ? 32'h00000080 : 32'b0) |
        (external_irq_pending ? 32'h00000800 : 32'b0);

    // Interrupt priority: external > software > timer.

    assign ext_irq_take =
        external_irq_pending &&
        ext_int_en &&
        global_int_en;

    assign software_irq_take =
        software_irq_pending &&
        software_int_en &&
        global_int_en &&
        !ext_irq_take;

    assign timer_irq_take =
        timer_irq_pending &&
        timer_int_en &&
        global_int_en &&
        !ext_irq_take &&
        !software_irq_take;

    assign interrupt_take =
        ext_irq_take |
        software_irq_take |
        timer_irq_take;

    assign selected_irq_cause =
        ext_irq_take      ? 32'd11 :
        software_irq_take ? 32'd3  :
                            32'd7;

    // Synchronous exceptions have priority over interrupts.

    assign irq_taken =
        interrupt_take && !exception;

    assign external_irq_taken =
        ext_irq_take && !exception;

    assign software_irq_taken =
        software_irq_take && !exception;

    assign timer_irq_taken =
        timer_irq_take && !exception;

    // ---------------------------------------------------------
    // CSR read function
    // ---------------------------------------------------------

    function [31:0] csr_read_value;
        input [11:0] csr_addr_i;
        input [31:0] mscratch_i;
        input [31:0] mip_value_i;

        begin
            case (csr_addr_i)

                // Machine trap setup
                12'h300: csr_read_value = csr_mem[0];
                12'h301: csr_read_value = MISA_VALUE;
                12'h304: csr_read_value = csr_mem[1];
                12'h305: csr_read_value = csr_mem[2];
                12'h310: csr_read_value = MSTATUSH_VALUE;

                // Machine trap handling
                12'h340: csr_read_value = mscratch_i;
                12'h341: csr_read_value = csr_mem[3];
                12'h342: csr_read_value = csr_mem[4];
                12'h343: csr_read_value = csr_mem[5];
                12'h344: csr_read_value = mip_value_i;

                // Machine information and configuration
                12'hF11: csr_read_value = MVENDORID_VALUE;
                12'hF12: csr_read_value = MARCHID_VALUE;
                12'hF13: csr_read_value = MIMPID_VALUE;
                12'hF14: csr_read_value = MHARTID_VALUE;
                12'hF15: csr_read_value = MCONFIGPTR_VALUE;

                default: csr_read_value = 32'b0;

            endcase
        end
    endfunction

    // ---------------------------------------------------------
    // Determine whether a CSR instruction performs a write
    // ---------------------------------------------------------

    function csr_write_enable_effective;
        input [2:0] funct3_i;
        input [4:0] rs1_i;

        begin
            case (funct3_i)

                3'b001: csr_write_enable_effective = 1'b1;
                3'b010: csr_write_enable_effective = (rs1_i != 5'd0);
                3'b011: csr_write_enable_effective = (rs1_i != 5'd0);

                3'b101: csr_write_enable_effective = 1'b1;
                3'b110: csr_write_enable_effective = (rs1_i != 5'd0);
                3'b111: csr_write_enable_effective = (rs1_i != 5'd0);

                default: csr_write_enable_effective = 1'b0;

            endcase
        end
    endfunction

    // ---------------------------------------------------------
    // CSR write value calculation
    // ---------------------------------------------------------

    function [31:0] csr_write_value;
        input [2:0]  funct3_i;
        input [31:0] old_value_i;
        input [31:0] rs1_value_i;
        input [31:0] zimm_value_i;

        begin
            case (funct3_i)

                3'b001: csr_write_value = rs1_value_i;
                3'b010: csr_write_value = old_value_i | rs1_value_i;
                3'b011: csr_write_value = old_value_i & ~rs1_value_i;

                3'b101: csr_write_value = zimm_value_i;
                3'b110: csr_write_value = old_value_i | zimm_value_i;
                3'b111: csr_write_value = old_value_i & ~zimm_value_i;

                default: csr_write_value = old_value_i;

            endcase
        end
    endfunction

    // ---------------------------------------------------------
    // WARL handling
    // ---------------------------------------------------------

    function [31:0] csr_warl_value;
        input [11:0] csr_addr_i;
        input [31:0] value_i;

        begin
            case (csr_addr_i)

                // MPP fixed to Machine mode.
                12'h300:
                    csr_warl_value =
                        (value_i & 32'h00000888) | 32'h00001800;

                // MEIE, MTIE and MSIE.
                12'h304:
                    csr_warl_value = value_i & 32'h00000888;

                // Direct-mode mtvec.
                12'h305:
                    csr_warl_value = value_i & 32'hFFFFFFFC;

                // mstatush is WARL zero.
                12'h310:
                    csr_warl_value = 32'h00000000;

                // mepc is aligned.
                12'h341:
                    csr_warl_value = value_i & 32'hFFFFFFFC;

                default:
                    csr_warl_value = value_i;

            endcase
        end
    endfunction

    // ---------------------------------------------------------
    // CSR combinational read logic
    // ---------------------------------------------------------

    always @(*) begin

        rdata = 32'b0;

        if (csr_rd)
            rdata = csr_read_value(
                csr_addr, mscratch, mip_value
            );

    end

    // ---------------------------------------------------------
    // CSR next-state logic
    // ---------------------------------------------------------

    reg [31:0] csr_mem_next [0:5];
    reg [31:0] mscratch_next;
    reg [31:0] epc_next;
    reg        epc_taken_next;

    always @* begin

        // Default: hold all architectural state.
        csr_mem_next[0] = csr_mem[0];
        csr_mem_next[1] = csr_mem[1];
        csr_mem_next[2] = csr_mem[2];
        csr_mem_next[3] = csr_mem[3];
        csr_mem_next[4] = csr_mem[4];
        csr_mem_next[5] = csr_mem[5];

        mscratch_next = mscratch;
        epc_next = pc;
        epc_taken_next = 1'b0;

        // -----------------------------------------------------
        // CSR write (lower priority than exception/interrupt/MRET
        // for overlapping registers, matching original ordering)
        // -----------------------------------------------------

        if (csr_wr &&
            csr_write_enable_effective(csr_funct3, csr_rs1)) begin

            case (csr_addr)

                12'h300:
                    csr_mem_next[0] = csr_warl_value(
                        csr_addr,
                        csr_write_value(
                            csr_funct3,
                            csr_read_value(csr_addr, mscratch, mip_value),
                            wdata,
                            csr_zimm
                        )
                    );

                // misa is hardwired to zero.
                12'h301: begin
                end

                12'h304:
                    csr_mem_next[1] = csr_warl_value(
                        csr_addr,
                        csr_write_value(
                            csr_funct3,
                            csr_read_value(csr_addr, mscratch, mip_value),
                            wdata,
                            csr_zimm
                        )
                    );

                12'h305:
                    csr_mem_next[2] = csr_warl_value(
                        csr_addr,
                        csr_write_value(
                            csr_funct3,
                            csr_read_value(csr_addr, mscratch, mip_value),
                            wdata,
                            csr_zimm
                        )
                    );

                // mstatush is WARL zero.
                12'h310: begin
                end

                12'h340:
                    mscratch_next = csr_write_value(
                        csr_funct3,
                        csr_read_value(csr_addr, mscratch, mip_value),
                        wdata,
                        csr_zimm
                    );

                12'h341:
                    csr_mem_next[3] = csr_warl_value(
                        csr_addr,
                        csr_write_value(
                            csr_funct3,
                            csr_read_value(csr_addr, mscratch, mip_value),
                            wdata,
                            csr_zimm
                        )
                    );

                12'h342:
                    csr_mem_next[4] = csr_write_value(
                        csr_funct3,
                        csr_read_value(csr_addr, mscratch, mip_value),
                        wdata,
                        csr_zimm
                    );

                12'h343:
                    csr_mem_next[5] = csr_write_value(
                        csr_funct3,
                        csr_read_value(csr_addr, mscratch, mip_value),
                        wdata,
                        csr_zimm
                    );

                // mip is read-only.
                12'h344: begin
                end

                // Machine information CSRs are read-only.
                12'hF11,
                12'hF12,
                12'hF13,
                12'hF14,
                12'hF15: begin
                end

                default: begin
                end

            endcase
        end

        // -----------------------------------------------------
        // Priority 1: synchronous exception
        // -----------------------------------------------------

        if (exception) begin

            csr_mem_next[3] = pc;
            csr_mem_next[4] = exception_cause;
            csr_mem_next[5] = exception_value;

            epc_next = csr_mem[2];
            epc_taken_next = 1'b1;

            // MPIE <- MIE, MIE <- 0, MPP <- Machine.
            csr_mem_next[0][7]     = csr_mem[0][3];
            csr_mem_next[0][3]     = 1'b0;
            csr_mem_next[0][12:11] = 2'b11;

        end

        // -----------------------------------------------------
        // Priority 2: interrupt
        // -----------------------------------------------------

        else if (interrupt_take) begin

            csr_mem_next[3] = pc;
            csr_mem_next[4] = 32'h80000000 | selected_irq_cause;
            csr_mem_next[5] = 32'b0;

            epc_next = csr_mem[2];
            epc_taken_next = 1'b1;

            // MPIE <- MIE, MIE <- 0, MPP <- Machine.
            csr_mem_next[0][7]     = csr_mem[0][3];
            csr_mem_next[0][3]     = 1'b0;
            csr_mem_next[0][12:11] = 2'b11;

        end

        // -----------------------------------------------------
        // Priority 3: MRET
        // -----------------------------------------------------

        else if (is_mret) begin

            epc_taken_next = 1'b1;
            epc_next = csr_mem[3];

            // Restore machine interrupt enable state.
            // Only Machine privilege is implemented.
            csr_mem_next[0][3]     = csr_mem[0][7];
            csr_mem_next[0][7]     = 1'b1;
            csr_mem_next[0][12:11] = 2'b11;

        end

    end

    // ---------------------------------------------------------
    // Sequential state registers: one assignment per register
    // ---------------------------------------------------------

    always @(posedge clk or posedge rst) begin

        if (rst) begin

            csr_mem[0] <= 32'h00001800;
            csr_mem[1] <= 32'b0;
            csr_mem[2] <= 32'b0;
            csr_mem[3] <= 32'b0;
            csr_mem[4] <= 32'b0;
            csr_mem[5] <= 32'b0;

            mscratch <= 32'b0;

            epc       <= 32'b0;
            epc_taken <= 1'b0;

        end
        else begin

            csr_mem[0] <= csr_mem_next[0];
            csr_mem[1] <= csr_mem_next[1];
            csr_mem[2] <= csr_mem_next[2];
            csr_mem[3] <= csr_mem_next[3];
            csr_mem[4] <= csr_mem_next[4];
            csr_mem[5] <= csr_mem_next[5];

            mscratch <= mscratch_next;

            epc       <= epc_next;
            epc_taken <= epc_taken_next;

        end
    end

endmodule

