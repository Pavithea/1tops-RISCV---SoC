`timescale 1ns/1fs

module reg_file_coverage (
    input logic        clk,
    input logic        rst,
    input logic        rf_en,
    input logic [4:0]  rs1,
    input logic [4:0]  rs2,
    input logic [4:0]  rd,
    input logic [31:0] wdata,
    input logic [31:0] rdata1,
    input logic [31:0] rdata2
);

    covergroup cg_reg_file with function sample();

        option.per_instance = 1;

        //--------------------------------------------------------
        // Reset and write-enable combinations
        //--------------------------------------------------------
        cp_control: coverpoint {rst, rf_en} {
            bins normal_disabled = {2'b00};
            bins normal_enabled  = {2'b01};
            bins reset_disabled  = {2'b10};
            bins reset_enabled   = {2'b11};
        }

        //--------------------------------------------------------
        // Architectural transaction type
        //--------------------------------------------------------
        cp_operation: coverpoint
            (rst ? 2'd0 :
             (!rf_en ? 2'd1 :
              ((rd == 5'd0) ? 2'd2 : 2'd3))) {

            bins reset          = {2'd0};
            bins write_disabled = {2'd1};
            bins write_x0       = {2'd2};
            bins legal_write    = {2'd3};
        }

        //--------------------------------------------------------
        // Every destination register address
        //--------------------------------------------------------
        cp_rd: coverpoint rd iff (!rst && rf_en) {
            bins each_rd[] = {[5'd0:5'd31]};
        }

        //--------------------------------------------------------
        // Every address on both asynchronous read ports
        //--------------------------------------------------------
        cp_rs1: coverpoint rs1 {
            bins each_rs1[] = {[5'd0:5'd31]};
        }

        cp_rs2: coverpoint rs2 {
            bins each_rs2[] = {[5'd0:5'd31]};
        }

        //--------------------------------------------------------
        // Dual-read address relationships
        //
        // Encoding:
        // {rs1_is_x0, rs2_is_x0, addresses_equal}
        //--------------------------------------------------------
        cp_read_relation: coverpoint {
            (rs1 == 5'd0),
            (rs2 == 5'd0),
            (rs1 == rs2)
        } {
            bins both_x0           = {3'b111};
            bins rs1_x0_only       = {3'b100};
            bins rs2_x0_only       = {3'b010};
            bins same_nonzero      = {3'b001};
            bins different_nonzero = {3'b000};

            illegal_bins impossible = {
                3'b011,
                3'b101,
                3'b110
            };
        }

        //--------------------------------------------------------
        // Write-data activity during legal writes
        //--------------------------------------------------------
        cp_wdata_sign: coverpoint wdata[31]
            iff (!rst && rf_en && (rd != 5'd0)) {
            bins positive = {1'b0};
            bins negative = {1'b1};
        }

        cp_wdata_low_bits: coverpoint wdata[1:0]
            iff (!rst && rf_en && (rd != 5'd0)) {
            bins value_0 = {2'b00};
            bins value_1 = {2'b01};
            bins value_2 = {2'b10};
            bins value_3 = {2'b11};
        }

        //--------------------------------------------------------
        // Read-output zero and nonzero behavior
        //--------------------------------------------------------
        cp_rdata1_zero: coverpoint
            (rdata1 == 32'h00000000)
            iff (!$isunknown(rdata1)) {
            bins nonzero = {1'b0};
            bins zero    = {1'b1};
        }

        cp_rdata2_zero: coverpoint
            (rdata2 == 32'h00000000)
            iff (!$isunknown(rdata2)) {
            bins nonzero = {1'b0};
            bins zero    = {1'b1};
        }

        //--------------------------------------------------------
        // Control transitions
        //--------------------------------------------------------
        cp_reset_transition: coverpoint rst {
            bins reset_assert  = (0 => 1);
            bins reset_release = (1 => 0);
        }

        cp_write_enable_transition: coverpoint rf_en {
            bins enable_write  = (0 => 1);
            bins disable_write = (1 => 0);
        }

    endgroup

    cg_reg_file cg_reg_file_i = new();

    /*
     * Sample after synchronous writes and reset updates complete.
     */
    always @(posedge clk) begin
        #1;
        cg_reg_file_i.sample();
    end

endmodule
