`timescale 1ns/1fs

module tb_csr_reg;

    reg clk;
    reg rst;

    reg [31:0] addr;
    reg [31:0] wdata;
    reg [31:0] pc;

    reg timer_irq_pending;
    reg software_irq_pending;
    reg external_irq_pending;

    reg exception;
    reg [31:0] exception_cause;
    reg [31:0] exception_value;

    reg csr_rd;
    reg csr_wr;
    reg is_mret;
    reg [31:0] inst;

    wire [31:0] rdata;
    wire [31:0] epc;
    wire epc_taken;
    wire irq_taken;
    wire timer_irq_taken;
    wire software_irq_taken;
    wire external_irq_taken;

    integer pass_count;
    integer fail_count;
    integer test_count;
    integer directed_count;
    integer random_count;
    integer initial_seed;
    integer seed;
    integer i;

    reg [31:0] model_mstatus;
    reg [31:0] model_mie;
    reg [31:0] model_mtvec;
    reg [31:0] model_mscratch;
    reg [31:0] model_mepc;
    reg [31:0] model_mcause;
    reg [31:0] model_mtval;

    reg [31:0] random_value;
    reg [11:0] random_csr;
    reg [2:0] random_funct3;
    reg [4:0] random_rs1;

    csr_reg dut (
        .clk(clk),
        .rst(rst),
        .addr(addr),
        .wdata(wdata),
        .pc(pc),
        .timer_irq_pending(timer_irq_pending),
        .software_irq_pending(software_irq_pending),
        .external_irq_pending(external_irq_pending),
        .exception(exception),
        .exception_cause(exception_cause),
        .exception_value(exception_value),
        .csr_rd(csr_rd),
        .csr_wr(csr_wr),
        .is_mret(is_mret),
        .inst(inst),
        .rdata(rdata),
        .epc(epc),
        .epc_taken(epc_taken),
        .irq_taken(irq_taken),
        .timer_irq_taken(timer_irq_taken),
        .software_irq_taken(software_irq_taken),
        .external_irq_taken(external_irq_taken)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    function [31:0] make_csr_inst;
        input [11:0] csr_addr;
        input [4:0]  rs1_field;
        input [2:0]  funct3_field;
        input [4:0]  rd_field;
        begin
            make_csr_inst = {
                csr_addr,
                rs1_field,
                funct3_field,
                rd_field,
                7'b1110011
            };
        end
    endfunction

    function [31:0] model_mip;
        input dummy;
        begin
            model_mip =
                (software_irq_pending ? 32'h00000008 : 32'h0) |
                (timer_irq_pending    ? 32'h00000080 : 32'h0) |
                (external_irq_pending ? 32'h00000800 : 32'h0);
        end
    endfunction

    function [31:0] model_read;
        input [11:0] csr_addr;
        begin
            case (csr_addr)
                12'h300: model_read = model_mstatus;
                12'h301: model_read = 32'h0;
                12'h304: model_read = model_mie;
                12'h305: model_read = model_mtvec;
                12'h310: model_read = 32'h00000000;
                12'h340: model_read = model_mscratch;
                12'h341: model_read = model_mepc;
                12'h342: model_read = model_mcause;
                12'h343: model_read = model_mtval;
                12'h344: model_read = model_mip(1'b0);
                12'hF11,
                12'hF12,
                12'hF13,
                12'hF14,
                12'hF15: model_read = 32'h0;
                default: model_read = 32'h0;
            endcase
        end
    endfunction

    function [31:0] warl;
        input [11:0] csr_addr;
        input [31:0] value;
        begin
            case (csr_addr)
                12'h300: warl = (value & 32'h00000888) | 32'h00001800;
                12'h304: warl = value & 32'h00000888;
                12'h305: warl = value & 32'hfffffffc;
                12'h310: warl = 32'h00000000;
                12'h341: warl = value & 32'hfffffffc;
                default: warl = value;
            endcase
        end
    endfunction

    function write_effective;
        input [2:0] f3;
        input [4:0] rs1_field;
        begin
            case (f3)
                3'b001, 3'b101: write_effective = 1'b1;
                3'b010, 3'b011,
                3'b110, 3'b111: write_effective = (rs1_field != 5'd0);
                default: write_effective = 1'b0;
            endcase
        end
    endfunction

    function [31:0] write_value;
        input [2:0] f3;
        input [31:0] old_value;
        input [31:0] rs1_value;
        input [31:0] zimm_value;
        begin
            case (f3)
                3'b001: write_value = rs1_value;
                3'b010: write_value = old_value | rs1_value;
                3'b011: write_value = old_value & ~rs1_value;
                3'b101: write_value = zimm_value;
                3'b110: write_value = old_value | zimm_value;
                3'b111: write_value = old_value & ~zimm_value;
                default: write_value = old_value;
            endcase
        end
    endfunction

    task model_commit;
        input [11:0] csr_addr;
        input [31:0] value;
        begin
            case (csr_addr)
                12'h300: model_mstatus  = warl(csr_addr, value);
                12'h301: begin end
                12'h304: model_mie      = warl(csr_addr, value);
                12'h305: model_mtvec    = warl(csr_addr, value);
                12'h310: begin end
                12'h340: model_mscratch = value;
                12'h341: model_mepc     = warl(csr_addr, value);
                12'h342: model_mcause   = value;
                12'h343: model_mtval    = value;
                default: begin end
            endcase
        end
    endtask

    task check_value;
        input [31:0] actual;
        input [31:0] expected;
        input [8*48-1:0] name;
        begin
            test_count = test_count + 1;
            if (actual === expected) begin
                pass_count = pass_count + 1;
                if (test_count <= 80)
                    $display("[PASS] %-30s expected=%08h actual=%08h",
                             name, expected, actual);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %-30s test=%0d expected=%08h actual=%08h",
                         name, test_count, expected, actual);
            end
        end
    endtask

    task read_csr_check;
        input [11:0] csr_addr;
        input [8*48-1:0] name;
        reg [31:0] expected;
        begin
            /*
             * Synchronize CSR readback after sequential writes.
             */
            @(negedge clk);

            inst   = make_csr_inst(csr_addr, 5'd0, 3'b010, 5'd1);
            csr_rd = 1'b1;
            #1;
            expected = model_read(csr_addr);
            check_value(rdata, expected, name);
            csr_rd = 1'b0;
        end
    endtask

    task write_csr_check;
        input [11:0] csr_addr;
        input [2:0]  f3;
        input [4:0]  rs1_field;
        input [31:0] source_value;
        input [8*48-1:0] name;

        reg [31:0] old_value;
        reg [31:0] new_value;
        begin
            old_value = model_read(csr_addr);

            @(negedge clk);
            inst   = make_csr_inst(csr_addr, rs1_field, f3, 5'd1);
            wdata  = source_value;
            csr_wr = 1'b1;
            csr_rd = 1'b1;
            #1;
            check_value(rdata, old_value, {name, "_OLD"});

            @(posedge clk);
            #1;
            csr_wr = 1'b0;
            csr_rd = 1'b0;

            if (write_effective(f3, rs1_field)) begin
                new_value = write_value(
                    f3,
                    old_value,
                    source_value,
                    {27'b0, rs1_field}
                );
                model_commit(csr_addr, new_value);
            end

            read_csr_check(csr_addr, {name, "_NEW"});
        end
    endtask

    task pulse_exception;
        input [31:0] t_pc;
        input [31:0] cause;
        input [31:0] value;
        input [8*48-1:0] name;
        begin
            @(negedge clk);
            pc = t_pc;
            exception_cause = cause;
            exception_value = value;
            exception = 1'b1;

            @(posedge clk);
            #1;
            exception = 1'b0;

            model_mepc   = t_pc;
            model_mcause = cause;
            model_mtval  = value;
            model_mstatus[7] = model_mstatus[3];
            model_mstatus[3] = 1'b0;
            model_mstatus[12:11] = 2'b11;

            check_value({31'b0,epc_taken},32'd1,{name,"_TAKEN"});
            check_value(epc,model_mtvec,{name,"_EPC"});
            read_csr_check(12'h341,{name,"_MEPC"});
            read_csr_check(12'h342,{name,"_MCAUSE"});
            read_csr_check(12'h343,{name,"_MTVAL"});
            read_csr_check(12'h300,{name,"_MSTATUS"});
        end
    endtask

    task pulse_mret;
        input [8*48-1:0] name;
        begin
            @(negedge clk);
            is_mret = 1'b1;
            @(posedge clk);
            #1;
            is_mret = 1'b0;

            model_mstatus[3] = model_mstatus[7];
            model_mstatus[7] = 1'b1;
            model_mstatus[12:11] = 2'b11;

            check_value({31'b0,epc_taken},32'd1,{name,"_TAKEN"});
            check_value(epc,model_mepc,{name,"_EPC"});
            read_csr_check(12'h300,{name,"_MSTATUS"});
        end
    endtask

    task pulse_interrupt_check;
        input [2:0] which;
        input [31:0] t_pc;
        input [31:0] expected_cause;
        input [8*48-1:0] name;

        begin
            /*
             * Drive pending interrupt sources on the falling edge.
             * At this point the enables are still active.
             */
            @(negedge clk);

            pc = t_pc;

            timer_irq_pending     = which[0];
            software_irq_pending  = which[1];
            external_irq_pending  = which[2];

            /*
             * The acceptance outputs are combinational.
             * Check them before the trap-entry rising edge clears MIE.
             */
            #1;

            check_value(
                {31'b0, irq_taken},
                32'd1,
                {name, "_IRQ"}
            );

            check_value(
                {
                    29'b0,
                    external_irq_taken,
                    software_irq_taken,
                    timer_irq_taken
                },
                (expected_cause == 32'd11) ? 32'b100 :
                (expected_cause == 32'd3 ) ? 32'b010 :
                                             32'b001,
                {name, "_SOURCE"}
            );

            /*
             * The next rising edge commits trap entry.
             */
            @(posedge clk);
            #1;

            model_mepc   = t_pc;
            model_mcause = 32'h80000000 | expected_cause;
            model_mtval  = 32'h00000000;

            model_mstatus[7]     = model_mstatus[3];
            model_mstatus[3]     = 1'b0;
            model_mstatus[12:11] = 2'b11;

            check_value(
                {31'b0, epc_taken},
                32'd1,
                {name, "_TAKEN"}
            );

            check_value(
                epc,
                model_mtvec,
                {name, "_EPC"}
            );

            /*
             * Pending inputs can now be removed.
             */
            timer_irq_pending     = 1'b0;
            software_irq_pending  = 1'b0;
            external_irq_pending  = 1'b0;

            read_csr_check(
                12'h341,
                {name, "_MEPC"}
            );

            read_csr_check(
                12'h342,
                {name, "_MCAUSE"}
            );

            read_csr_check(
                12'h343,
                {name, "_MTVAL"}
            );
        end
    endtask

    task check_masked_source;
        input [2:0] which;
        input [8*48-1:0] name;
        begin
            @(negedge clk);
            timer_irq_pending    = which[0];
            software_irq_pending = which[1];
            external_irq_pending = which[2];
            #1;
            check_value({31'b0, irq_taken}, 32'd0, {name, "_IRQ"});
            check_value({29'b0, external_irq_taken,
                         software_irq_taken, timer_irq_taken},
                        32'd0, {name, "_SOURCE"});
            timer_irq_pending    = 1'b0;
            software_irq_pending = 1'b0;
            external_irq_pending = 1'b0;
        end
    endtask

    task check_epc_taken_clears;
        input [8*48-1:0] name;
        begin
            @(posedge clk);
            #1;
            check_value({31'b0, epc_taken}, 32'd0, name);
        end
    endtask

    initial begin
        rst=0;
        addr=0; wdata=0; pc=0;
        timer_irq_pending=0;
        software_irq_pending=0;
        external_irq_pending=0;
        exception=0;
        exception_cause=0;
        exception_value=0;
        csr_rd=0;
        csr_wr=0;
        is_mret=0;
        inst=32'h00000013;

        pass_count=0;
        fail_count=0;
        test_count=0;
        random_count=10000;
        initial_seed=1;
        if ($value$plusargs("SEED=%d",initial_seed));
        seed=initial_seed;

        model_mstatus=32'h00001800;
        model_mie=0;
        model_mtvec=0;
        model_mscratch=0;
        model_mepc=0;
        model_mcause=0;
        model_mtval=0;

        $display("============================================================");
        $display(" RV32I MACHINE CSR UNIT VERIFICATION");
        $display("============================================================");

        // Synchronous reset
        @(negedge clk);
        rst=1'b1;
        @(posedge clk);
        #1;
        rst=1'b0;

        read_csr_check(12'h300,"RESET_MSTATUS");
        read_csr_check(12'h301,"RESET_MISA");
        read_csr_check(12'h304,"RESET_MIE");
        read_csr_check(12'h305,"RESET_MTVEC");
        read_csr_check(12'h310,"RESET_MSTATUSH");
        read_csr_check(12'h340,"RESET_MSCRATCH");
        read_csr_check(12'h341,"RESET_MEPC");
        read_csr_check(12'h342,"RESET_MCAUSE");
        read_csr_check(12'h343,"RESET_MTVAL");
        read_csr_check(12'hF11,"READ_MVENDORID");
        read_csr_check(12'hF12,"READ_MARCHID");
        read_csr_check(12'hF13,"READ_MIMPID");
        read_csr_check(12'hF14,"READ_MHARTID");
        read_csr_check(12'hF15,"READ_MCONFIGPTR");
        read_csr_check(12'h777,"READ_UNIMPLEMENTED");

        // Basic CSR semantics and WARL behavior
        write_csr_check(12'h340,3'b001,5'd1,32'h12345678,"CSRRW_MSCRATCH");
        write_csr_check(12'h340,3'b010,5'd1,32'h0000000F,"CSRRS_MSCRATCH");
        write_csr_check(12'h340,3'b011,5'd1,32'h00000003,"CSRRC_MSCRATCH");
        write_csr_check(12'h340,3'b101,5'd5,32'hDEADBEEF,"CSRRWI_MSCRATCH");
        write_csr_check(12'h340,3'b110,5'd2,32'h0,"CSRRSI_MSCRATCH");
        write_csr_check(12'h340,3'b111,5'd1,32'h0,"CSRRCI_MSCRATCH");

        // Zero-source suppression
        write_csr_check(12'h340,3'b010,5'd0,32'hFFFFFFFF,"CSRRS_X0_NO_WRITE");
        write_csr_check(12'h340,3'b011,5'd0,32'hFFFFFFFF,"CSRRC_X0_NO_WRITE");
        write_csr_check(12'h340,3'b110,5'd0,32'h0,"CSRRSI_ZERO_NO_WRITE");
        write_csr_check(12'h340,3'b111,5'd0,32'h0,"CSRRCI_ZERO_NO_WRITE");

        write_csr_check(12'h300,3'b001,5'd1,32'hFFFFFFFF,"WARL_MSTATUS");
        write_csr_check(12'h304,3'b001,5'd1,32'hFFFFFFFF,"WARL_MIE");
        write_csr_check(12'h305,3'b001,5'd1,32'h1234567B,"WARL_MTVEC");
        write_csr_check(12'h310,3'b001,5'd1,32'hFFFFFFFF,"WARL_MSTATUSH_ZERO");
        write_csr_check(12'h341,3'b001,5'd1,32'hABCDEF03,"WARL_MEPC");
        write_csr_check(12'h342,3'b001,5'd1,32'hDEADBEEF,"WRITE_MCAUSE");
        write_csr_check(12'h343,3'b001,5'd1,32'hCAFEBABE,"WRITE_MTVAL");

        // Read-only/no-op CSR writes
        write_csr_check(12'h301,3'b001,5'd1,32'hFFFFFFFF,"WRITE_MISA_NO_EFFECT");
        write_csr_check(12'h344,3'b001,5'd1,32'hFFFFFFFF,"WRITE_MIP_NO_EFFECT");
        write_csr_check(12'hF11,3'b001,5'd1,32'hFFFFFFFF,"WRITE_VENDOR_NO_EFFECT");

        /*
         * Keep interrupt acceptance disabled while checking mip.
         */
        write_csr_check(
            12'h300,
            3'b001,
            5'd1,
            32'h00001800,
            "DISABLE_GLOBAL_FOR_MIP"
        );

        write_csr_check(
            12'h304,
            3'b001,
            5'd1,
            32'h00000000,
            "DISABLE_MIE_FOR_MIP"
        );

        // Live mip reflection
        software_irq_pending=1;
        read_csr_check(12'h344,"MIP_MSIP");
        software_irq_pending=0;
        timer_irq_pending=1;
        read_csr_check(12'h344,"MIP_MTIP");
        timer_irq_pending=0;
        external_irq_pending=1;
        read_csr_check(12'h344,"MIP_MEIP");
        software_irq_pending=1;
        timer_irq_pending=1;
        external_irq_pending=1;
        read_csr_check(12'h344,"MIP_ALL_THREE");
        software_irq_pending=0;
        timer_irq_pending=0;
        external_irq_pending=0;

        // Program mtvec and enable all machine interrupts + global MIE
        write_csr_check(12'h305,3'b001,5'd1,32'h00000101,"SET_MTVEC");
        write_csr_check(12'h304,3'b001,5'd1,32'h00000888,"ENABLE_ALL_MIE");
        write_csr_check(12'h300,3'b001,5'd1,32'h00001808,"ENABLE_GLOBAL_MIE");

        // Exception priority over simultaneous interrupt
        @(negedge clk);
        pc=32'h00002000;
        exception=1;
        exception_cause=32'd2;
        exception_value=32'hFFFFFFFF;
        external_irq_pending=1;
        @(posedge clk);
        #1;
        exception=0;
        external_irq_pending=0;
        model_mepc=32'h00002000;
        model_mcause=32'd2;
        model_mtval=32'hFFFFFFFF;
        model_mstatus[7]=model_mstatus[3];
        model_mstatus[3]=0;
        model_mstatus[12:11]=2'b11;
        check_value({31'b0,irq_taken},32'd0,"EXCEPTION_PRIORITY_IRQ_BLOCKED");
        check_value({31'b0,epc_taken},32'd1,"EXCEPTION_PRIORITY_TAKEN");
        read_csr_check(12'h342,"EXCEPTION_PRIORITY_MCAUSE");

        // Restore MIE and test interrupt priority
        pulse_mret("MRET_AFTER_EXCEPTION");
        write_csr_check(12'h300,3'b001,5'd1,32'h00001808,"REENABLE_GLOBAL_1");
        pulse_interrupt_check(3'b111,32'h00003000,32'd11,"IRQ_PRIORITY_EXTERNAL");

        pulse_mret("MRET_AFTER_EXT");
        write_csr_check(12'h300,3'b001,5'd1,32'h00001808,"REENABLE_GLOBAL_2");
        pulse_interrupt_check(3'b011,32'h00004000,32'd3,"IRQ_PRIORITY_SOFTWARE");

        pulse_mret("MRET_AFTER_SOFT");
        write_csr_check(12'h300,3'b001,5'd1,32'h00001808,"REENABLE_GLOBAL_3");
        pulse_interrupt_check(3'b001,32'h00005000,32'd7,"IRQ_TIMER");

        // Masked interrupt must not be accepted
        pulse_mret("MRET_AFTER_TIMER");
        write_csr_check(12'h304,3'b001,5'd1,32'h00000000,"DISABLE_ALL_MIE");
        write_csr_check(12'h300,3'b001,5'd1,32'h00001808,"GLOBAL_ON_MASKED");
        @(negedge clk);
        timer_irq_pending=1;
        @(posedge clk);
        #1;
        timer_irq_pending=0;
        check_value({31'b0,irq_taken},32'd0,"MASKED_IRQ_NOT_TAKEN");
        check_value({31'b0,epc_taken},32'd0,"MASKED_IRQ_NO_REDIRECT");

        // Global MIE mask: pending bits remain visible, but no interrupt is accepted.
        write_csr_check(12'h304,3'b001,5'd1,32'h00000888,"MASK_GLOBAL_ALL_MIE_ON");
        write_csr_check(12'h300,3'b001,5'd1,32'h00001800,"MASK_GLOBAL_MIE_OFF");
        @(negedge clk);
        timer_irq_pending=1;
        software_irq_pending=1;
        external_irq_pending=1;
        #1;
        inst=make_csr_inst(12'h344,5'd0,3'b010,5'd1);
        csr_rd=1'b1;
        #1;
        check_value(rdata,32'h00000888,"GLOBAL_MASK_MIP_VISIBLE");
        check_value({31'b0,irq_taken},32'd0,"GLOBAL_MASK_IRQ_NOT_TAKEN");
        csr_rd=1'b0;
        timer_irq_pending=0;
        software_irq_pending=0;
        external_irq_pending=0;

        // Individual mie mask checks with global MIE enabled.
        write_csr_check(12'h300,3'b001,5'd1,32'h00001808,"MASK_TEST_GLOBAL_ON");

        write_csr_check(12'h304,3'b001,5'd1,32'h00000808,"MASK_TIMER_ONLY");
        check_masked_source(3'b001,"MTIE_DISABLED");

        write_csr_check(12'h304,3'b001,5'd1,32'h00000880,"MASK_SOFTWARE_ONLY");
        check_masked_source(3'b010,"MSIE_DISABLED");

        write_csr_check(12'h304,3'b001,5'd1,32'h00000088,"MASK_EXTERNAL_ONLY");
        check_masked_source(3'b100,"MEIE_DISABLED");

        // epc_taken must be a one-cycle pulse.
        write_csr_check(12'h305,3'b001,5'd1,32'h00000100,"PULSE_TEST_MTVEC");
        pulse_exception(32'h00006000,32'd2,32'hDEADCAFE,"PULSE_TEST_EXCEPTION");
        check_epc_taken_clears("EPC_TAKEN_CLEARS_AFTER_EXCEPTION");

        pulse_mret("PULSE_TEST_MRET");
        check_epc_taken_clears("EPC_TAKEN_CLEARS_AFTER_MRET");

        // Restore a quiet state before random CSR operations.
        write_csr_check(12'h304,3'b001,5'd1,32'h00000000,"RANDOM_DISABLE_MIE");
        write_csr_check(12'h300,3'b001,5'd1,32'h00001800,"RANDOM_DISABLE_GLOBAL");

        /*
         * Inactive-interface toggle sweep.
         *
         * These inputs remain functionally inactive because csr_rd, csr_wr,
         * exception, is_mret and all interrupt-pending inputs are clear.
         * The sweep verifies full controllability of the wide interface buses
         * and allows the idle epc output to track all pc bits.
         */
        $display("------------------------------------------------------------");
        $display("Running inactive-interface toggle sweep");
        $display("------------------------------------------------------------");

        csr_rd                  = 1'b0;
        csr_wr                  = 1'b0;
        exception               = 1'b0;
        is_mret                 = 1'b0;
        timer_irq_pending       = 1'b0;
        software_irq_pending    = 1'b0;
        external_irq_pending    = 1'b0;

        @(negedge clk);
        addr                    = 32'h00000000;
        pc                      = 32'h00000000;
        exception_cause         = 32'h00000000;
        exception_value         = 32'h00000000;
        inst                    = 32'h00000000;
        @(posedge clk);
        #1;

        @(negedge clk);
        addr                    = 32'hFFFFFFFF;
        pc                      = 32'hFFFFFFFF;
        exception_cause         = 32'hFFFFFFFF;
        exception_value         = 32'hFFFFFFFF;
        inst                    = 32'hFFFFFFFF;
        @(posedge clk);
        #1;

        @(negedge clk);
        addr                    = 32'h00000000;
        pc                      = 32'h00000000;
        exception_cause         = 32'h00000000;
        exception_value         = 32'h00000000;
        inst                    = 32'h00000013;
        @(posedge clk);
        #1;

        // Random CSR operations over writable CSRs only
        directed_count=test_count;
        $display("------------------------------------------------------------");
        $display("Starting %0d random CSR operations",random_count);
        $display("------------------------------------------------------------");

        for (i=0;i<random_count;i=i+1) begin
            case ($random(seed) & 7)
                0: random_csr=12'h300;
                1: random_csr=12'h304;
                2: random_csr=12'h305;
                3: random_csr=12'h340;
                4: random_csr=12'h341;
                5: random_csr=12'h342;
                6: random_csr=12'h343;
                default: random_csr=12'h777;
            endcase

            case ($random(seed) & 7)
                1: random_funct3=3'b001;
                2: random_funct3=3'b010;
                3: random_funct3=3'b011;
                5: random_funct3=3'b101;
                6: random_funct3=3'b110;
                default: random_funct3=3'b111;
            endcase

            random_rs1=$random(seed);
            random_value=$random(seed);
            write_csr_check(
                random_csr,
                random_funct3,
                random_rs1,
                random_value,
                "RANDOM_CSR"
            );
        end

        $display("============================================================");
        $display(" CSR_REG UNIT TEST SUMMARY");
        $display("============================================================");
        $display("Directed checks : %0d",directed_count);
        $display("Random ops      : %0d",random_count);
        $display("Total checks    : %0d",test_count);
        $display("Pass count      : %0d",pass_count);
        $display("Fail count      : %0d",fail_count);
        $display("Initial seed    : %0d",initial_seed);
        $display("============================================================");

        /*
         * Each random write_csr_check performs two checks:
         * old CSR value and post-write CSR value.
         */
        if ((fail_count==0) &&
            (pass_count==test_count) &&
            (test_count==directed_count+(2*random_count))) begin
            $display("[PASS] CSR_REG UNIT SIGNOFF");
            $display("* TEST PASS *");
            $finish;
        end
        else begin
            $display("[FAIL] CSR_REG UNIT SIGNOFF");
            $display("* TEST FAIL *");
            $finish(1);
        end
    end

endmodule
