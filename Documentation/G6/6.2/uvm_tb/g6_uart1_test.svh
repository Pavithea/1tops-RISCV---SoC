class g6_uart1_sequence extends g6_reg_sequence;

    `uvm_object_utils(g6_uart1_sequence)

    function new(string name = "g6_uart1_sequence");
        super.new(name);
    endfunction

    virtual task body();
        test_uart(32'h10004000);
    endtask

endclass


class uart1_reg_test extends all_reg_test;

    `uvm_component_utils(uart1_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);

        g6_uart1_sequence seq;

        phase.raise_objection(this);

        env.scb.add_reg(32'h10004000, "UART1 RBR/THR/DLL");
        env.scb.add_reg(32'h10004004, "UART1 IER/DLM");
        env.scb.add_reg(32'h10004008, "UART1 IIR/FCR");
        env.scb.add_reg(32'h1000400C, "UART1 LCR");
        env.scb.add_reg(32'h10004010, "UART1 MCR");
        env.scb.add_reg(32'h10004014, "UART1 LSR");
        env.scb.add_reg(32'h10004018, "UART1 MSR");
        env.scb.add_reg(32'h1000401C, "UART1 SCR");

        seq = g6_uart1_sequence::type_id::create("seq");

        seq.vif = vif;
        seq.scb = env.scb;

        seq.start(env.agent.seqr);

        env.scb.complete = 1;

        phase.drop_objection(this);

    endtask

endclass
