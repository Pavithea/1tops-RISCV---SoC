`ifndef AXI_FUNCTIONAL_COVERAGE_SV
`define AXI_FUNCTIONAL_COVERAGE_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "axi_transaction.sv"

class axi_functional_coverage extends uvm_subscriber #(axi_transaction);

    `uvm_component_utils(axi_functional_coverage)

    int unsigned total_transactions;

    covergroup axi_cg with function sample(
        bit       is_write,
        bit [3:0] wstrb,
        bit [1:0] response
    );
        option.per_instance = 1;

        cp_operation : coverpoint is_write {
            bins read_op  = {0};
            bins write_op = {1};
        }

        cp_wstrb : coverpoint wstrb iff (is_write) {
            bins all_strobe_patterns[] = {[0:15]};
        }

        cp_response : coverpoint response {
            bins okay                = {2'b00};
            ignore_bins non_okay     = {2'b10, 2'b11};
            illegal_bins reserved    = {2'b01};
        }

        operation_response_cross : cross cp_operation, cp_response {
            ignore_bins non_okay_cross = binsof(cp_response) intersect {2'b10, 2'b11};
        }
    endgroup

    function new(
        string name = "axi_functional_coverage",
        uvm_component parent = null
    );
        super.new(name, parent);
        axi_cg = new();
        total_transactions = 0;
    endfunction

    function void write(axi_transaction tr);
        bit is_write;

        is_write = (tr.operation == axi_transaction::AXI_WRITE);
        total_transactions++;

        axi_cg.sample(is_write, tr.byte_enable, tr.response);

        `uvm_info("AXI_COVERAGE",
            $sformatf("Sampled transaction=%0d OP=%s STRB=%b RESP=%b",
                      total_transactions,
                      is_write ? "WRITE" : "READ",
                      tr.byte_enable,
                      tr.response),
            UVM_MEDIUM)
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info("AXI_COVERAGE_SUMMARY",
            $sformatf("Transactions sampled=%0d Functional coverage=%0.2f%% (op=%0.2f%% strb=%0.2f%% resp=%0.2f%% cross=%0.2f%%)",
                      total_transactions,
                      axi_cg.get_coverage(),
                      axi_cg.cp_operation.get_coverage(),
                      axi_cg.cp_wstrb.get_coverage(),
                      axi_cg.cp_response.get_coverage(),
                      axi_cg.operation_response_cross.get_coverage()),
            UVM_NONE)
    endfunction

endclass

`endif
