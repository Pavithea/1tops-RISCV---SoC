
`ifndef AXI_BASIC_SCOREBOARD_SV
`define AXI_BASIC_SCOREBOARD_SV

`include "uvm_macros.svh"
import uvm_pkg::*;

`include "axi_transaction.sv"

class axi_basic_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(axi_basic_scoreboard)

    //============================================================
    // MONITOR CONNECTION
    //============================================================

    uvm_analysis_imp #(axi_transaction, axi_basic_scoreboard)
        analysis_export;

    //============================================================
    // REFERENCE MEMORY
    // Associative arrays indexed by AXI address
    //============================================================

    bit [31:0] expected_mem [bit [31:0]];
    bit        valid_addr  [bit [31:0]];

    //============================================================
    // COUNTERS
    //============================================================

    int write_count;
    int read_count;
    int pass_count;
    int error_count;

    //============================================================
    // CONSTRUCTOR
    //============================================================

    function new(string name = "axi_basic_scoreboard",
                 uvm_component parent = null);

        super.new(name, parent);

    endfunction

    //============================================================
    // BUILD PHASE
    //============================================================

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        analysis_export = new("analysis_export", this);

        write_count = 0;
        read_count  = 0;
        pass_count  = 0;
        error_count = 0;

        `uvm_info("SCOREBOARD",
                  "Reference memory scoreboard initialized",
                  UVM_LOW)

    endfunction

    //============================================================
    // EXPECTED DATA FOR THE CURRENT TEST SEQUENCE
    //============================================================

    function automatic bit [31:0] get_expected_data(
        input  bit [31:0] addr,
        output bit        found
    );

        found = 1'b1;

        case (addr)

            32'h00010000:
                get_expected_data = 32'h12345678;

            32'h00010004:
                get_expected_data = 32'hAABBCCDD;

            32'h00010008:
                get_expected_data = 32'hDEADBEEF;

            32'h0001000C:
                get_expected_data = 32'h55667788;

            default: begin
                get_expected_data = 32'h00000000;
                found = 1'b0;
            end

        endcase

    endfunction

    //============================================================
    // ANALYSIS WRITE FUNCTION
    // Called whenever monitor publishes a transaction
    //============================================================

    function void write(axi_transaction tr);

        bit [31:0] expected_data;
        bit        found;
        int        txn_errors;

        txn_errors = 0;

        //========================================================
        // WRITE TRANSACTION
        //========================================================

        if (tr.operation == axi_transaction::AXI_WRITE) begin

            write_count++;

            `uvm_info("SCOREBOARD",
                      $sformatf("Checking WRITE ADDR=%08h DATA=%08h STRB=%b",
                                tr.address,
                                tr.write_data,
                                tr.byte_enable),
                      UVM_LOW)

            expected_data = get_expected_data(
                tr.address,
                found
            );

            if (!found) begin

                txn_errors++;

                `uvm_error("SB_WRITE_ADDR",
                           $sformatf("Unexpected WRITE address %08h",
                                     tr.address))

            end
            else begin

                if (tr.write_data != expected_data) begin

                    txn_errors++;

                    `uvm_error("SB_WRITE_DATA",
                               $sformatf("ADDR=%08h Expected=%08h Actual=%08h",
                                         tr.address,
                                         expected_data,
                                         tr.write_data))

                end

            end

            if (tr.byte_enable != 4'b1111) begin

                txn_errors++;

                `uvm_error("SB_WRITE_STRB",
                           $sformatf("Expected STRB=1111 Actual=%b",
                                     tr.byte_enable))

            end

            if (tr.response != 2'b00) begin

                txn_errors++;

                `uvm_error("SB_WRITE_RESP",
                           $sformatf("Expected BRESP=00 Actual=%b",
                                     tr.response))

            end

            // Update reference memory using the expected test data
            // and the observed byte enable.

            if (found) begin

                if (!valid_addr.exists(tr.address)) begin
                    expected_mem[tr.address] = 32'h00000000;
                end

                if (tr.byte_enable[0])
                    expected_mem[tr.address][7:0] = expected_data[7:0];

                if (tr.byte_enable[1])
                    expected_mem[tr.address][15:8] = expected_data[15:8];

                if (tr.byte_enable[2])
                    expected_mem[tr.address][23:16] = expected_data[23:16];

                if (tr.byte_enable[3])
                    expected_mem[tr.address][31:24] = expected_data[31:24];

                valid_addr[tr.address] = 1'b1;

            end

            if (txn_errors == 0) begin

                pass_count++;

                `uvm_info("SCOREBOARD",
                          "WRITE transaction PASS",
                          UVM_LOW)

            end

        end

        //========================================================
        // READ TRANSACTION
        //========================================================

        else if (tr.operation == axi_transaction::AXI_READ) begin

            read_count++;

            `uvm_info("SCOREBOARD",
                      $sformatf("Checking READ ADDR=%08h DATA=%08h",
                                tr.address,
                                tr.read_data),
                      UVM_LOW)

            if (!valid_addr.exists(tr.address)) begin

                txn_errors++;

                `uvm_error("SB_READ_ADDR",
                           $sformatf("READ address %08h was not written",
                                     tr.address))

            end
            else begin

                if (tr.read_data != expected_mem[tr.address]) begin

                    txn_errors++;

                    `uvm_error("SB_READ_DATA",
                               $sformatf("ADDR=%08h Expected=%08h Actual=%08h",
                                         tr.address,
                                         expected_mem[tr.address],
                                         tr.read_data))

                end
                else begin

                    `uvm_info("SCOREBOARD",
                              $sformatf("READ DATA MATCH ADDR=%08h DATA=%08h",
                                        tr.address,
                                        tr.read_data),
                              UVM_LOW)

                end

            end

            if (tr.response != 2'b00) begin

                txn_errors++;

                `uvm_error("SB_READ_RESP",
                           $sformatf("Expected RRESP=00 Actual=%b",
                                     tr.response))

            end

            if (txn_errors == 0) begin

                pass_count++;

                `uvm_info("SCOREBOARD",
                          "READ transaction PASS",
                          UVM_LOW)

            end

        end

        else begin

            error_count++;

            `uvm_error("SB_OPERATION",
                       "Unknown AXI transaction operation")

        end

        // Accumulate errors from this transaction
        error_count += txn_errors;

    endfunction

    //============================================================
    // REPORT PHASE
    //============================================================

    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info("SB_SUMMARY",
                  $sformatf("Writes=%0d Reads=%0d PASS=%0d ERRORS=%0d",
                            write_count,
                            read_count,
                            pass_count,
                            error_count),
                  UVM_NONE)

        if (error_count == 0 &&
            write_count == 4 &&
            read_count == 4 &&
            pass_count == 8) begin

            `uvm_info("SB_RESULT",
                      "SCOREBOARD TEST PASSED: All 4 WRITE/READ pairs verified",
                      UVM_NONE)

        end
        else begin

            `uvm_error("SB_RESULT",
                       "SCOREBOARD TEST FAILED: Errors or unexpected transaction counts")

        end

    endfunction

endclass

`endif

