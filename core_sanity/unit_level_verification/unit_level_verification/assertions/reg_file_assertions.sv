`timescale 1ns/1fs

module reg_file_assertions (
    input logic        clk,
    input logic        rst,
    input logic        rf_en,
    input logic [4:0]  rs1,
    input logic [4:0]  rs2,
    input logic [4:0]  rd,
    input logic [31:0] wdata,
    input logic [31:0] rdata1,
    input logic [31:0] rdata2,

    /*
     * Internal register memory from the bound reg_file instance.
     * The RTL stores only x1-x31. Register x0 is synthesized
     * architecturally by forcing its read value to zero.
     */
    input logic [31:0] reg_mem [1:31]
);

    logic reset_seen;

    initial reset_seen = 1'b0;

    always @(posedge clk) begin
        if (rst)
            reset_seen <= 1'b1;
    end

    default clocking cb @(posedge clk);
    endclocking

    //------------------------------------------------------------
    // Per-register sequential properties for x1-x31
    //------------------------------------------------------------
    genvar g;

    generate
        for (g = 1; g < 32; g = g + 1) begin : gen_reg_properties

            //----------------------------------------------------
            // Reset must clear every stored register
            //----------------------------------------------------
            property p_reset_clears_register;
                rst |=> (reg_mem[g] == 32'h00000000);
            endproperty

            a_reset_clears_register:
                assert property (p_reset_clears_register)
                else $error(
                    "[ASSERT][REG_FILE] Reset failed for x%0d: value=%08h",
                    g,
                    reg_mem[g]
                );

            //----------------------------------------------------
            // A valid write must update the selected register
            //----------------------------------------------------
            property p_valid_write_updates_register;
                disable iff (!reset_seen)
                (!rst && rf_en && (rd == g))
                |=> (reg_mem[g] == $past(wdata));
            endproperty

            a_valid_write_updates_register:
                assert property (p_valid_write_updates_register)
                else $error(
                    "[ASSERT][REG_FILE] Write failed for x%0d: expected=%08h actual=%08h",
                    g,
                    $past(wdata),
                    reg_mem[g]
                );

            //----------------------------------------------------
            // Disabled write must preserve every register
            //----------------------------------------------------
            property p_disabled_write_holds_register;
                disable iff (!reset_seen)
                (!rst && !rf_en)
                |=> (reg_mem[g] == $past(reg_mem[g]));
            endproperty

            a_disabled_write_holds_register:
                assert property (p_disabled_write_holds_register)
                else $error(
                    "[ASSERT][REG_FILE] rf_en=0 hold failed for x%0d",
                    g
                );

            //----------------------------------------------------
            // Attempted write to x0 must preserve stored registers
            //----------------------------------------------------
            property p_x0_write_preserves_register;
                disable iff (!reset_seen)
                (!rst && rf_en && (rd == 5'd0))
                |=> (reg_mem[g] == $past(reg_mem[g]));
            endproperty

            a_x0_write_preserves_register:
                assert property (p_x0_write_preserves_register)
                else $error(
                    "[ASSERT][REG_FILE] Write to x0 modified x%0d",
                    g
                );

            //----------------------------------------------------
            // Register contents must remain known after reset
            //----------------------------------------------------
            property p_register_known;
                reset_seen |-> !$isunknown(reg_mem[g]);
            endproperty

            a_register_known:
                assert property (p_register_known)
                else $error(
                    "[ASSERT][REG_FILE] x%0d contains X/Z: %h",
                    g,
                    reg_mem[g]
                );

        end
    endgenerate

    //------------------------------------------------------------
    // x0 must always read zero
    //------------------------------------------------------------
    property p_rs1_x0_reads_zero;
        reset_seen && (rs1 == 5'd0)
        |-> (rdata1 == 32'h00000000);
    endproperty

    a_rs1_x0_reads_zero:
        assert property (p_rs1_x0_reads_zero)
        else $error(
            "[ASSERT][REG_FILE] Read port 1 x0 violation: rdata1=%08h",
            rdata1
        );

    property p_rs2_x0_reads_zero;
        reset_seen && (rs2 == 5'd0)
        |-> (rdata2 == 32'h00000000);
    endproperty

    a_rs2_x0_reads_zero:
        assert property (p_rs2_x0_reads_zero)
        else $error(
            "[ASSERT][REG_FILE] Read port 2 x0 violation: rdata2=%08h",
            rdata2
        );

    //------------------------------------------------------------
    // Asynchronous read ports must match selected registers
    //------------------------------------------------------------
    property p_rs1_read_matches;
        reset_seen && (rs1 != 5'd0)
        |-> (rdata1 == reg_mem[rs1]);
    endproperty

    a_rs1_read_matches:
        assert property (p_rs1_read_matches)
        else $error(
            "[ASSERT][REG_FILE] Port 1 mismatch: rs1=x%0d expected=%08h actual=%08h",
            rs1,
            reg_mem[rs1],
            rdata1
        );

    property p_rs2_read_matches;
        reset_seen && (rs2 != 5'd0)
        |-> (rdata2 == reg_mem[rs2]);
    endproperty

    a_rs2_read_matches:
        assert property (p_rs2_read_matches)
        else $error(
            "[ASSERT][REG_FILE] Port 2 mismatch: rs2=x%0d expected=%08h actual=%08h",
            rs2,
            reg_mem[rs2],
            rdata2
        );

    //------------------------------------------------------------
    // Read outputs must remain known after initialization
    //------------------------------------------------------------
    property p_read_outputs_known;
        reset_seen
        |-> (!$isunknown(rdata1) && !$isunknown(rdata2));
    endproperty

    a_read_outputs_known:
        assert property (p_read_outputs_known)
        else $error(
            "[ASSERT][REG_FILE] Read output contains X/Z: rdata1=%h rdata2=%h",
            rdata1,
            rdata2
        );

    //------------------------------------------------------------
    // Assertion coverage
    //------------------------------------------------------------
    c_reset:
        cover property (rst);

    c_legal_write:
        cover property (
            reset_seen &&
            !rst &&
            rf_en &&
            (rd != 5'd0)
        );

    c_x0_write_attempt:
        cover property (
            reset_seen &&
            !rst &&
            rf_en &&
            (rd == 5'd0)
        );

    c_write_disabled:
        cover property (
            reset_seen &&
            !rst &&
            !rf_en
        );

    c_dual_same_address_read:
        cover property (
            reset_seen &&
            (rs1 == rs2) &&
            (rs1 != 5'd0)
        );

    c_dual_different_address_read:
        cover property (
            reset_seen &&
            (rs1 != rs2)
        );

endmodule
