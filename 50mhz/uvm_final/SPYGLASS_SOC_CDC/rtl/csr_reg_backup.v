`timescale 1ns/1fs
// Machine-mode CSR file with standards-oriented Zicsr semantics.
// Implemented CSRs:
//   mstatus, misa, mie, mtvec, mstatush, mscratch, mepc, mcause, mtval, mip,
//   mvendorid, marchid, mimpid, mhartid and mconfigptr.
// Supported CSR instructions:
//   CSRRW, CSRRS, CSRRC, CSRRWI, CSRRSI, CSRRCI
//
// Notes:
//   - CSR address legality is checked in processor_soc.v so illegal CSR
//     accesses trap before writes are committed.
//   - This block implements direct-mode mtvec redirection only.

module csr_reg (
    input             clk,
    input             rst,

    input      [31:0] addr,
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

    // 0=mstatus, 1=mie, 2=mtvec, 3=mepc, 4=mcause, 5=mtval
    // mip.MSIP, mip.MTIP and mip.MEIP directly reflect platform sources.
reg [31:0] csr_mem [0:5];
/*
 * misa is readable but hardwired to zero. The privileged
 * specification explicitly permits zero to indicate that misa
 * feature discovery is not implemented.
 */
localparam [31:0] MISA_VALUE       = 32'h0000_0000;


/*
 * RV32 mstatush contains upper machine-status fields. This little-endian,
 * machine-only implementation has no writable fields there, so the CSR is
 * implemented as WARL zero.
 */
localparam [31:0] MSTATUSH_VALUE = 32'h0000_0000;

/*
 * Zero is permitted for an unallocated/non-commercial
 * implementation. This is a single-hart design, so mhartid=0.
 */
localparam [31:0] MVENDORID_VALUE  = 32'h0000_0000;
localparam [31:0] MARCHID_VALUE    = 32'h0000_0000;
localparam [31:0] MIMPID_VALUE     = 32'h0000_0000;
localparam [31:0] MHARTID_VALUE    = 32'h0000_0000;
localparam [31:0] MCONFIGPTR_VALUE = 32'h0000_0000;

/*
 * Machine scratch is a full MXLEN-bit read/write CSR.
 */
reg [31:0] mscratch;

    wire [11:0] csr_addr;
    wire [ 2:0] csr_funct3;
    wire [ 4:0] csr_rs1;
    wire [31:0] csr_zimm;

    assign csr_addr   = inst[31:20];
    assign csr_funct3 = inst[14:12];
    assign csr_rs1    = inst[19:15];
    assign csr_zimm   = {27'b0, inst[19:15]};
    wire mstatus_csr_write =
    csr_wr &&
    (csr_addr == 12'h300) &&
    csr_write_enable_effective(csr_funct3, csr_rs1);

wire [31:0] mstatus_write_value =
    csr_warl_value(
        12'h300,
        csr_write_value(
            csr_funct3,
            csr_read_value(12'h300),
            wdata,
            csr_zimm
        )
    );
wire mie_csr_write =
    csr_wr &&
    (csr_addr == 12'h304) &&
    csr_write_enable_effective(csr_funct3, csr_rs1);

wire [31:0] mie_write_value =
    csr_warl_value(
        12'h304,
        csr_write_value(
            csr_funct3,
            csr_read_value(12'h304),
            wdata,
            csr_zimm
        )
    );
wire mtvec_csr_write =
    csr_wr &&
    (csr_addr == 12'h305) &&
    csr_write_enable_effective(csr_funct3, csr_rs1);

wire [31:0] mtvec_write_value =
    csr_warl_value(
        12'h305,
        csr_write_value(
            csr_funct3,
            csr_read_value(12'h305),
            wdata,
            csr_zimm
        )
    );
wire mepc_csr_write  = csr_wr && (csr_addr == 12'h341) &&
                       csr_write_enable_effective(csr_funct3, csr_rs1);
wire mcause_csr_write = csr_wr && (csr_addr == 12'h342) &&
                        csr_write_enable_effective(csr_funct3, csr_rs1);
wire mtval_csr_write = csr_wr && (csr_addr == 12'h343) &&
                       csr_write_enable_effective(csr_funct3, csr_rs1);


wire [31:0] mepc_write_value =
    csr_warl_value(12'h341,
        csr_write_value(csr_funct3, csr_read_value(12'h341),
                        wdata, csr_zimm));

wire [31:0] mcause_write_value =
    csr_write_value(csr_funct3, csr_read_value(12'h342),
                    wdata, csr_zimm);

wire [31:0] mtval_write_value =
    csr_write_value(csr_funct3, csr_read_value(12'h343),
                    wdata, csr_zimm);


    // CSR interrupt enable and pending state.
wire global_int_en;
wire software_int_en;
wire timer_int_en;
wire ext_int_en;

wire timer_irq_take;
wire software_irq_take;
wire ext_irq_take;
wire interrupt_take;

wire [31:0] mip_value;
wire [31:0] selected_irq_cause;

assign global_int_en   = csr_mem[0][3];   // mstatus.MIE
assign software_int_en = csr_mem[1][3];   // mie.MSIE
assign timer_int_en    = csr_mem[1][7];   // mie.MTIE
assign ext_int_en      = csr_mem[1][11];  // mie.MEIE

/*
 * mip directly reflects the three machine-level platform interrupt inputs.
 * MSIP, MTIP and MEIP remain visible even when masked in mie.
 */
assign mip_value =
    (software_irq_pending ? 32'h0000_0008 : 32'b0) |
    (timer_irq_pending    ? 32'h0000_0080 : 32'b0) |
    (external_irq_pending ? 32'h0000_0800 : 32'b0);

/*
 * Machine-interrupt priority: external > software > timer.
 */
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
    ext_irq_take | software_irq_take | timer_irq_take;

assign selected_irq_cause =
    ext_irq_take      ? 32'd11 :
    software_irq_take ? 32'd3  :
                        32'd7;

/*
 * Synchronous exceptions have priority over interrupts. The per-source
 * outputs identify the exact interrupt accepted by this CSR block.
 */
assign irq_taken          = interrupt_take && !exception;
assign external_irq_taken = ext_irq_take && !exception;
assign software_irq_taken = software_irq_take && !exception;
assign timer_irq_taken    = timer_irq_take && !exception;
function [31:0] csr_read_value;

    input [11:0] csr_addr_i;
    input [31:0] mscratch_i;
    input [31:0] mip_value_i;

    begin
        case (csr_addr_i)

            // Machine trap setup
            12'h300: csr_read_value = csr_mem[0];       // mstatus
            12'h301: csr_read_value = MISA_VALUE;       // misa
            12'h304: csr_read_value = csr_mem[1];       // mie
            12'h305: csr_read_value = csr_mem[2];       // mtvec
            12'h310: csr_read_value = MSTATUSH_VALUE;   // mstatush

            // Machine trap handling
            12'h340: csr_read_value = mscratch_i;       // mscratch
            12'h341: csr_read_value = csr_mem[3];       // mepc
            12'h342: csr_read_value = csr_mem[4];       // mcause
            12'h343: csr_read_value = csr_mem[5];       // mtval
            12'h344: csr_read_value = mip_value_i;      // mip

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

    function csr_write_enable_effective;
        input [2:0] funct3_i;
        input [4:0] rs1_i;
        begin
            case (funct3_i)
                3'b001: csr_write_enable_effective = 1'b1;              // CSRRW
                3'b010: csr_write_enable_effective = (rs1_i != 5'd0);   // CSRRS
                3'b011: csr_write_enable_effective = (rs1_i != 5'd0);   // CSRRC
                3'b101: csr_write_enable_effective = 1'b1;              // CSRRWI
                3'b110: csr_write_enable_effective = (rs1_i != 5'd0);   // CSRRSI, zimm field
                3'b111: csr_write_enable_effective = (rs1_i != 5'd0);   // CSRRCI, zimm field
                default: csr_write_enable_effective = 1'b0;
            endcase
        end
    endfunction

    function [31:0] csr_write_value;
        input [2:0]  funct3_i;
        input [31:0] old_value_i;
        input [31:0] rs1_value_i;
        input [31:0] zimm_value_i;
        begin
            case (funct3_i)
                3'b001: csr_write_value = rs1_value_i;                  // CSRRW
                3'b010: csr_write_value = old_value_i | rs1_value_i;    // CSRRS
                3'b011: csr_write_value = old_value_i & ~rs1_value_i;   // CSRRC
                3'b101: csr_write_value = zimm_value_i;                 // CSRRWI
                3'b110: csr_write_value = old_value_i | zimm_value_i;   // CSRRSI
                3'b111: csr_write_value = old_value_i & ~zimm_value_i;  // CSRRCI
                default: csr_write_value = old_value_i;
            endcase
        end
    endfunction

    // Machine-only profile: keep only architecturally meaningful bits.
    function [31:0] csr_warl_value;
        input [11:0] csr_addr_i;
        input [31:0] value_i;
        begin
            case (csr_addr_i)
                12'h300: csr_warl_value = (value_i & 32'h0000_0888) | 32'h0000_1800; // MPP fixed M
                12'h304: csr_warl_value = value_i & 32'h0000_0888; // MEIE/MTIE/MSIE
                12'h305: csr_warl_value = value_i & 32'hffff_fffc; // direct mtvec
                12'h310: csr_warl_value = 32'h0000_0000; // mstatush WARL zero
                12'h341: csr_warl_value = value_i & 32'hffff_fffc; // aligned mepc
                
                default: csr_warl_value = value_i;
            endcase
        end
    endfunction

    task csr_write_commit;
        input [11:0] csr_addr_i;
        input [31:0] csr_value_i;
        begin
 case (csr_addr_i)
    12'h300:
        csr_mem[0] <= csr_warl_value(csr_addr_i, csr_value_i);

    /*
     * misa is hardwired to zero. Since misa is a WARL CSR,
     * writes are accepted but have no architectural effect.
     */
    12'h301: begin
    end

    12'h304:
        csr_mem[1] <= csr_warl_value(csr_addr_i, csr_value_i);

    12'h305:
        csr_mem[2] <= csr_warl_value(csr_addr_i, csr_value_i);


    /*
     * mstatush is implemented as WARL zero. Writes are legal and have
     * no architectural effect.
     */
    12'h310: begin
    end
    12'h340:
        mscratch <= csr_value_i;

    12'h341:
        csr_mem[3] <= csr_warl_value(csr_addr_i, csr_value_i);

    12'h342:
        csr_mem[4] <= csr_value_i;

    12'h343:
        csr_mem[5] <= csr_value_i;

    /*
     * mip.MSIP, mip.MTIP and mip.MEIP are live read-only reflections
     * of the software, timer and external interrupt sources.
     */
    12'h344: begin
    end

    /*
     * Writes to F11-F15 are blocked as illegal in processor_soc.
     * Keep defensive no-op branches here as well.
     */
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
    endtask

    // CSR read. CSR instructions return the old CSR value to rd.
    always @(*) begin
        rdata = 32'b0;
        if (csr_rd)
            rdata = csr_read_value(csr_addr);
    end
    // CSR write / exception / interrupt / mret
    always @(posedge clk) begin
        if (rst) begin
            csr_mem[0] <= 32'h0000_1800; // MPP=Machine, MIE/MPIE clear
            csr_mem[1] <= 32'b0;
            csr_mem[2] <= 32'b0;
            csr_mem[3] <= 32'b0;
            csr_mem[4] <= 32'b0;
            csr_mem[5] <= 32'b0;
            mscratch   <= 32'b0;
            

            epc        <= 32'b0;
            epc_taken  <= 1'b0;
        end
        else begin
            // Default every cycle
            epc_taken <= 1'b0;
            epc       <= pc;

            
            // CSR write. Exception/interrupt/MRET below have priority and may
            // overwrite trap-related CSRs in the same cycle.
            if (csr_wr && csr_write_enable_effective(csr_funct3, csr_rs1)) begin
                csr_write_commit(
                    csr_addr,
                    csr_write_value(
                        csr_funct3,
                        csr_read_value(csr_addr),
                        wdata,
                        csr_zimm
                    )
                );
            end

            // Priority 1: synchronous exception
            if (exception) begin
                csr_mem[3] <= pc;               // mepc = faulting instruction PC
                csr_mem[4] <= exception_cause;  // mcause = exception cause
                csr_mem[5] <= exception_value;  // mtval = instruction/address detail

                epc        <= csr_mem[2];       // redirect to mtvec (direct mode)
                epc_taken  <= 1'b1;

                // Standard Machine-mode trap-entry stack:
                // MPIE <- MIE, MIE <- 0, MPP <- Machine (2'b11).
                csr_mem[0][7]     <= csr_mem[0][3];
                csr_mem[0][3]     <= 1'b0;
                csr_mem[0][12:11] <= 2'b11;
            end

            // Priority 2: interrupt
            else if (interrupt_take) begin
                csr_mem[3] <= pc;                       // mepc = interrupted PC
                csr_mem[4] <= 32'h80000000 | selected_irq_cause; // interrupt mcause
                csr_mem[5] <= 32'b0;                     // mtval is zero for interrupts

                epc        <= csr_mem[2];               // redirect to mtvec
                epc_taken  <= 1'b1;

                // Standard Machine-mode interrupt-entry stack.
                csr_mem[0][7]     <= csr_mem[0][3];
                csr_mem[0][3]     <= 1'b0;
                csr_mem[0][12:11] <= 2'b11;
            end

            // Priority 3: MRET
            else if (is_mret) begin
                epc_taken <= 1'b1;
                epc       <= csr_mem[3]; // return to mepc

                // Standard MRET stack restore:
                // MIE <- MPIE, MPIE <- 1, MPP <- least privilege (2'b00).
                csr_mem[0][3]     <= csr_mem[0][7];
                csr_mem[0][7]     <= 1'b1;
                csr_mem[0][12:11] <= 2'b11;

                
            end
        end
    end

endmodule
