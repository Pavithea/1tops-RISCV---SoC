class g6_timer_sequence extends g6_reg_sequence;

    `uvm_object_utils(g6_timer_sequence)

    function new(string name = "g6_timer_sequence");
        super.new(name);
    endfunction

    virtual task body();
        test_timer();
    endtask

endclass


class timer_reg_test extends all_reg_test;

    `uvm_component_utils(timer_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);

        g6_timer_sequence seq;

        phase.raise_objection(this);

        // Register addresses for Timer-only coverage
        env.scb.add_reg(32'h10000000, "TIMER CTRL");
        env.scb.add_reg(32'h10000004, "TIMER COUNT");
        env.scb.add_reg(32'h10000008, "TIMER COMPARE");
        env.scb.add_reg(32'h1000000C, "TIMER STATUS");

        seq = g6_timer_sequence::type_id::create("seq");

        seq.vif = vif;
        seq.scb = env.scb;

        seq.start(env.agent.seqr);

        env.scb.complete = 1;

        phase.drop_objection(this);

    endtask

endclass
