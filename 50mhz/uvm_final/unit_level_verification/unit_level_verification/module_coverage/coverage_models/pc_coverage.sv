`timescale 1ns/1fs

module pc_coverage (
    input logic        clk,
    input logic        rst,
    input logic        en,
    input logic [31:0] pc_in,
    input logic [31:0] pc_out
);

    covergroup cg_pc with function sample();

        option.per_instance = 1;

        //--------------------------------------------------------
        // Reset and enable control combinations
        //--------------------------------------------------------
        cp_control: coverpoint {rst, en} {
            bins hold             = {2'b00};
            bins load             = {2'b01};
            bins reset_en_low     = {2'b10};
            bins reset_en_high    = {2'b11};
        }

        //--------------------------------------------------------
        // Reset transitions
        //--------------------------------------------------------
        cp_rst_transition: coverpoint rst {
            bins assert_reset   = (0 => 1);
            bins release_reset  = (1 => 0);
        }

        //--------------------------------------------------------
        // Enable transitions
        //--------------------------------------------------------
        cp_en_transition: coverpoint en {
            bins disable_to_enable = (0 => 1);
            bins enable_to_disable = (1 => 0);
        }

        //--------------------------------------------------------
        // PC input address classes during enabled loads
        //--------------------------------------------------------
        cp_pc_in_class: coverpoint pc_in iff (!rst && en) {
            bins zero             = {32'h00000000};
            bins low_nonzero      = {[32'h00000001:32'h0000FFFF]};
            bins program_base     = {32'h00010000};
            bins positive_high    = {[32'h00010001:32'h7FFFFFFF]};
            bins negative_range   = {[32'h80000000:32'hFFFFFFFE]};
            bins all_ones         = {32'hFFFFFFFF};
        }

        //--------------------------------------------------------
        // Aligned and misaligned input addresses
        //--------------------------------------------------------
        cp_pc_in_alignment: coverpoint pc_in[1:0]
            iff (!rst && en) {
            bins word_aligned = {2'b00};
            bins offset_1     = {2'b01};
            bins offset_2     = {2'b10};
            bins offset_3     = {2'b11};
        }

        //--------------------------------------------------------
        // PC result behavior after the active clock edge
        //
        // Encoding: {rst, en, pc_out_is_zero}
        //--------------------------------------------------------
        cp_action_result: coverpoint {
            rst,
            en,
            (pc_out == 32'h00000000)
        } iff (!$isunknown(pc_out)) {

            bins hold_zero       = {3'b001};
            bins hold_nonzero    = {3'b000};

            bins load_zero       = {3'b011};
            bins load_nonzero    = {3'b010};

            wildcard bins reset_zero = {3'b1?1};

            illegal_bins reset_nonzero = {
                3'b100,
                3'b110
            };
        }

        //--------------------------------------------------------
        // Output must exercise zero and nonzero values
        //--------------------------------------------------------
        cp_pc_out_zero: coverpoint
            (pc_out == 32'h00000000)
            iff (!$isunknown(pc_out)) {
            bins nonzero = {1'b0};
            bins zero    = {1'b1};
        }

    endgroup

    cg_pc cg_pc_i = new();

    /*
     * Sample after the nonblocking assignment updating pc_out.
     */
    always @(posedge clk) begin
        #1;
        cg_pc_i.sample();
    end

endmodule
