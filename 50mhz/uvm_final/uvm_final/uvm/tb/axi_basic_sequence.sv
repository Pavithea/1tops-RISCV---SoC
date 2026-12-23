
`ifndef AXI_BASIC_SEQUENCE_SV
`define AXI_BASIC_SEQUENCE_SV

`include "uvm_macros.svh"
`include "axi_transaction.sv"

import uvm_pkg::*;

class axi_basic_sequence extends uvm_sequence #(axi_transaction);

    `uvm_object_utils(axi_basic_sequence)

    function new(string name = "axi_basic_sequence");
        super.new(name);
    endfunction

    //============================================================
    // WRITE TASK
    //============================================================

    task send_write(
        input logic [31:0] addr,
        input logic [31:0] data,
        input logic [3:0]  strb
    );

        axi_transaction tr;

        tr = axi_transaction::type_id::create("write_tr");

        start_item(tr);

        tr.operation   = axi_transaction::AXI_WRITE;
        tr.address     = addr;
        tr.write_data  = data;
        tr.byte_enable = strb;

        finish_item(tr);

    endtask

    //============================================================
    // READ TASK
    //============================================================

    task send_read(
        input logic [31:0] addr
    );

        axi_transaction tr;

        tr = axi_transaction::type_id::create("read_tr");

        start_item(tr);

        tr.operation   = axi_transaction::AXI_READ;
        tr.address     = addr;
        tr.write_data  = 32'h00000000;
        tr.byte_enable = 4'b1111;

        finish_item(tr);

    endtask

    //============================================================
    // SEQUENCE BODY
    //============================================================

    task body();

        logic [3:0] strb;

        `uvm_info("SEQ",
                  "Starting all 16 WSTRB tests",
                  UVM_LOW)

        // Test address
        // Word address is 0x00010000

        //========================================================
        // INITIALIZE MEMORY WITH KNOWN VALUE
        //========================================================

        send_write(
            32'h00010000,
            32'h11223344,
            4'b1111
        );

        send_read(32'h00010000);

        //========================================================
        // TEST ALL 16 WSTRB COMBINATIONS
        //========================================================

        for (int i = 0; i < 16; i++) begin

            strb = i;

            `uvm_info("WSTRB_TEST",
                      $sformatf("Testing WSTRB=%b", strb),
                      UVM_LOW)

            // Partial or full write
            send_write(
                32'h00010000,
                32'hAABBCCDD,
                strb
            );

            // Read back to verify byte preservation
            send_read(32'h00010000);

        end

        `uvm_info("SEQ",
                  "Completed all 16 WSTRB tests",
                  UVM_LOW)

    endtask

endclass

`endif

