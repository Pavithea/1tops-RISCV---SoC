class axi_basic_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(axi_basic_scoreboard)

    // Monitor-to-scoreboard connection
    uvm_analysis_imp #(axi_transaction, axi_basic_scoreboard) analysis_export;

    // Reference memory
    bit [31:0] expected_mem [bit [31:0]];
    bit        valid_addr  [bit [31:0]];

    // Counters
    int write_count;
    int read_count;
    int pass_count;
    int error_count;

    // Coverage for all 16 WSTRB patterns
    bit [15:0] strobe_seen;

    function new(string name = "axi_basic_scoreboard",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        analysis_export = new("analysis_export", this);

        write_count = 0;
        read_count  = 0;
        pass_count  = 0;
        error_count = 0;
        strobe_seen = 16'h0000;

        `uvm_info("SB_CREATED",
                  "Dynamic AXI scoreboard created",
                  UVM_LOW)
    endfunction

    // Receives transactions from monitor
    function void write(axi_transaction tr);

        bit [31:0] old_data;
        bit [31:0] new_data;
        bit [31:0] addr;

        addr = tr.address;

        if (tr.operation == AXI_WRITE) begin

            write_count++;

            strobe_seen[tr.byte_enable] = 1'b1;

            // Read existing reference-memory contents
            if (valid_addr.exists(addr))
                old_data = expected_mem[addr];
            else
                old_data = 32'h00000000;

            new_data = old_data;

            // Update only enabled byte lanes
            for (int i = 0; i < 4; i++) begin
                if (tr.byte_enable[i]) begin
                    new_data[i*8 +: 8] =
                        tr.write_data[i*8 +: 8];
                end
            end

            expected_mem[addr] = new_data;
            valid_addr[addr]   = 1'b1;

            `uvm_info("SB_WRITE",
                      $sformatf(
                      "ADDR=%08h DATA=%08h STRB=%04b EXPECTED_MEM=%08h",
                      addr,
                      tr.write_data,
                      tr.byte_enable,
                      new_data),
                      UVM_LOW)

        end

        else if (tr.operation == AXI_READ) begin

            read_count++;

            if (valid_addr.exists(addr))
                old_data = expected_mem[addr];
            else
                old_data = 32'h00000000;

            if (tr.read_data === old_data) begin

                pass_count++;

                `uvm_info("SB_READ_PASS",
                          $sformatf(
                          "ADDR=%08h EXPECTED=%08h ACTUAL=%08h",
                          addr,
                          old_data,
                          tr.read_data),
                          UVM_LOW)

            end
            else begin

                error_count++;

                `uvm_error("SB_READ_MISMATCH",
                           $sformatf(
                           "ADDR=%08h EXPECTED=%08h ACTUAL=%08h",
                           addr,
                           old_data,
                           tr.read_data))
            end

        end

    endfunction

    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info("SB_SUMMARY",
                  $sformatf(
                  "Writes=%0d Reads=%0d PASS=%0d ERRORS=%0d WSTRB_COVERAGE=%04h",
                  write_count,
                  read_count,
                  pass_count,
                  error_count,
                  strobe_seen),
                  UVM_NONE)

        if ((write_count == 17) &&
            (read_count == 17) &&
            (pass_count == 17) &&
            (error_count == 0) &&
            (strobe_seen == 16'hFFFF)) begin

            `uvm_info("SB_RESULT",
                      "BYTE ENABLE TEST PASSED: All 16 WSTRB combinations verified",
                      UVM_NONE)

        end
        else begin

            `uvm_error("SB_RESULT",
                       "BYTE ENABLE TEST FAILED: Errors or unexpected transaction counts")

        end

    endfunction

endclass
