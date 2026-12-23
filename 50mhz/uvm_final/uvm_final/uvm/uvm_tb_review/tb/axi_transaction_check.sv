
`include "uvm_macros.svh"

import uvm_pkg::*;

`include "axi_transaction.sv"

module axi_transaction_check;

    axi_transaction tr;

    initial begin

        tr = axi_transaction::type_id::create("tr");

        if (!tr.randomize())
            $fatal(1, "Transaction randomization failed");

        $display("--------------------------------");
        $display("AXI Transaction Created");
        $display("Operation   = %s", tr.operation.name());
        $display("Address     = 0x%08h", tr.address);
        $display("Write Data  = 0x%08h", tr.write_data);
        $display("Byte Enable = 0x%h", tr.byte_enable);
        $display("--------------------------------");

        $finish;

    end

endmodule

