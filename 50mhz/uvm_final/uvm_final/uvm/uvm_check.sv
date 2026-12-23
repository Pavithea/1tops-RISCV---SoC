module uvm_check;
  import uvm_pkg::*;

  initial begin
    `uvm_info("UVM_CHECK",
              "UVM package compiled successfully",
              UVM_LOW)
    $finish;
  end
endmodule
