`timescale 1ns/1fs

bind processor_soc processor_soc_coverage processor_soc_coverage_i (
    .clk                         (clk),
    .rst                         (rst),

    .imem_req                    (imem_req),
    .imem_ready                  (imem_ready),

    .dmem_req                    (dmem_req),
    .dmem_wr                     (dmem_wr),
    .dmem_ready                  (dmem_ready),
    .dmem_error                  (dmem_error),

    .mem_we                      (mem_we),
    .mem_re                      (mem_re),

    .rf_we                       (rf_we),
    .rf_waddr                    (rf_waddr),

    .valid_DE                    (valid_DE),
    .valid_MW                    (valid_MW),

    .forward_a                   (forward_a),
    .forward_b                   (forward_b),
    .stall_IF                    (stall_IF),
    .hold_valid                  (hold_valid),

    .br_take_DE                  (br_take_DE),
    .branch_flush_d              (branch_flush_d),

    .exception_redirect_MW       (exception_redirect_MW),
    .exception_block_wb_MW       (exception_block_wb_MW),
    .load_commit_MW              (load_commit_MW),
    .load_misaligned_MW          (load_misaligned_MW),
    .store_misaligned_MW         (store_misaligned_MW),
    .is_mret_MW                  (is_mret_MW),

    .timer_irq_taken_MW          (timer_irq_taken_MW),
    .software_irq_taken_MW       (software_irq_taken_MW),
    .external_irq_taken_MW       (external_irq_taken_MW),

    .timer_irq_deferred          (timer_irq_deferred),
    .software_irq_deferred       (software_irq_deferred),
    .external_irq_deferred       (external_irq_deferred)
);
