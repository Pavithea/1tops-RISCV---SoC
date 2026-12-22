class g6_uart0_sequence extends g6_reg_sequence;

    `uvm_object_utils(g6_uart0_sequence)

    function new(string name = "g6_uart0_sequence");
        super.new(name);
    endfunction

    virtual task body();
        test_uart(32'h10003000);
    endtask

endclass


class uart0_reg_test extends all_reg_test;

    `uvm_component_utils(uart0_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);

        g6_uart0_sequence seq;

        phase.raise_objection(this);

        env.scb.add_reg(32'h10003000, "UART0 RBR/THR/DLL");
        env.scb.add_reg(32'h10003004, "UART0 IER/DLM");
        env.scb.add_reg(32'h10003008, "UART0 IIR/FCR");
        env.scb.add_reg(32'h1000300C, "UART0 LCR");
        env.scb.add_reg(32'h10003010, "UART0 MCR");
        env.scb.add_reg(32'h10003014, "UART0 LSR");
        env.scb.add_reg(32'h10003018, "UART0 MSR");
        env.scb.add_reg(32'h1000301C, "UART0 SCR");

        seq = g6_uart0_sequence::type_id::create("seq");

        seq.vif = vif;
        seq.scb = env.scb;

        seq.start(env.agent.seqr);

        env.scb.complete = 1;

        phase.drop_objection(this);

    endtask

endclass
