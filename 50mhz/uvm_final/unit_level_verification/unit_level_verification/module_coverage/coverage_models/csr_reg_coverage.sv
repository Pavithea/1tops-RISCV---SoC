`timescale 1ns/1fs

module csr_reg_coverage (
    input logic        clk,
    input logic        rst,

    input logic [31:0] wdata,
    input logic [31:0] pc,

    input logic        timer_irq_pending,
    input logic        software_irq_pending,
    input logic        external_irq_pending,

    input logic        exception,
    input logic [31:0] exception_cause,
    input logic [31:0] exception_value,

    input logic        csr_rd,
    input logic        csr_wr,
    input logic        is_mret,
    input logic [31:0] inst,

    input logic [31:0] rdata,
    input logic [31:0] epc,
    input logic        epc_taken,

    input logic        irq_taken,
    input logic        timer_irq_taken,
    input logic        software_irq_taken,
    input logic        external_irq_taken,

    input logic        interrupt_take,

    input logic [31:0] mscratch,
    input logic [31:0] csr_mem [0:5]
);

    wire [11:0] csr_addr;
    wire [2:0]  csr_funct3;
    wire [4:0]  csr_rs1;

    assign csr_addr   = inst[31:20];
    assign csr_funct3 = inst[14:12];
    assign csr_rs1    = inst[19:15];

    logic write_effective;
    logic [1:0] trap_event;
    logic reset_seen;

    //------------------------------------------------------------
    // Effective CSR-write classification
    //------------------------------------------------------------
    always_comb begin
        case (csr_funct3)
            3'b001,
            3'b101:
                write_effective = 1'b1;

            3'b010,
            3'b011,
            3'b110,
            3'b111:
                write_effective = (csr_rs1 != 5'd0);

            default:
                write_effective = 1'b0;
        endcase
    end

    //------------------------------------------------------------
    // Trap/control classification with architectural priority
    //------------------------------------------------------------
    always_comb begin
        if (exception)
            trap_event = 2'd1;
        else if (irq_taken)
            trap_event = 2'd2;
        else if (is_mret)
            trap_event = 2'd3;
        else
            trap_event = 2'd0;
    end

    initial reset_seen = 1'b0;

    always @(posedge clk) begin
        if (rst)
            reset_seen <= 1'b1;
    end

    covergroup cg_csr_reg with function sample();

        option.per_instance = 1;

        //--------------------------------------------------------
        // All supported Zicsr operation encodings
        //--------------------------------------------------------
        cp_csr_operation: coverpoint csr_funct3
            iff (csr_rd || csr_wr) {

            bins csrrw  = {3'b001};
            bins csrrs  = {3'b010};
            bins csrrc  = {3'b011};
            bins csrrwi = {3'b101};
            bins csrrsi = {3'b110};
            bins csrrci = {3'b111};
        }

        //--------------------------------------------------------
        // Every implemented read address plus unimplemented access
        //--------------------------------------------------------
        cp_read_address: coverpoint csr_addr iff (csr_rd) {
            bins mstatus    = {12'h300};
            bins misa       = {12'h301};
            bins mie        = {12'h304};
            bins mtvec      = {12'h305};
            bins mstatush   = {12'h310};
            bins mscratch   = {12'h340};
            bins mepc       = {12'h341};
            bins mcause     = {12'h342};
            bins mtval      = {12'h343};
            bins mip        = {12'h344};
            bins mvendorid  = {12'hF11};
            bins marchid    = {12'hF12};
            bins mimpid     = {12'hF13};
            bins mhartid    = {12'hF14};
            bins mconfigptr = {12'hF15};
            bins other      = default;
        }

        //--------------------------------------------------------
        // CSR write-target classifications
        //--------------------------------------------------------
        cp_write_address: coverpoint csr_addr iff (csr_wr) {
            bins writable = {
                12'h300,
                12'h304,
                12'h305,
                12'h340,
                12'h341,
                12'h342,
                12'h343
            };

            bins warl_no_effect = {
                12'h301,
                12'h310
            };

            bins live_read_only = {12'h344};

            bins machine_information = {
                12'hF11,
                12'hF12,
                12'hF13,
                12'hF14,
                12'hF15
            };

            bins other = default;
        }

        //--------------------------------------------------------
        // Idle, suppressed and committed writes
        //--------------------------------------------------------
        cp_write_effective: coverpoint {
            csr_wr,
            write_effective
        } {
            bins no_write         = {2'b00, 2'b01};
            bins suppressed_write = {2'b10};
            bins effective_write  = {2'b11};
        }

        //--------------------------------------------------------
        // Zero-source suppression for set/clear operations
        //--------------------------------------------------------
        cp_set_clear_source: coverpoint
            (csr_rs1 == 5'd0)
            iff (
                csr_wr &&
                (
                    (csr_funct3 == 3'b010) ||
                    (csr_funct3 == 3'b011) ||
                    (csr_funct3 == 3'b110) ||
                    (csr_funct3 == 3'b111)
                )
            ) {

            bins nonzero_source = {1'b0};
            bins zero_source    = {1'b1};
        }

        //--------------------------------------------------------
        // Pending interrupt-source combinations
        //--------------------------------------------------------
        cp_pending_sources: coverpoint {
            external_irq_pending,
            software_irq_pending,
            timer_irq_pending
        } {
            bins none          = {3'b000};
            bins timer_only    = {3'b001};
            bins software_only = {3'b010};
            bins external_only = {3'b100};

            bins multiple_sources = {
                3'b011,
                3'b101,
                3'b110,
                3'b111
            };
        }

        //--------------------------------------------------------
        // Exact accepted interrupt source
        //--------------------------------------------------------
        cp_irq_source: coverpoint {
            external_irq_taken,
            software_irq_taken,
            timer_irq_taken
        } {
            bins none     = {3'b000};
            bins timer    = {3'b001};
            bins software = {3'b010};
            bins external = {3'b100};

            illegal_bins multiple_taken = {
                3'b011,
                3'b101,
                3'b110,
                3'b111
            };
        }

        //--------------------------------------------------------
        // Idle, exception, interrupt and MRET control paths
        //--------------------------------------------------------
        cp_trap_event: coverpoint trap_event {
            bins idle      = {2'd0};
            bins exception = {2'd1};
            bins interrupt = {2'd2};
            bins mret      = {2'd3};
        }

        //--------------------------------------------------------
        // Exception versus qualified interrupt priority
        //--------------------------------------------------------
        cp_exception_irq_priority: coverpoint {
            exception,
            interrupt_take
        } {
            bins idle             = {2'b00};
            bins interrupt_only   = {2'b01};
            bins exception_only   = {2'b10};
            bins simultaneous     = {2'b11};
        }

        //--------------------------------------------------------
        // Redirect output activity
        //--------------------------------------------------------
        cp_epc_taken: coverpoint epc_taken {
            bins not_taken = {1'b0};
            bins taken     = {1'b1};
        }

        //--------------------------------------------------------
        // mstatus MIE/MPIE stack states
        //--------------------------------------------------------
        cp_mstatus_stack: coverpoint {
            csr_mem[0][3],
            csr_mem[0][7]
        } {
            bins both_clear = {2'b00};
            bins mpie_only  = {2'b01};
            bins mie_only   = {2'b10};
            bins both_set   = {2'b11};
        }

        //--------------------------------------------------------
        // mie enable-mask states
        //--------------------------------------------------------
        cp_mie_mask: coverpoint {
            csr_mem[1][11],
            csr_mem[1][7],
            csr_mem[1][3]
        } {
            bins none_enabled = {3'b000};
            bins all_enabled  = {3'b111};

            bins partially_enabled = {
                3'b001,
                3'b010,
                3'b011,
                3'b100,
                3'b101,
                3'b110
            };
        }

        //--------------------------------------------------------
        // mcause exception and interrupt classifications
        //--------------------------------------------------------
        cp_mcause_class: coverpoint csr_mem[4] {
            bins synchronous_exception = {
                [32'h00000000:32'h0000001F]
            };

            bins software_interrupt = {32'h80000003};
            bins timer_interrupt    = {32'h80000007};
            bins external_interrupt = {32'h8000000B};
            bins other              = default;
        }

        //--------------------------------------------------------
        // mtval, mscratch and CSR read-data activity
        //--------------------------------------------------------
        cp_mtval_zero: coverpoint
            (csr_mem[5] == 32'h00000000) {
            bins nonzero = {1'b0};
            bins zero    = {1'b1};
        }

        cp_mscratch_zero: coverpoint
            (mscratch == 32'h00000000) {
            bins nonzero = {1'b0};
            bins zero    = {1'b1};
        }

        cp_rdata_zero: coverpoint
            (rdata == 32'h00000000)
            iff (csr_rd) {
            bins nonzero = {1'b0};
            bins zero    = {1'b1};
        }

        //--------------------------------------------------------
        // WARL alignment invariants
        //--------------------------------------------------------
        cp_mtvec_alignment: coverpoint csr_mem[2][1:0] {
            bins aligned = {2'b00};

            illegal_bins misaligned = {
                2'b01,
                2'b10,
                2'b11
            };
        }

        cp_mepc_alignment: coverpoint csr_mem[3][1:0] {
            bins aligned = {2'b00};

            illegal_bins misaligned = {
                2'b01,
                2'b10,
                2'b11
            };
        }

    endgroup

    cg_csr_reg cg_csr_reg_i = new();

    task automatic sample_coverage;
        begin
            if (
                reset_seen &&
                !$isunknown({
                    csr_addr,
                    csr_funct3,
                    csr_rs1,
                    csr_mem[0],
                    csr_mem[1],
                    csr_mem[2],
                    csr_mem[3],
                    csr_mem[4],
                    csr_mem[5],
                    mscratch,
                    rdata,
                    epc,
                    epc_taken,
                    irq_taken,
                    timer_irq_taken,
                    software_irq_taken,
                    external_irq_taken
                })
            )
                cg_csr_reg_i.sample();
        end
    endtask

    /*
     * Sequential state is sampled after nonblocking assignments.
     */
    always @(posedge clk) begin
        #1ps;
        sample_coverage();
    end

    /*
     * Short CSR reads and combinational interrupt qualification are
     * also sampled when their controlling signals change.
     */
    always @(
        csr_rd or
        csr_wr or
        inst or
        wdata or
        timer_irq_pending or
        software_irq_pending or
        external_irq_pending or
        exception or
        is_mret or
        rdata or
        irq_taken or
        timer_irq_taken or
        software_irq_taken or
        external_irq_taken
    ) begin
        #1ps;
        sample_coverage();
    end

endmodule
