`timescale 1ns/1fs

bind csr_reg csr_reg_coverage csr_reg_coverage_i (
    .clk                    (clk),
    .rst                    (rst),

    .wdata                  (wdata),
    .pc                     (pc),

    .timer_irq_pending      (timer_irq_pending),
    .software_irq_pending   (software_irq_pending),
    .external_irq_pending   (external_irq_pending),

    .exception              (exception),
    .exception_cause        (exception_cause),
    .exception_value        (exception_value),

    .csr_rd                 (csr_rd),
    .csr_wr                 (csr_wr),
    .is_mret                (is_mret),
    .inst                   (inst),

    .rdata                  (rdata),
    .epc                    (epc),
    .epc_taken              (epc_taken),

    .irq_taken              (irq_taken),
    .timer_irq_taken        (timer_irq_taken),
    .software_irq_taken     (software_irq_taken),
    .external_irq_taken     (external_irq_taken),

    .interrupt_take         (interrupt_take),

    .mscratch               (mscratch),
    .csr_mem                (csr_mem)
);
