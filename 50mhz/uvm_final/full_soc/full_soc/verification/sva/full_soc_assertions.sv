`timescale 1ns/1fs

module full_soc_assertions (
    input         clk,
    input         rst_n,

    input         rst_raw,
    input         rst,
    input         loader_active,
    input         loader_success,
    input         runtime_active,

    input         loader_done,
    input         loader_error,
    input  [3:0]  loader_error_code,
    input         loader_busy,

    input         spi_flash_cs_n,
    input         spi_peripheral_cs_n,

    input         software_irq_internal,
    input         clint_timer_irq_internal,
    input         machine_external_irq_internal,

    input         trap_taken,
    input         br_taken_dbg,
    input         mem_we,
    input         mem_re
);

    /* ============================================================
     * Assertions
     * ============================================================
     */

    // External/reset-synchronizer reset must keep both SPI slaves deselected.
    ap_reset_spi_safe:
        assert property (@(posedge clk)
            rst_raw |-> (spi_flash_cs_n && spi_peripheral_cs_n));

    // Boot flash and runtime SPI peripheral must never be selected together.
    ap_no_spi_cs_collision:
        assert property (@(posedge clk)
            !(~spi_flash_cs_n && ~spi_peripheral_cs_n));

    // CPU/system must remain reset while the loader is active.
    ap_loader_holds_cpu_reset:
        assert property (@(posedge clk)
            loader_active |-> rst);

    // Successful boot means loader completed without an error.
    ap_loader_success_definition:
        assert property (@(posedge clk)
            loader_success |->
            (loader_done && !loader_error));

    // Runtime operation is legal only after successful loading.
    ap_runtime_requires_success:
        assert property (@(posedge clk)
            runtime_active |-> loader_success);

    // Runtime must not select the boot flash.
    ap_runtime_flash_deselected:
        assert property (@(posedge clk)
            runtime_active |-> spi_flash_cs_n);

    // Loader error must keep CPU/system reset asserted.
    ap_loader_error_holds_cpu_reset:
        assert property (@(posedge clk)
            loader_error |-> rst);

    // Valid architectural loader error codes.
    ap_loader_error_code_valid:
        assert property (@(posedge clk)
            loader_error |->
            (loader_error_code inside {
                4'd1,
                4'd2,
                4'd3,
                4'd4,
                4'hF
            }));

    // No-error status must not report a non-zero error code.
    ap_no_error_code_when_clean:
        assert property (@(posedge clk)
            (!loader_error && loader_done) |->
            (loader_error_code == 4'd0));

    // Loader cannot report both active/busy and completed simultaneously.
    ap_done_not_busy:
        assert property (@(posedge clk)
            loader_done |-> !loader_busy);


    /* ============================================================
     * Cover properties
     * ============================================================
     */

    cp_boot_flash_selected:
        cover property (@(posedge clk)
            !rst_raw && !spi_flash_cs_n);

    cp_boot_success:
        cover property (@(posedge clk)
            loader_done && !loader_error);

    cp_timeout_error:
        cover property (@(posedge clk)
            loader_error && loader_error_code == 4'd1);

    cp_header_error:
        cover property (@(posedge clk)
            loader_error && loader_error_code == 4'd2);

    cp_axi_error:
        cover property (@(posedge clk)
            loader_error && loader_error_code == 4'd3);

    cp_crc_error:
        cover property (@(posedge clk)
            loader_error && loader_error_code == 4'd4);

    cp_runtime_active:
        cover property (@(posedge clk)
            runtime_active);

    cp_software_interrupt:
        cover property (@(posedge clk)
            software_irq_internal);

    cp_timer_interrupt:
        cover property (@(posedge clk)
            clint_timer_irq_internal);

    cp_external_interrupt:
        cover property (@(posedge clk)
            machine_external_irq_internal);

    cp_trap_taken:
        cover property (@(posedge clk)
            trap_taken);

    cp_branch_taken:
        cover property (@(posedge clk)
            br_taken_dbg);

    cp_memory_read:
        cover property (@(posedge clk)
            mem_re);

    cp_memory_write:
        cover property (@(posedge clk)
            mem_we);

    cp_runtime_spi_selected:
        cover property (@(posedge clk)
            runtime_active && !spi_peripheral_cs_n);


    /* ============================================================
     * Functional coverage
     * ============================================================
     */

    covergroup cg_full_soc @(posedge clk);

        cp_loader_result : coverpoint loader_error_code
            iff (loader_done) {
                bins success = {4'd0};
                bins timeout = {4'd1};
                bins header  = {4'd2};
                bins axi     = {4'd3};
                bins crc     = {4'd4};
            }

        cp_loader_error : coverpoint loader_error {
            bins clean = {1'b0};
            bins error = {1'b1};
        }

        cp_runtime : coverpoint runtime_active {
            bins inactive = {1'b0};
            bins active   = {1'b1};
        }

        cp_software_irq : coverpoint software_irq_internal {
            bins low  = {1'b0};
            bins high = {1'b1};
        }

        cp_timer_irq : coverpoint clint_timer_irq_internal {
            bins low  = {1'b0};
            bins high = {1'b1};
        }

        cp_external_irq : coverpoint machine_external_irq_internal {
            bins low  = {1'b0};
            bins high = {1'b1};
        }

        cp_trap : coverpoint trap_taken {
            bins low  = {1'b0};
            bins high = {1'b1};
        }

        cp_branch : coverpoint br_taken_dbg {
            bins low  = {1'b0};
            bins high = {1'b1};
        }

        cp_mem_read : coverpoint mem_re {
            bins low  = {1'b0};
            bins high = {1'b1};
        }

        cp_mem_write : coverpoint mem_we {
            bins low  = {1'b0};
            bins high = {1'b1};
        }

        cp_boot_flash_cs : coverpoint spi_flash_cs_n {
            bins selected   = {1'b0};
            bins deselected = {1'b1};
        }

        cp_runtime_spi_cs : coverpoint spi_peripheral_cs_n {
            bins selected   = {1'b0};
            bins deselected = {1'b1};
        }

    endgroup

    cg_full_soc cg_full_soc_i = new();

endmodule


bind rv32i_soc_top_bootrom_spiflash full_soc_assertions full_soc_assertions_i (
    .clk                          (clk),
    .rst_n                        (rst_n),

    .rst_raw                      (rst_raw),
    .rst                          (rst),
    .loader_active                (loader_active),
    .loader_success               (loader_success),
    .runtime_active               (runtime_active),

    .loader_done                  (loader_done),
    .loader_error                 (loader_error),
    .loader_error_code            (loader_error_code),
    .loader_busy                  (loader_busy),

    .spi_flash_cs_n               (spi_flash_cs_n),
    .spi_peripheral_cs_n          (spi_peripheral_cs_n),

    .software_irq_internal        (software_irq_internal),
    .clint_timer_irq_internal     (clint_timer_irq_internal),
    .machine_external_irq_internal(machine_external_irq_internal),

    .trap_taken                   (trap_taken),
    .br_taken_dbg                 (br_taken_dbg),
    .mem_we                       (mem_we),
    .mem_re                       (mem_re)
);
