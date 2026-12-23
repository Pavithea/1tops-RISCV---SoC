
`ifndef AXI_BASIC_DRIVER_SV
`define AXI_BASIC_DRIVER_SV

class axi_basic_driver extends uvm_driver #(axi_transaction);

    `uvm_component_utils(axi_basic_driver)

    // Virtual interface connected to AXI4-Lite signals
    virtual axi4lite_if vif;

    // Transaction received from the sequencer
    axi_transaction tr;

    function new(string name = "axi_basic_driver",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction


    // Get virtual interface from the testbench
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual axi4lite_if)::get(
                this, "", "vif", vif)) begin

            `uvm_fatal("NO_VIF",
                "AXI virtual interface was not configured")

        end
    endfunction


    // Initialize AXI master signals
    task initialize_signals();

        vif.AWVALID = 0;
        vif.AWADDR  = 0;

        vif.WVALID  = 0;
        vif.WDATA   = 0;
        vif.WSTRB   = 0;

        vif.BREADY  = 0;

        vif.ARVALID = 0;
        vif.ARADDR  = 0;

        vif.RREADY  = 0;

    endtask


    // Send write address
    task send_write_address(input logic [31:0] address);

        int timeout_count;
        bit handshake_done;

        handshake_done = 0;
        timeout_count = 0;

        @(negedge vif.ACLK);

        vif.AWADDR  = address;
        vif.AWVALID = 1;

        while (!handshake_done && timeout_count < 100) begin

            @(posedge vif.ACLK);

            if (vif.AWVALID && vif.AWREADY)
                handshake_done = 1;

            timeout_count++;

        end

        @(negedge vif.ACLK);

        vif.AWVALID = 0;

        if (!handshake_done) begin
            `uvm_fatal("AW_TIMEOUT",
                "AXI write address handshake timed out")
        end

        `uvm_info("AXI_DRIVER",
            $sformatf("AW handshake completed. Address = %h",
                      address),
            UVM_MEDIUM)

    endtask


    // Send write data
    task send_write_data(
        input logic [31:0] data,
        input logic [3:0] byte_enable
    );

        int timeout_count;
        bit handshake_done;

        handshake_done = 0;
        timeout_count = 0;

        @(negedge vif.ACLK);

        vif.WDATA  = data;
        vif.WSTRB  = byte_enable;
        vif.WVALID = 1;

        while (!handshake_done && timeout_count < 100) begin

            @(posedge vif.ACLK);

            if (vif.WVALID && vif.WREADY)
                handshake_done = 1;

            timeout_count++;

        end

        @(negedge vif.ACLK);

        vif.WVALID = 0;

        if (!handshake_done) begin
            `uvm_fatal("W_TIMEOUT",
                "AXI write data handshake timed out")
        end

        `uvm_info("AXI_DRIVER",
            $sformatf("W handshake completed. Data = %h, WSTRB = %b",
                      data, byte_enable),
            UVM_MEDIUM)

    endtask


    // Receive write response
    task receive_write_response();

        int timeout_count;
        bit response_received;

        response_received = 0;
        timeout_count = 0;

        @(negedge vif.ACLK);

        vif.BREADY = 1;

        while (!response_received && timeout_count < 100) begin

            @(posedge vif.ACLK);

            if (vif.BVALID && vif.BREADY) begin

                tr.response = vif.BRESP;

                response_received = 1;

            end

            timeout_count++;

        end

        @(negedge vif.ACLK);

        vif.BREADY = 0;

        if (!response_received) begin
            `uvm_fatal("B_TIMEOUT",
                "AXI write response timed out")
        end

        `uvm_info("AXI_DRIVER",
            $sformatf("Write response received. BRESP = %b",
                      tr.response),
            UVM_MEDIUM)

    endtask


    // Execute AXI write transaction
    task execute_write();

        `uvm_info("AXI_DRIVER",
            "Starting AXI WRITE transaction",
            UVM_MEDIUM)

        send_write_address(tr.address);

        send_write_data(tr.write_data, tr.byte_enable);

        receive_write_response();

        `uvm_info("AXI_DRIVER",
            "AXI WRITE transaction completed",
            UVM_MEDIUM)

    endtask


    // Send read address
    task send_read_address(input logic [31:0] address);

        int timeout_count;
        bit handshake_done;

        handshake_done = 0;
        timeout_count = 0;

        @(negedge vif.ACLK);

        vif.ARADDR  = address;
        vif.ARVALID = 1;

        while (!handshake_done && timeout_count < 100) begin

            @(posedge vif.ACLK);

            if (vif.ARVALID && vif.ARREADY)
                handshake_done = 1;

            timeout_count++;

        end

        @(negedge vif.ACLK);

        vif.ARVALID = 0;

        if (!handshake_done) begin
            `uvm_fatal("AR_TIMEOUT",
                "AXI read address handshake timed out")
        end

        `uvm_info("AXI_DRIVER",
            $sformatf("AR handshake completed. Address = %h",
                      address),
            UVM_MEDIUM)

    endtask


    // Receive read data and response
    task receive_read_data();

        int timeout_count;
        bit data_received;

        data_received = 0;
        timeout_count = 0;

        @(negedge vif.ACLK);

        vif.RREADY = 1;

        while (!data_received && timeout_count < 100) begin

            @(posedge vif.ACLK);

            if (vif.RVALID && vif.RREADY) begin

                tr.read_data = vif.RDATA;
                tr.response  = vif.RRESP;

                data_received = 1;

            end

            timeout_count++;

        end

        @(negedge vif.ACLK);

        vif.RREADY = 0;

        if (!data_received) begin
            `uvm_fatal("R_TIMEOUT",
                "AXI read data response timed out")
        end

        `uvm_info("AXI_DRIVER",
            $sformatf("Read data received = %h, RRESP = %b",
                      tr.read_data, tr.response),
            UVM_MEDIUM)

    endtask


    // Execute AXI read transaction
    task execute_read();

        `uvm_info("AXI_DRIVER",
            "Starting AXI READ transaction",
            UVM_MEDIUM)

        send_read_address(tr.address);

        receive_read_data();

        `uvm_info("AXI_DRIVER",
            "AXI READ transaction completed",
            UVM_MEDIUM)

    endtask


    // Main UVM driver process
    task run_phase(uvm_phase phase);

        initialize_signals();

        // Wait for reset release
        wait (vif.ARESETn == 1'b1);

        @(posedge vif.ACLK);

        forever begin

            // Receive transaction from sequencer
            seq_item_port.get_next_item(tr);

            `uvm_info("DRIVER",
                $sformatf("Received operation=%0d address=%h data=%h",
                          tr.operation, tr.address, tr.write_data),
                UVM_MEDIUM)

            // Select operation
            case (tr.operation)

                axi_transaction::AXI_WRITE: begin
                    execute_write();
                end

                axi_transaction::AXI_READ: begin
                    execute_read();
                end

                default: begin
                    `uvm_error("INVALID_OPERATION",
                        "Unknown AXI transaction operation")
                end

            endcase

            // Inform sequencer that transaction is complete
            seq_item_port.item_done();

        end

    endtask

endclass

`endif

