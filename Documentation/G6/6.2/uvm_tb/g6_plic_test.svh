class g6_plic_sequence extends g6_reg_sequence;

    `uvm_object_utils(g6_plic_sequence)

    function new(string name = "g6_plic_sequence");
        super.new(name);
    endfunction

    virtual task body();
        test_plic();
    endtask

endclass


class plic_reg_test extends all_reg_test;

    `uvm_component_utils(plic_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);

        g6_plic_sequence seq;

        phase.raise_objection(this);

        env.scb.add_reg(32'h10006000, "PLIC PRIORITY0");
        env.scb.add_reg(32'h10006004, "PLIC PRIORITY1");
        env.scb.add_reg(32'h10006008, "PLIC PRIORITY2");
        env.scb.add_reg(32'h1000600C, "PLIC PRIORITY3");
        env.scb.add_reg(32'h10006010, "PLIC PRIORITY4");
        env.scb.add_reg(32'h10006014, "PLIC PRIORITY5");
        env.scb.add_reg(32'h10007000, "PLIC PENDING");
        env.scb.add_reg(32'h10008000, "PLIC ENABLE");
        env.scb.add_reg(32'h10206000, "PLIC THRESHOLD");
        env.scb.add_reg(32'h10206004, "PLIC CLAIM/COMPLETE");

        seq = g6_plic_sequence::type_id::create("seq");

        seq.vif = vif;
        seq.scb = env.scb;

        seq.start(env.agent.seqr);

        env.scb.complete = 1;

        phase.drop_objection(this);

    endtask

endclass
