`timescale 1ns/1fs

module pc_assertions (
    input logic        clk,
    input logic        rst,
    input logic        en,
    input logic [31:0] pc_in,
    input logic [31:0] pc_out
);

    /*
     * The RTL uses synchronous reset. At simulation startup, pc_out
     * is legitimately X until a rising edge samples rst=1.
     *
     * reset_seen prevents normal-operation assertions from using
     * uninitialized pc_out or invalid $past history.
     */
    logic reset_seen;

    initial reset_seen = 1'b0;

    always @(posedge clk) begin
        if (rst)
            reset_seen <= 1'b1;
    end

    default clocking cb @(posedge clk);
    endclocking

    //------------------------------------------------------------
    // Synchronous reset must clear PC
    //------------------------------------------------------------
    property p_reset_clears_pc;
        rst |=> (pc_out == 32'h00000000);
    endproperty

    a_reset_clears_pc:
        assert property (p_reset_clears_pc)
        else $error(
            "[ASSERT][PC] Reset failed: pc_out=%08h",
            pc_out
        );

    //------------------------------------------------------------
    // Enable loads the previously sampled pc_in
    //------------------------------------------------------------
    property p_enable_loads_pc;
        disable iff (!reset_seen)
        (!rst && en) |=> (pc_out == $past(pc_in));
    endproperty

    a_enable_loads_pc:
        assert property (p_enable_loads_pc)
        else $error(
            "[ASSERT][PC] Enable-load failed: expected=%08h actual=%08h",
            $past(pc_in),
            pc_out
        );

    //------------------------------------------------------------
    // Disable holds previous PC
    //------------------------------------------------------------
    property p_disable_holds_pc;
        disable iff (!reset_seen)
        (!rst && !en) |=> (pc_out == $past(pc_out));
    endproperty

    a_disable_holds_pc:
        assert property (p_disable_holds_pc)
        else $error(
            "[ASSERT][PC] Hold failed: previous=%08h actual=%08h",
            $past(pc_out),
            pc_out
        );

    //------------------------------------------------------------
    // Reset overrides enable
    //------------------------------------------------------------
    property p_reset_priority;
        (rst && en) |=> (pc_out == 32'h00000000);
    endproperty

    a_reset_priority:
        assert property (p_reset_priority)
        else $error(
            "[ASSERT][PC] Reset priority failed: pc_out=%08h",
            pc_out
        );

    //------------------------------------------------------------
    // After reset initialization, PC must remain known
    //------------------------------------------------------------
  property p_pc_known;
    reset_seen |-> !$isunknown(pc_out);
endproperty

    a_pc_known:
        assert property (p_pc_known)
        else $error(
            "[ASSERT][PC] pc_out contains X/Z: %h",
            pc_out
        );

    //------------------------------------------------------------
    // Assertion coverage
    //------------------------------------------------------------
    c_reset:
        cover property (rst);

    c_enable_update:
        cover property (
            disable iff (!reset_seen)
            !rst && en
        );

    c_hold:
        cover property (
            disable iff (!reset_seen)
            !rst && !en
        );

    c_reset_with_enable:
        cover property (rst && en);

endmodule
