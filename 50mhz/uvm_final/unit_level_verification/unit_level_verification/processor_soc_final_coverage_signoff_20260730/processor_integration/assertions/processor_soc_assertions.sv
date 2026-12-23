`timescale 1ns/1fs

module processor_soc_assertions (
    input logic        clk,
    input logic        rst,

    input logic        imem_req,
    input logic        imem_ready,

    input logic        dmem_req,
    input logic        dmem_wr,
    input logic        dmem_ready,
    input logic        dmem_error,

    input logic        mem_we,
    input logic        mem_re,

    input logic        rf_we,
    input logic [4:0]  rf_waddr,

    input logic        valid_DE,
    input logic        valid_MW,
    input logic [31:0] pc_out_MW,
    input logic [31:0] inst_MW,

    input logic        rd_en_MW,
    input logic        wr_en_MW,
    input logic [1:0]  wb_sel_MW,
    input logic [2:0]  mem_acc_mode_MW,
    input logic [4:0]  rd_MW,

    input logic        fetch_valid,
    input logic        dmem_wait,
    input logic        data_wait,

    input logic        forward_a,
    input logic        forward_b,
    input logic        stall_IF,
    input logic        hold_valid,

    input logic        br_take_DE,
    input logic        branch_flush_d,

    input logic        exception_redirect_MW,
    input logic        exception_block_wb_MW,
    input logic        epc_taken_MW,
    input logic        is_mret_MW,

    input logic        load_commit_MW,
    input logic        load_misaligned_MW,
    input logic        store_misaligned_MW,
    input logic        rf_en_final,

    input logic        irq_taken_MW,
    input logic        timer_irq_taken_MW,
    input logic        software_irq_taken_MW,
    input logic        external_irq_taken_MW,

    input logic        timer_interrupt,
    input logic        software_irq_pending,
    input logic        external_irq_pending,

    input logic        timer_irq_deferred,
    input logic        software_irq_deferred,
    input logic        external_irq_deferred
);

    logic reset_seen;

    initial reset_seen = 1'b0;

    always @(posedge clk) begin
        if (rst)
            reset_seen <= 1'b1;
    end

    default clocking cb @(posedge clk);
    endclocking

    //------------------------------------------------------------
    // Instruction/data interface safety
    //------------------------------------------------------------
    a_no_simultaneous_imem_dmem:
        assert property (
            disable iff (rst || !reset_seen)
            !(imem_req && dmem_req)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] IMEM and DMEM requests overlap"
        );

    a_dmem_write_requires_request:
        assert property (
            disable iff (rst || !reset_seen)
            dmem_wr |-> dmem_req
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] dmem_wr asserted without dmem_req"
        );

    a_dmem_blocks_imem:
        assert property (
            disable iff (rst || !reset_seen)
            dmem_req |-> !imem_req
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] IMEM request active during DMEM request"
        );

    a_data_wait_definition:
        assert property (
            disable iff (rst || !reset_seen)
            data_wait == dmem_wait
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] data_wait does not match dmem_wait"
        );

    a_dmem_wait_definition:
        assert property (
            disable iff (rst || !reset_seen)
            dmem_wait == (dmem_req && !dmem_ready)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] dmem_wait equation mismatch"
        );

    a_debug_memory_exclusive:
        assert property (
            disable iff (rst || !reset_seen)
            !(mem_we && mem_re)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] mem_we and mem_re asserted together"
        );

    a_debug_memory_matches_interface:
        assert property (
            disable iff (rst || !reset_seen)
            (mem_we == (dmem_req && dmem_wr)) &&
            (mem_re == (dmem_req && !dmem_wr))
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Debug memory controls mismatch"
        );

    //------------------------------------------------------------
    // Writeback safety
    //------------------------------------------------------------
    a_no_write_to_x0:
        assert property (
            disable iff (rst || !reset_seen)
            rf_we |-> (rf_waddr != 5'd0)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Attempted architectural write to x0"
        );

    a_load_commit_requirements:
        assert property (
            disable iff (rst || !reset_seen)
            load_commit_MW |->
                valid_MW &&
                rd_en_MW &&
                dmem_ready &&
                !dmem_error &&
                !load_misaligned_MW &&
                !exception_block_wb_MW &&
                (rd_MW != 5'd0)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Invalid load commit"
        );

    a_load_commit_updates_debug_writeback:
        assert property (
            disable iff (rst || !reset_seen)
            load_commit_MW |->
                rf_we &&
                (rf_waddr == rd_MW)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Load commit not reflected on writeback monitor"
        );

    a_exception_blocks_writeback:
        assert property (
            disable iff (rst || !reset_seen)
            exception_block_wb_MW |->
                (!rf_en_final && !load_commit_MW)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Exception allowed register writeback"
        );

    a_misaligned_load_blocks_request:
        assert property (
            disable iff (rst || !reset_seen)
            load_misaligned_MW |-> !dmem_req
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Misaligned load issued a memory request"
        );

    a_misaligned_store_blocks_request:
        assert property (
            disable iff (rst || !reset_seen)
            store_misaligned_MW |-> (!dmem_req && !dmem_wr)
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Misaligned store issued a memory request"
        );

    //------------------------------------------------------------
    // Pipeline hold and redirect checks
    //------------------------------------------------------------
    a_data_wait_holds_mw:
        assert property (
            disable iff (rst || !reset_seen)
            data_wait |=>
                $stable({
                    pc_out_MW,
                    inst_MW,
                    valid_MW,
                    rd_en_MW,
                    wr_en_MW,
                    wb_sel_MW,
                    mem_acc_mode_MW
                })
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] MW stage changed during data wait"
        );

    a_branch_sets_delayed_flush:
        assert property (
            disable iff (rst || !reset_seen)
            br_take_DE |=> branch_flush_d
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Taken branch did not set delayed flush"
        );

    a_branch_invalidates_de:
        assert property (
            disable iff (rst || !reset_seen)
            br_take_DE |=> !valid_DE
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Wrong-path DE instruction was not flushed"
        );

    a_exception_generates_redirect:
        assert property (
            disable iff (rst || !reset_seen)
            exception_redirect_MW |=> epc_taken_MW
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Exception did not generate CSR redirect"
        );

    //------------------------------------------------------------
    // Interrupt qualification and priority
    //------------------------------------------------------------
    a_interrupt_source_onehot:
        assert property (
            disable iff (rst || !reset_seen)
            $onehot0({
                external_irq_taken_MW,
                software_irq_taken_MW,
                timer_irq_taken_MW
            })
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Multiple interrupt sources accepted"
        );

    a_interrupt_summary_matches_source:
        assert property (
            disable iff (rst || !reset_seen)
            irq_taken_MW ==
                (
                    external_irq_taken_MW |
                    software_irq_taken_MW |
                    timer_irq_taken_MW
                )
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] irq_taken does not match accepted source"
        );

    //------------------------------------------------------------
    // Deferred interrupt retention and clearing
    //------------------------------------------------------------
    a_timer_interrupt_deferred_during_wait:
        assert property (
            disable iff (rst || !reset_seen)
            (timer_interrupt && data_wait)
            |=> timer_irq_deferred
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Timer interrupt was not deferred"
        );

    a_software_interrupt_deferred_during_wait:
        assert property (
            disable iff (rst || !reset_seen)
            (software_irq_pending && data_wait)
            |=> software_irq_deferred
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Software interrupt was not deferred"
        );

    a_external_interrupt_deferred_during_wait:
        assert property (
            disable iff (rst || !reset_seen)
            (external_irq_pending && data_wait)
            |=> external_irq_deferred
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] External interrupt was not deferred"
        );

    a_timer_deferred_clears_when_source_low:
        assert property (
            disable iff (rst || !reset_seen)
            !timer_interrupt |=> !timer_irq_deferred
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Stale deferred timer interrupt remained"
        );

    a_software_deferred_clears_when_source_low:
        assert property (
            disable iff (rst || !reset_seen)
            !software_irq_pending |=> !software_irq_deferred
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Stale deferred software interrupt remained"
        );

    a_external_deferred_clears_when_source_low:
        assert property (
            disable iff (rst || !reset_seen)
            !external_irq_pending |=> !external_irq_deferred
        )
        else $error(
            "[ASSERT][PROCESSOR_SOC] Stale deferred external interrupt remained"
        );

    //------------------------------------------------------------
    // Assertion scenario coverage
    //------------------------------------------------------------
    c_instruction_backpressure:
        cover property (
            reset_seen &&
            imem_req &&
            !imem_ready
        );

    c_load_backpressure:
        cover property (
            reset_seen &&
            dmem_req &&
            !dmem_wr &&
            !dmem_ready
        );

    c_store_backpressure:
        cover property (
            reset_seen &&
            dmem_req &&
            dmem_wr &&
            !dmem_ready
        );

    /*
     * Forwarding and load-use holding are intentionally covered in the
     * hazard_unit unit environment. The processor fetch-response protocol
     * inserts a bubble between integration-level instructions.
     */

    c_taken_branch:
        cover property (
            reset_seen &&
            br_take_DE
        );

    c_exception_redirect:
        cover property (
            reset_seen &&
            exception_redirect_MW
        );

    c_mret:
        cover property (
            reset_seen &&
            is_mret_MW
        );

    c_timer_interrupt:
        cover property (
            reset_seen &&
            timer_irq_taken_MW
        );

    c_software_interrupt:
        cover property (
            reset_seen &&
            software_irq_taken_MW
        );

    c_external_interrupt:
        cover property (
            reset_seen &&
            external_irq_taken_MW
        );

    c_timer_interrupt_deferred:
        cover property (
            reset_seen &&
            timer_irq_deferred
        );

    c_software_interrupt_deferred:
        cover property (
            reset_seen &&
            software_irq_deferred
        );

    c_external_interrupt_deferred:
        cover property (
            reset_seen &&
            external_irq_deferred
        );

endmodule
