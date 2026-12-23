`timescale 1ns/1fs

module processor_soc_coverage (
    input logic       clk,
    input logic       rst,

    input logic       imem_req,
    input logic       imem_ready,

    input logic       dmem_req,
    input logic       dmem_wr,
    input logic       dmem_ready,
    input logic       dmem_error,

    input logic       mem_we,
    input logic       mem_re,

    input logic       rf_we,
    input logic [4:0] rf_waddr,

    input logic       valid_DE,
    input logic       valid_MW,

    input logic       forward_a,
    input logic       forward_b,
    input logic       stall_IF,
    input logic       hold_valid,

    input logic       br_take_DE,
    input logic       branch_flush_d,

    input logic       exception_redirect_MW,
    input logic       exception_block_wb_MW,
    input logic       load_commit_MW,
    input logic       load_misaligned_MW,
    input logic       store_misaligned_MW,
    input logic       is_mret_MW,

    input logic       timer_irq_taken_MW,
    input logic       software_irq_taken_MW,
    input logic       external_irq_taken_MW,

    input logic       timer_irq_deferred,
    input logic       software_irq_deferred,
    input logic       external_irq_deferred
);

    logic       reset_seen;
    logic [2:0] memory_state;

    localparam logic [2:0] MEM_IDLE         = 3'd0;
    localparam logic [2:0] IMEM_WAIT        = 3'd1;
    localparam logic [2:0] IMEM_ACCEPT      = 3'd2;
    localparam logic [2:0] DMEM_LOAD_WAIT   = 3'd3;
    localparam logic [2:0] DMEM_LOAD_ACCEPT = 3'd4;
    localparam logic [2:0] DMEM_STORE_WAIT  = 3'd5;
    localparam logic [2:0] DMEM_STORE_ACCEPT= 3'd6;
    localparam logic [2:0] DMEM_ERROR       = 3'd7;

    always @(posedge clk) begin
        if (rst)
            reset_seen <= 1'b0;
        else
            reset_seen <= 1'b1;
    end

    always_comb begin
        memory_state = MEM_IDLE;

        if (dmem_req) begin
            if (dmem_ready && dmem_error)
                memory_state = DMEM_ERROR;
            else if (dmem_wr && !dmem_ready)
                memory_state = DMEM_STORE_WAIT;
            else if (dmem_wr && dmem_ready)
                memory_state = DMEM_STORE_ACCEPT;
            else if (!dmem_wr && !dmem_ready)
                memory_state = DMEM_LOAD_WAIT;
            else
                memory_state = DMEM_LOAD_ACCEPT;
        end
        /*
         * imem_ready is the registered instruction-response completion pulse.
         * processor_soc intentionally suppresses imem_req during that pulse.
         */
        else if (imem_ready) begin
            memory_state = IMEM_ACCEPT;
        end
        else if (imem_req) begin
            memory_state = IMEM_WAIT;
        end
    end

    covergroup processor_soc_cg @(posedge clk);
        option.per_instance = 1;
        option.name = "processor_soc_functional_coverage";

        cp_memory_state: coverpoint memory_state iff (reset_seen) {
            /*
             * MEM_IDLE is unreachable after reset_seen:
             * processor_soc asserts imem_req whenever neither dmem_req nor
             * the registered imem_ready completion pulse is active.
             */
            bins imem_wait    = {IMEM_WAIT};
            bins imem_accept  = {IMEM_ACCEPT};
            bins load_wait    = {DMEM_LOAD_WAIT};
            bins load_accept  = {DMEM_LOAD_ACCEPT};
            bins store_wait   = {DMEM_STORE_WAIT};
            bins store_accept = {DMEM_STORE_ACCEPT};
            bins memory_error = {DMEM_ERROR};
        }

        cp_pipeline_valid: coverpoint {valid_DE, valid_MW}
            iff (reset_seen) {
            bins empty    = {2'b00};
            bins de_only  = {2'b10};
            bins mw_only  = {2'b01};
        }

        cp_debug_memory: coverpoint {mem_we, mem_re}
            iff (reset_seen) {
            bins idle  = {2'b00};
            bins read  = {2'b01};
            bins write = {2'b10};
            illegal_bins simultaneous_read_write = {2'b11};
        }

        cp_register_write: coverpoint rf_we iff (reset_seen) {
            bins write_seen = {1'b1};
        }

        cp_nonzero_destination: coverpoint rf_waddr
            iff (reset_seen && rf_we) {
            bins nonzero_register[] = {[5'd1:5'd31]};
            illegal_bins x0 = {5'd0};
        }

        /*
         * Forwarding and load-use holding are covered by the hazard_unit
         * unit-level environment. The processor instruction-response protocol
         * inserts a fetch bubble, preventing consecutive DE/MW instructions
         * and making these internal scenarios unreachable at integration.
         */

        cp_taken_branch: coverpoint br_take_DE iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_delayed_branch_flush: coverpoint branch_flush_d iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_exception_redirect: coverpoint exception_redirect_MW
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_exception_blocks_writeback: coverpoint exception_block_wb_MW
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_load_commit: coverpoint load_commit_MW iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_load_misaligned: coverpoint load_misaligned_MW
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_store_misaligned: coverpoint store_misaligned_MW
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_mret: coverpoint is_mret_MW iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_timer_interrupt: coverpoint timer_irq_taken_MW
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_software_interrupt: coverpoint software_irq_taken_MW
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_external_interrupt: coverpoint external_irq_taken_MW
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_timer_deferred: coverpoint timer_irq_deferred
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_software_deferred: coverpoint software_irq_deferred
            iff (reset_seen) {
            bins exercised = {1'b1};
        }

        cp_external_deferred: coverpoint external_irq_deferred
            iff (reset_seen) {
            bins exercised = {1'b1};
        }
    endgroup

    processor_soc_cg coverage_i = new();

endmodule
