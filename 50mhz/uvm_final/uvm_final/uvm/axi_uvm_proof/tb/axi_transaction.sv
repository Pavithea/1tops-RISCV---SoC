`ifndef AXI_TRANSACTION_SV
`define AXI_TRANSACTION_SV
`include "uvm_macros.svh"

import uvm_pkg::*;

class axi_transaction extends uvm_sequence_item;

    // AXI operation type
    typedef enum {
        AXI_READ,
        AXI_WRITE
    } axi_operation_e;

    // Request information
    rand axi_operation_e operation;
    rand bit [31:0] address;
    rand bit [31:0] write_data;
    rand bit [3:0]  byte_enable;

    // Response information
    bit [31:0] read_data;
    bit [1:0]  response;

    // UVM factory registration
    `uvm_object_utils(axi_transaction)

    // Constructor
    function new(string name = "axi_transaction");
        super.new(name);
    endfunction

endclass
`endif
