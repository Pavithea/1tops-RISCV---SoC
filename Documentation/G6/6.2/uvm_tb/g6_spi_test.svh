class g6_spi_sequence extends g6_reg_sequence;

    `uvm_object_utils(g6_spi_sequence)

    function new(string name = "g6_spi_sequence");
        super.new(name);
    endfunction

    virtual task body();
        test_spi();
    endtask

endclass


class spi_reg_test extends all_reg_test;

    `uvm_component_utils(spi_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);

        g6_spi_sequence seq;

        phase.raise_objection(this);

        env.scb.add_reg(32'h10002000, "SPI CTRL");
        env.scb.add_reg(32'h10002004, "SPI STATUS");
        env.scb.add_reg(32'h10002008, "SPI TX");
        env.scb.add_reg(32'h1000200C, "SPI RX");
        env.scb.add_reg(32'h10002010, "SPI CLKDIV");

        seq = g6_spi_sequence::type_id::create("seq");

        seq.vif = vif;
        seq.scb = env.scb;

        seq.start(env.agent.seqr);

        env.scb.complete = 1;

        phase.drop_objection(this);

    endtask

endclass
