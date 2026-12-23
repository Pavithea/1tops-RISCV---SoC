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
    // CONFIGURATION
    //============================================================

    // Set to 1 via uvm_config_db if a test requires WSTRB == 4'b1111
    bit check_full_strb = 1'b0;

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

    function new(string name = "axi_basic_scoreboard",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        analysis_export = new("analysis_export", this);

        void'(uvm_config_db#(bit)::get(this, "", "check_full_strb", check_full_strb));

        write_count = 0;
        read_count  = 0;
        pass_count  = 0;
        error_count = 0;

        `uvm_info("SCOREBOARD",
                  $sformatf("Reference memory scoreboard initialized (check_full_strb=%0b)",
                            check_full_strb),
                  UVM_LOW)
    endfunction

    //============================================================
    // ANALYSIS WRITE FUNCTION
    //============================================================

    function void write(axi_transaction tr);
        int txn_errors = 0;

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

            if ($isunknown(tr.address) || $isunknown(tr.write_data) || $isunknown(tr.byte_enable)) begin
                txn_errors++;
                `uvm_error("SB_WRITE_X",
                           $sformatf("X/Z detected in WRITE ADDR=%08h DATA=%08h STRB=%b",
                                     tr.address,
                                     tr.write_data,
                                     tr.byte_enable))
            end

            if (check_full_strb && (tr.byte_enable != 4'b1111)) begin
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

            // Update reference memory using actual observed write_data and byte_enable
            if (!valid_addr.exists(tr.address)) begin
                expected_mem[tr.address] = 32'h00000000;
            end

            if (tr.byte_enable[0]) expected_mem[tr.address][7:0]   = tr.write_data[7:0];
            if (tr.byte_enable[1]) expected_mem[tr.address][15:8]  = tr.write_data[15:8];
            if (tr.byte_enable[2]) expected_mem[tr.address][23:16] = tr.write_data[23:16];
            if (tr.byte_enable[3]) expected_mem[tr.address][31:24] = tr.write_data[31:24];

            valid_addr[tr.address] = 1'b1;

            if (txn_errors == 0) begin
                pass_count++;
                `uvm_info("SCOREBOARD", "WRITE transaction PASS", UVM_LOW)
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
                if (tr.read_data !== expected_mem[tr.address]) begin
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
                `uvm_info("SCOREBOARD", "READ transaction PASS", UVM_LOW)
            end
        end

        else begin
            error_count++;
            `uvm_error("SB_OPERATION", "Unknown AXI transaction operation")
        end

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
            write_count > 0 &&
            write_count == read_count &&
            pass_count == (write_count + read_count)) begin

            `uvm_info("SB_RESULT",
                      $sformatf("SCOREBOARD TEST PASSED: All %0d WRITE/READ transactions verified",
                                write_count),
                      UVM_NONE)
        end
        else begin
            `uvm_error("SB_RESULT",
                       "SCOREBOARD TEST FAILED: Errors or unexpected transaction counts")
        end
    endfunction

endclass

`endif
