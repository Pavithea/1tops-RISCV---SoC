class g6_clint_sequence extends g6_reg_sequence;

    `uvm_object_utils(g6_clint_sequence)

    function new(string name = "g6_clint_sequence");
        super.new(name);
    endfunction

    virtual task body();
        test_clint();
    endtask

endclass


class clint_reg_test extends all_reg_test;

    `uvm_component_utils(clint_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);

        g6_clint_sequence seq;

        phase.raise_objection(this);

        // CLINT register address coverage
        env.scb.add_reg(32'h10005000, "CLINT MSIP");
        env.scb.add_reg(32'h10005008, "CLINT MTIMECMP_LO");
        env.scb.add_reg(32'h1000500C, "CLINT MTIMECMP_HI");
        env.scb.add_reg(32'h10005010, "CLINT MTIME_LO");
        env.scb.add_reg(32'h10005014, "CLINT MTIME_HI");
        env.scb.add_reg(32'h10005018, "CLINT MTIME_FREQ");

        // Create the CLINT register sequence
        seq = g6_clint_sequence::type_id::create("seq");

        seq.vif = vif;
        seq.scb = env.scb;

        // Start sequence through AXI sequencer
        seq.start(env.agent.seqr);

        env.scb.complete = 1;

        phase.drop_objection(this);

    endtask

endclass
