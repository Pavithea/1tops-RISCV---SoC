`timescale 1ns/1fs

module csr_reg_assertions (
    input logic        clk,
    input logic        rst,

    input logic [31:0] pc,
    input logic        timer_irq_pending,
    input logic        software_irq_pending,
    input logic        external_irq_pending,

    input logic        exception,
    input logic [31:0] exception_cause,
    input logic [31:0] exception_value,

    input logic        csr_wr,
    input logic        is_mret,
    input logic [31:0] inst,

    input logic [31:0] epc,
    input logic        epc_taken,

    input logic        irq_taken,
    input logic        timer_irq_taken,
    input logic        software_irq_taken,
    input logic        external_irq_taken,

    input logic [31:0] mscratch,
    input logic [31:0] csr_mem [0:5]
);

    wire [11:0] csr_addr;
    wire [2:0]  csr_funct3;
    wire [4:0]  csr_rs1;

    wire global_int_en;
    wire software_int_en;
    wire timer_int_en;
    wire external_int_en;

    wire expected_external_take;
    wire expected_software_take;
    wire expected_timer_take;
    wire expected_interrupt_take;

    logic reset_seen;

    assign csr_addr   = inst[31:20];
    assign csr_funct3 = inst[14:12];
    assign csr_rs1    = inst[19:15];

    assign global_int_en   = csr_mem[0][3];
    assign software_int_en = csr_mem[1][3];
    assign timer_int_en    = csr_mem[1][7];
    assign external_int_en = csr_mem[1][11];

    assign expected_external_take =
        external_irq_pending &&
        external_int_en &&
        global_int_en;

    assign expected_software_take =
        software_irq_pending &&
        software_int_en &&
        global_int_en &&
        !expected_external_take;

    assign expected_timer_take =
        timer_irq_pending &&
        timer_int_en &&
        global_int_en &&
        !expected_external_take &&
        !expected_software_take;

    assign expected_interrupt_take =
        expected_external_take |
        expected_software_take |
        expected_timer_take;

    initial reset_seen = 1'b0;

    always @(posedge clk) begin
        if (rst)
            reset_seen <= 1'b1;
    end

    default clocking cb @(posedge clk);
    endclocking

    //------------------------------------------------------------
    // Reset checks
    //------------------------------------------------------------
    property p_reset_mstatus;
        rst |=> (csr_mem[0] == 32'h00001800);
    endproperty

    a_reset_mstatus:
        assert property (p_reset_mstatus)
        else $error(
            "[ASSERT][CSR] Reset mstatus mismatch: %08h",
            csr_mem[0]
        );

    property p_reset_mie;
        rst |=> (csr_mem[1] == 32'h00000000);
    endproperty

    a_reset_mie:
        assert property (p_reset_mie)
        else $error(
            "[ASSERT][CSR] Reset mie mismatch: %08h",
            csr_mem[1]
        );

    property p_reset_trap_csrs;
        rst |=> (
            (csr_mem[2] == 32'h0) &&
            (csr_mem[3] == 32'h0) &&
            (csr_mem[4] == 32'h0) &&
            (csr_mem[5] == 32'h0) &&
            (mscratch   == 32'h0)
        );
    endproperty

    a_reset_trap_csrs:
        assert property (p_reset_trap_csrs)
        else $error("[ASSERT][CSR] Reset CSR state mismatch");

    //------------------------------------------------------------
    // Exception trap entry
    //------------------------------------------------------------
    property p_exception_redirect;
        disable iff (!reset_seen)
        exception |=> (
            epc_taken &&
            (epc == $past(csr_mem[2]))
        );
    endproperty

    a_exception_redirect:
        assert property (p_exception_redirect)
        else $error(
            "[ASSERT][CSR] Exception redirect mismatch: epc=%08h expected_mtvec=%08h",
            epc,
            $past(csr_mem[2])
        );

    property p_exception_updates_trap_csrs;
        disable iff (!reset_seen)
        exception |=> (
            (csr_mem[3] == $past(pc)) &&
            (csr_mem[4] == $past(exception_cause)) &&
            (csr_mem[5] == $past(exception_value))
        );
    endproperty

    a_exception_updates_trap_csrs:
        assert property (p_exception_updates_trap_csrs)
        else $error(
            "[ASSERT][CSR] Exception CSR update mismatch mepc=%08h mcause=%08h mtval=%08h",
            csr_mem[3],
            csr_mem[4],
            csr_mem[5]
        );

    property p_exception_priority;
        disable iff (!reset_seen)
        exception |-> (
            !irq_taken &&
            !external_irq_taken &&
            !software_irq_taken &&
            !timer_irq_taken
        );
    endproperty

    a_exception_priority:
        assert property (p_exception_priority)
        else $error(
            "[ASSERT][CSR] Interrupt reported during synchronous exception"
        );

    //------------------------------------------------------------
    // Interrupt qualification and priority
    //------------------------------------------------------------
    property p_irq_taken_correct;
        disable iff (!reset_seen)
        irq_taken ==
            (expected_interrupt_take && !exception);
    endproperty

    a_irq_taken_correct:
        assert property (p_irq_taken_correct)
        else $error(
            "[ASSERT][CSR] irq_taken mismatch expected=%b actual=%b",
            expected_interrupt_take && !exception,
            irq_taken
        );

    property p_external_irq_priority;
        disable iff (!reset_seen)
        external_irq_taken ==
            (expected_external_take && !exception);
    endproperty

    a_external_irq_priority:
        assert property (p_external_irq_priority)
        else $error(
            "[ASSERT][CSR] external_irq_taken mismatch"
        );

    property p_software_irq_priority;
        disable iff (!reset_seen)
        software_irq_taken ==
            (expected_software_take && !exception);
    endproperty

    a_software_irq_priority:
        assert property (p_software_irq_priority)
        else $error(
            "[ASSERT][CSR] software_irq_taken mismatch"
        );

    property p_timer_irq_priority;
        disable iff (!reset_seen)
        timer_irq_taken ==
            (expected_timer_take && !exception);
    endproperty

    a_timer_irq_priority:
        assert property (p_timer_irq_priority)
        else $error(
            "[ASSERT][CSR] timer_irq_taken mismatch"
        );

    //------------------------------------------------------------
    // Registered interrupt trap entry
    //------------------------------------------------------------
    property p_interrupt_redirect;
        disable iff (!reset_seen)
        (!exception && expected_interrupt_take)
        |=> (
            epc_taken &&
            (epc == $past(csr_mem[2]))
        );
    endproperty

    a_interrupt_redirect:
        assert property (p_interrupt_redirect)
        else $error(
            "[ASSERT][CSR] Interrupt redirect mismatch"
        );

    property p_external_interrupt_state;
        disable iff (!reset_seen)
        (!exception && expected_external_take)
        |=> (
            (csr_mem[3] == $past(pc)) &&
            (csr_mem[4] == 32'h8000000B) &&
            (csr_mem[5] == 32'h00000000)
        );
    endproperty

    a_external_interrupt_state:
        assert property (p_external_interrupt_state)
        else $error(
            "[ASSERT][CSR] External interrupt trap state mismatch"
        );

    property p_software_interrupt_state;
        disable iff (!reset_seen)
        (!exception && expected_software_take)
        |=> (
            (csr_mem[3] == $past(pc)) &&
            (csr_mem[4] == 32'h80000003) &&
            (csr_mem[5] == 32'h00000000)
        );
    endproperty

    a_software_interrupt_state:
        assert property (p_software_interrupt_state)
        else $error(
            "[ASSERT][CSR] Software interrupt trap state mismatch"
        );

    property p_timer_interrupt_state;
        disable iff (!reset_seen)
        (!exception && expected_timer_take)
        |=> (
            (csr_mem[3] == $past(pc)) &&
            (csr_mem[4] == 32'h80000007) &&
            (csr_mem[5] == 32'h00000000)
        );
    endproperty

    a_timer_interrupt_state:
        assert property (p_timer_interrupt_state)
        else $error(
            "[ASSERT][CSR] Timer interrupt trap state mismatch"
        );

    //------------------------------------------------------------
    // Trap-entry mstatus stack
    //------------------------------------------------------------
    property p_trap_updates_mstatus;
        disable iff (!reset_seen)
        (exception || (!exception && expected_interrupt_take))
        |=> (
            (csr_mem[0][7] == $past(csr_mem[0][3])) &&
            (csr_mem[0][3] == 1'b0) &&
            (csr_mem[0][12:11] == 2'b11)
        );
    endproperty

    a_trap_updates_mstatus:
        assert property (p_trap_updates_mstatus)
        else $error(
            "[ASSERT][CSR] Trap mstatus stack update mismatch: mstatus=%08h",
            csr_mem[0]
        );

    //------------------------------------------------------------
    // MRET checks
    //------------------------------------------------------------
    property p_mret_redirect;
        disable iff (!reset_seen)
        (!exception && !expected_interrupt_take && is_mret)
        |=> (
            epc_taken &&
            (epc == $past(csr_mem[3]))
        );
    endproperty

    a_mret_redirect:
        assert property (p_mret_redirect)
        else $error(
            "[ASSERT][CSR] MRET redirect mismatch"
        );

    property p_mret_updates_mstatus;
        disable iff (!reset_seen)
        (!exception && !expected_interrupt_take && is_mret)
        |=> (
            (csr_mem[0][3] == $past(csr_mem[0][7])) &&
            (csr_mem[0][7] == 1'b1) &&
            (csr_mem[0][12:11] == 2'b11)
        );
    endproperty

    a_mret_updates_mstatus:
        assert property (p_mret_updates_mstatus)
        else $error(
            "[ASSERT][CSR] MRET mstatus restore mismatch"
        );

    //------------------------------------------------------------
    // epc_taken is a one-cycle response to trap/MRET
    //------------------------------------------------------------
    property p_idle_clears_epc_taken;
        disable iff (!reset_seen)
        (!exception &&
         !expected_interrupt_take &&
         !is_mret)
        |=> !epc_taken;
    endproperty

    a_idle_clears_epc_taken:
        assert property (p_idle_clears_epc_taken)
        else $error(
            "[ASSERT][CSR] epc_taken remained asserted during idle"
        );

    //------------------------------------------------------------
    // Zero-source CSRRS/CSRRC write suppression
    //------------------------------------------------------------
    property p_csrrs_x0_no_write_mstatus;
        disable iff (!reset_seen)
        (csr_wr &&
         (csr_addr == 12'h300) &&
         ((csr_funct3 == 3'b010) ||
          (csr_funct3 == 3'b011)) &&
         (csr_rs1 == 5'd0) &&
         !exception &&
         !expected_interrupt_take &&
         !is_mret)
        |=> (csr_mem[0] == $past(csr_mem[0]));
    endproperty

    a_csrrs_x0_no_write_mstatus:
        assert property (p_csrrs_x0_no_write_mstatus)
        else $error(
            "[ASSERT][CSR] CSRRS/CSRRC x0 modified mstatus"
        );

    property p_csrsi_zero_no_write_mie;
        disable iff (!reset_seen)
        (csr_wr &&
         (csr_addr == 12'h304) &&
         ((csr_funct3 == 3'b110) ||
          (csr_funct3 == 3'b111)) &&
         (csr_rs1 == 5'd0) &&
         !exception &&
         !expected_interrupt_take &&
         !is_mret)
        |=> (csr_mem[1] == $past(csr_mem[1]));
    endproperty

    a_csrsi_zero_no_write_mie:
        assert property (p_csrsi_zero_no_write_mie)
        else $error(
            "[ASSERT][CSR] CSRRSI/CSRRCI zero modified mie"
        );

    //------------------------------------------------------------
    // Alignment/WARL invariants
    //------------------------------------------------------------
    property p_mtvec_aligned;
        reset_seen |-> (csr_mem[2][1:0] == 2'b00);
    endproperty

    a_mtvec_aligned:
        assert property (p_mtvec_aligned)
        else $error(
            "[ASSERT][CSR] mtvec is not aligned: %08h",
            csr_mem[2]
        );

    property p_mepc_aligned;
        reset_seen |-> (csr_mem[3][1:0] == 2'b00);
    endproperty

    a_mepc_aligned:
        assert property (p_mepc_aligned)
        else $error(
            "[ASSERT][CSR] mepc is not aligned: %08h",
            csr_mem[3]
        );

    //------------------------------------------------------------
    // Assertion coverage
    //------------------------------------------------------------
    c_exception:
        cover property (reset_seen && exception);

    c_external_interrupt:
        cover property (
            reset_seen &&
            !exception &&
            expected_external_take
        );

    c_software_interrupt:
        cover property (
            reset_seen &&
            !exception &&
            expected_software_take
        );

    c_timer_interrupt:
        cover property (
            reset_seen &&
            !exception &&
            expected_timer_take
        );

    c_mret:
        cover property (
            reset_seen &&
            !exception &&
            !expected_interrupt_take &&
            is_mret
        );

    c_exception_with_interrupt:
        cover property (
            reset_seen &&
            exception &&
            expected_interrupt_take
        );

endmodule
