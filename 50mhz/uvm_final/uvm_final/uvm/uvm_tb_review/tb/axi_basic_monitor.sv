
`ifndef AXI_BASIC_MONITOR_SV
`define AXI_BASIC_MONITOR_SV

class axi_basic_monitor extends uvm_monitor;

    `uvm_component_utils(axi_basic_monitor)

    virtual axi4lite_if vif;

    uvm_analysis_port #(axi_transaction) ap;

    logic [31:0] captured_awaddr;
    logic [31:0] captured_wdata;
    logic [3:0]  captured_wstrb;

    bit aw_captured;
    bit w_captured;

    logic [31:0] captured_araddr;

    bit ar_captured;

    function new(string name = "axi_basic_monitor",
                 uvm_component parent = null);

        super.new(name, parent);
        ap = new("ap", this);

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db #(virtual axi4lite_if)::get(
                this, "", "vif", vif)) begin

            `uvm_fatal("NO_VIF",
                "AXI monitor virtual interface was not configured")

        end

    endfunction

    task run_phase(uvm_phase phase);

        axi_transaction tr;

        aw_captured = 0;
        w_captured  = 0;
        ar_captured = 0;

        wait (vif.ARESETn == 1'b1);

        forever begin

            @(posedge vif.ACLK);

            if (!vif.ARESETn) begin

                aw_captured = 0;
                w_captured  = 0;
                ar_captured = 0;

            end
            else begin

                // AXI WRITE ADDRESS HANDSHAKE
                if (vif.AWVALID && vif.AWREADY) begin

                    captured_awaddr = vif.AWADDR;
                    aw_captured = 1;

                    `uvm_info("MONITOR",
                        $sformatf("AW handshake detected. Address = %h",
                                  vif.AWADDR),
                        UVM_MEDIUM)

                end

                // AXI WRITE DATA HANDSHAKE
                if (vif.WVALID && vif.WREADY) begin

                    captured_wdata = vif.WDATA;
                    captured_wstrb = vif.WSTRB;
                    w_captured = 1;

                    `uvm_info("MONITOR",
                        $sformatf("W handshake detected. Data = %h, WSTRB = %b",
                                  vif.WDATA, vif.WSTRB),
                        UVM_MEDIUM)

                end

                // AXI WRITE RESPONSE
                if (vif.BVALID && vif.BREADY) begin

                    if (aw_captured && w_captured) begin

                        tr = axi_transaction::type_id::create(
                            "write_transaction");

                        tr.operation   = axi_transaction::AXI_WRITE;
                        tr.address     = captured_awaddr;
                        tr.write_data  = captured_wdata;
                        tr.byte_enable = captured_wstrb;
                        tr.response    = vif.BRESP;

                        ap.write(tr);

                        `uvm_info("MONITOR",
                            $sformatf(
                                "WRITE transaction observed: ADDR=%h DATA=%h STRB=%b BRESP=%b",
                                tr.address,
                                tr.write_data,
                                tr.byte_enable,
                                tr.response),
                            UVM_MEDIUM)

                    end
                    else begin

                        `uvm_error("MONITOR_WRITE",
                            "Write response detected before AW/W information was captured")

                    end

                    aw_captured = 0;
                    w_captured  = 0;

                end

                // AXI READ ADDRESS HANDSHAKE
                if (vif.ARVALID && vif.ARREADY) begin

                    captured_araddr = vif.ARADDR;
                    ar_captured = 1;

                    `uvm_info("MONITOR",
                        $sformatf("AR handshake detected. Address = %h",
                                  vif.ARADDR),
                        UVM_MEDIUM)

                end

                // AXI READ DATA RESPONSE
                if (vif.RVALID && vif.RREADY) begin

                    if (ar_captured) begin

                        tr = axi_transaction::type_id::create(
                            "read_transaction");

                        tr.operation = axi_transaction::AXI_READ;
                        tr.address   = captured_araddr;
                        tr.read_data = vif.RDATA;
                        tr.response  = vif.RRESP;

                        ap.write(tr);

                        `uvm_info("MONITOR",
                            $sformatf(
                                "READ transaction observed: ADDR=%h DATA=%h RRESP=%b",
                                tr.address,
                                tr.read_data,
                                tr.response),
                            UVM_MEDIUM)

                    end
                    else begin

                        `uvm_error("MONITOR_READ",
                            "Read data detected before AR information was captured")

                    end

                    ar_captured = 0;

                end

            end

        end

    endtask

endclass

`endif

