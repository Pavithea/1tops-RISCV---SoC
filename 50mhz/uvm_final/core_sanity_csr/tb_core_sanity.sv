`timescale 1ns/1ps

module tb_core_sanity;

    // ============================================================
    // Core Sanity Testbench for processor_soc
    // DUT: 3-stage RV32I core, IF -> DE -> MW
    // Memory interfaces: synchronous request/ready response model
    //
    // Scope:
    //   - RV32I integer ALU and immediate operations
    //   - LUI / AUIPC
    //   - All six conditional branches
    //   - JAL / JALR
    //   - LB/LH/LW/LBU/LHU and SB/SH/SW
    //   - Zicsr / CSR coverage through both processor_soc and csr_reg
    //   - RAW/load-use dependencies and memory wait states
    //   - Reset fetch address
    //   - Machine interrupt acceptance, MRET, and trap entry
    // ============================================================

    localparam integer IMEM_WORDS = 256;
    localparam integer DMEM_BYTES = 4096;
    localparam [31:0] RESET_PC = 32'h0000_0000;

    reg clk;
    reg rst;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Interrupts are tied inactive for this base RV32I test.
    reg timer_irq;
    reg software_irq;
    reg external_irq;

    // Instruction memory interface
    wire        imem_req;
    wire [31:0] imem_addr;
    reg         imem_ready;
    reg  [31:0] imem_rdata;
    reg  [31:0] imem_resp_addr;
    reg         imem_error;

    // Data memory interface
    wire        dmem_req;
    wire        dmem_wr;
    wire [31:0] dmem_addr;
    wire [2:0]  dmem_acc_mode;
    wire [31:0] dmem_wdata;
    reg         dmem_ready;
    reg  [31:0] dmem_rdata;
    reg         dmem_error;

    // Retire/debug interface
    wire [31:0] pc_debug;
    wire [31:0] inst_debug;
    wire        rf_we;
    wire [4:0]  rf_waddr;
    wire [31:0] rf_wdata;
    wire        mem_we;
    wire        mem_re;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [31:0] mem_rdata;
    wire        br_taken_dbg;
    wire        trap_taken;
    wire [31:0] epc_debug;
    wire        timer_irq_dbg;
    wire        illegal_inst_dbg;

    processor_soc dut (
        .clk              (clk),
        .rst              (rst),
        .timer_irq        (timer_irq),
        .software_irq     (software_irq),
        .external_irq     (external_irq),

        .imem_req         (imem_req),
        .imem_addr        (imem_addr),
        .imem_ready       (imem_ready),
        .imem_rdata       (imem_rdata),
        .imem_resp_addr   (imem_resp_addr),
        .imem_error       (imem_error),

        .dmem_req         (dmem_req),
        .dmem_wr          (dmem_wr),
        .dmem_addr        (dmem_addr),
        .dmem_acc_mode    (dmem_acc_mode),
        .dmem_wdata       (dmem_wdata),
        .dmem_ready       (dmem_ready),
        .dmem_rdata       (dmem_rdata),
        .dmem_error       (dmem_error),

        .pc_debug         (pc_debug),
        .inst_debug       (inst_debug),
        .rf_we            (rf_we),
        .rf_waddr         (rf_waddr),
        .rf_wdata         (rf_wdata),
        .mem_we           (mem_we),
        .mem_re           (mem_re),
        .mem_addr         (mem_addr),
        .mem_wdata        (mem_wdata),
        .mem_rdata        (mem_rdata),
        .br_taken_dbg     (br_taken_dbg),
        .trap_taken       (trap_taken),
        .epc_debug        (epc_debug),
        .timer_irq_dbg    (timer_irq_dbg),
        .illegal_inst_dbg (illegal_inst_dbg)
    );

    // ============================================================
    // Standalone CSR verification instance.
    // Directly exercises CSR read/write, WARL, exception,
    // interrupt and MRET paths.
    // ============================================================
    reg         csr_tests_done;
    reg         csr_rst;
    reg  [31:0] csr_addr_unused;
    reg  [31:0] csr_wdata;
    reg  [31:0] csr_pc;
    reg         csr_timer_irq;
    reg         csr_software_irq;
    reg         csr_external_irq;
    reg         csr_exception;
    reg  [31:0] csr_exception_cause;
    reg  [31:0] csr_exception_value;
    reg         csr_rd;
    reg         csr_wr;
    reg         csr_is_mret;
    reg  [31:0] csr_inst;
    wire [31:0] csr_rdata;
    wire [31:0] csr_epc;
    wire        csr_epc_taken;
    wire        csr_irq_taken;
    wire        csr_timer_irq_taken;
    wire        csr_software_irq_taken;
    wire        csr_external_irq_taken;

    csr_reg csr_dut (
        .clk                  (clk),
        .rst                  (csr_rst),
        .addr                 (csr_addr_unused),
        .wdata                (csr_wdata),
        .pc                   (csr_pc),
        .timer_irq_pending    (csr_timer_irq),
        .software_irq_pending (csr_software_irq),
        .external_irq_pending (csr_external_irq),
        .exception            (csr_exception),
        .exception_cause      (csr_exception_cause),
        .exception_value      (csr_exception_value),
        .csr_rd               (csr_rd),
        .csr_wr               (csr_wr),
        .is_mret              (csr_is_mret),
        .inst                 (csr_inst),
        .rdata                (csr_rdata),
        .epc                  (csr_epc),
        .epc_taken            (csr_epc_taken),
        .irq_taken            (csr_irq_taken),
        .timer_irq_taken      (csr_timer_irq_taken),
        .software_irq_taken   (csr_software_irq_taken),
        .external_irq_taken   (csr_external_irq_taken)
    );

    reg [31:0] imem [0:IMEM_WORDS-1];
    reg [7:0]  dmem [0:DMEM_BYTES-1];

    integer i;
    integer data_read_count;
    integer data_write_count;
    integer branch_count;
    integer jal_count;
    integer jalr_count;
    integer imem_response_count;
    integer imem_wait_cycles;
    integer dmem_wait_cycles;

    // ------------------------------------------------------------
    // RV32I instruction functional coverage (37 mnemonics)
    // ------------------------------------------------------------
    integer rv32i_cov [0:36];
    integer cov_i;
    integer cov_reset_i;
    integer cov_index;
    integer retired_instruction_count;
    integer not_covered_count;
    reg [8*8-1:0] rv32i_cov_name [0:36];

    function integer rv32i_cov_index;
        input [31:0] ins;
        reg [6:0] op;
        reg [2:0] f3;
        reg [6:0] f7;
        begin
            op = ins[6:0]; f3 = ins[14:12]; f7 = ins[31:25];
            rv32i_cov_index = -1;
            case (op)
                7'b0110011: case ({f7, f3})
                    {7'b0000000, 3'b000}: rv32i_cov_index = 0;  // ADD
                    {7'b0100000, 3'b000}: rv32i_cov_index = 1;  // SUB
                    {7'b0000000, 3'b001}: rv32i_cov_index = 2;  // SLL
                    {7'b0000000, 3'b010}: rv32i_cov_index = 3;  // SLT
                    {7'b0000000, 3'b011}: rv32i_cov_index = 4;  // SLTU
                    {7'b0000000, 3'b100}: rv32i_cov_index = 5;  // XOR
                    {7'b0000000, 3'b101}: rv32i_cov_index = 6;  // SRL
                    {7'b0100000, 3'b101}: rv32i_cov_index = 7;  // SRA
                    {7'b0000000, 3'b110}: rv32i_cov_index = 8;  // OR
                    {7'b0000000, 3'b111}: rv32i_cov_index = 9;  // AND
                    default: rv32i_cov_index = -1;
                endcase
                7'b0010011: case (f3)
                    3'b000: rv32i_cov_index = 10; // ADDI
                    3'b010: rv32i_cov_index = 11; // SLTI
                    3'b011: rv32i_cov_index = 12; // SLTIU
                    3'b100: rv32i_cov_index = 13; // XORI
                    3'b110: rv32i_cov_index = 14; // ORI
                    3'b111: rv32i_cov_index = 15; // ANDI
                    3'b001: if (f7 == 7'b0000000) rv32i_cov_index = 16; // SLLI
                    3'b101: begin
                        if (f7 == 7'b0000000) rv32i_cov_index = 17; // SRLI
                        else if (f7 == 7'b0100000) rv32i_cov_index = 18; // SRAI
                    end
                    default: rv32i_cov_index = -1;
                endcase
                7'b0000011: case (f3)
                    3'b000: rv32i_cov_index = 19; // LB
                    3'b001: rv32i_cov_index = 20; // LH
                    3'b010: rv32i_cov_index = 21; // LW
                    3'b100: rv32i_cov_index = 22; // LBU
                    3'b101: rv32i_cov_index = 23; // LHU
                    default: rv32i_cov_index = -1;
                endcase
                7'b0100011: case (f3)
                    3'b000: rv32i_cov_index = 24; // SB
                    3'b001: rv32i_cov_index = 25; // SH
                    3'b010: rv32i_cov_index = 26; // SW
                    default: rv32i_cov_index = -1;
                endcase
                7'b1100011: case (f3)
                    3'b000: rv32i_cov_index = 27; // BEQ
                    3'b001: rv32i_cov_index = 28; // BNE
                    3'b100: rv32i_cov_index = 29; // BLT
                    3'b101: rv32i_cov_index = 30; // BGE
                    3'b110: rv32i_cov_index = 31; // BLTU
                    3'b111: rv32i_cov_index = 32; // BGEU
                    default: rv32i_cov_index = -1;
                endcase
                7'b1101111: rv32i_cov_index = 33; // JAL
                7'b1100111: if (f3 == 3'b000) rv32i_cov_index = 34; // JALR
                7'b0110111: rv32i_cov_index = 35; // LUI
                7'b0010111: rv32i_cov_index = 36; // AUIPC
                default: rv32i_cov_index = -1;
            endcase
        end
    endfunction

    wire core_instruction_retire =
        dut.valid_MW && !dut.data_wait && !dut.exception_block_wb_MW &&
        (!(dut.rd_en_MW || dut.wr_en_MW) || dmem_ready);

    reg reset_pc_seen;
    reg illegal_seen;
    reg trap_seen;
    reg allow_trap_in_irq_phase;

    initial begin
        $fsdbDumpfile("core_sanity.fsdb");
        $fsdbDumpvars(0, tb_core_sanity, "+all");
    end

    // ------------------------------------------------------------
    // Instruction encoders (RV32I + Zicsr)
    // ------------------------------------------------------------
    function automatic [31:0] enc_i;
        input integer imm;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        reg [11:0] imm12;
        begin
            imm12 = imm[11:0];
            enc_i = {imm12, rs1, funct3, rd, opcode};
        end
    endfunction

    function automatic [31:0] enc_r;
        input [6:0] funct7;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            enc_r = {funct7, rs2, rs1, funct3, rd, opcode};
        end
    endfunction

    function automatic [31:0] enc_s;
        input integer imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [6:0] opcode;
        reg [11:0] imm12;
        begin
            imm12 = imm[11:0];
            enc_s = {imm12[11:5], rs2, rs1, funct3, imm12[4:0], opcode};
        end
    endfunction

    function automatic [31:0] enc_b;
        input integer imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        reg [12:0] bimm;
        begin
            bimm = imm[12:0];
            enc_b = {bimm[12], bimm[10:5], rs2, rs1, funct3, bimm[4:1], bimm[11], 7'b1100011};
        end
    endfunction

    function automatic [31:0] enc_u;
        input [19:0] imm20;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            enc_u = {imm20, rd, opcode};
        end
    endfunction

    function automatic [31:0] enc_j;
        input integer imm;
        input [4:0] rd;
        reg [20:0] jimm;
        begin
            jimm = imm[20:0];
            enc_j = {jimm[20], jimm[10:1], jimm[11], jimm[19:12], rd, 7'b1101111};
        end
    endfunction

    function automatic [31:0] enc_csr;
        input [11:0] csr_number;
        input [4:0] rs1_or_zimm;
        input [2:0] funct3;
        input [4:0] rd;
        begin
            enc_csr = {csr_number, rs1_or_zimm, funct3, rd, 7'b1110011};
        end
    endfunction

    // ------------------------------------------------------------
    // Instruction memory model
    // ------------------------------------------------------------
    reg        imem_pending;
    reg [31:0] imem_saved_addr;
    integer    imem_delay_count;

    always @(posedge clk) begin
        if (rst) begin
            imem_ready          <= 1'b0;
            imem_rdata          <= 32'h0000_0013;
            imem_resp_addr      <= 32'b0;
            imem_error          <= 1'b0;
            imem_pending        <= 1'b0;
            imem_saved_addr     <= 32'b0;
            imem_delay_count    <= 0;
            imem_response_count <= 0;
            imem_wait_cycles    <= 0;
        end
        else begin
            imem_ready <= 1'b0;
            imem_error <= 1'b0;

            if (imem_pending) begin
                if (imem_delay_count == 0) begin
                    imem_ready     <= 1'b1;
                    imem_resp_addr <= imem_saved_addr;
                    if (imem_saved_addr[1:0] != 2'b00 ||
                        (imem_saved_addr >> 2) >= IMEM_WORDS) begin
                        imem_rdata <= 32'h0000_0013;
                        imem_error <= 1'b1;
                    end
                    else begin
                        imem_rdata <= imem[imem_saved_addr[9:2]];
                    end
                    imem_pending        <= 1'b0;
                    imem_response_count <= imem_response_count + 1;
                end
                else begin
                    imem_delay_count <= imem_delay_count - 1;
                end
            end
            else if (imem_req) begin
                imem_pending     <= 1'b1;
                imem_saved_addr  <= imem_addr;
                imem_delay_count <= 1;
                imem_wait_cycles <= imem_wait_cycles + 1;
            end
        end
    end

    // ------------------------------------------------------------
    // Data memory model
    // ------------------------------------------------------------
    reg        dmem_pending;
    reg        dmem_saved_wr;
    reg [31:0] dmem_saved_addr;
    reg [31:0] dmem_saved_wdata;
    reg [2:0]  dmem_saved_mode;
    integer    dmem_delay_count;

    reg [31:0] load_word;
    reg [15:0] load_half;
    reg [7:0]  load_byte;

    always @(posedge clk) begin
        if (rst) begin
            dmem_ready       <= 1'b0;
            dmem_rdata       <= 32'b0;
            dmem_error       <= 1'b0;
            dmem_pending     <= 1'b0;
            dmem_saved_wr    <= 1'b0;
            dmem_saved_addr  <= 32'b0;
            dmem_saved_wdata <= 32'b0;
            dmem_saved_mode  <= 3'b0;
            dmem_delay_count <= 0;
            data_read_count  <= 0;
            data_write_count <= 0;
            dmem_wait_cycles <= 0;
        end
        else begin
            dmem_ready <= 1'b0;
            dmem_error <= 1'b0;

            if (dmem_pending) begin
                if (dmem_delay_count == 0) begin
                    dmem_ready <= 1'b1;

                    if (dmem_saved_addr >= DMEM_BYTES) begin
                        dmem_error <= 1'b1;
                        dmem_rdata <= 32'b0;
                    end
                    else if (dmem_saved_wr) begin
                        case (dmem_saved_mode)
                            3'b000: dmem[dmem_saved_addr] <= dmem_saved_wdata[7:0];
                            3'b001: begin
                                if (dmem_saved_addr + 1 < DMEM_BYTES) begin
                                    dmem[dmem_saved_addr]   <= dmem_saved_wdata[7:0];
                                    dmem[dmem_saved_addr+1] <= dmem_saved_wdata[15:8];
                                end
                                else dmem_error <= 1'b1;
                            end
                            3'b010: begin
                                if (dmem_saved_addr + 3 < DMEM_BYTES) begin
                                    dmem[dmem_saved_addr]   <= dmem_saved_wdata[7:0];
                                    dmem[dmem_saved_addr+1] <= dmem_saved_wdata[15:8];
                                    dmem[dmem_saved_addr+2] <= dmem_saved_wdata[23:16];
                                    dmem[dmem_saved_addr+3] <= dmem_saved_wdata[31:24];
                                end
                                else dmem_error <= 1'b1;
                            end
                            default: dmem_error <= 1'b1;
                        endcase
                        data_write_count <= data_write_count + 1;
                    end
                    else begin
                        load_word = {dmem[dmem_saved_addr+3],
                                     dmem[dmem_saved_addr+2],
                                     dmem[dmem_saved_addr+1],
                                     dmem[dmem_saved_addr]};
                        load_half = {dmem[dmem_saved_addr+1],
                                     dmem[dmem_saved_addr]};
                        load_byte = dmem[dmem_saved_addr];

                        case (dmem_saved_mode)
                            3'b000: dmem_rdata <= {{24{load_byte[7]}}, load_byte};
                            3'b001: dmem_rdata <= {{16{load_half[15]}}, load_half};
                            3'b010: dmem_rdata <= load_word;
                            3'b011: dmem_rdata <= {24'b0, load_byte};
                            3'b100: dmem_rdata <= {16'b0, load_half};
                            default: begin
                                dmem_rdata <= 32'b0;
                                dmem_error <= 1'b1;
                            end
                        endcase
                        data_read_count <= data_read_count + 1;
                    end

                    dmem_pending <= 1'b0;
                end
                else begin
                    dmem_delay_count <= dmem_delay_count - 1;
                end
            end
            else if (dmem_req) begin
                dmem_pending     <= 1'b1;
                dmem_saved_wr    <= dmem_wr;
                dmem_saved_addr  <= dmem_addr;
                dmem_saved_wdata <= dmem_wdata;
                dmem_saved_mode  <= dmem_acc_mode;
                dmem_delay_count <= 2;
                dmem_wait_cycles <= dmem_wait_cycles + 1;
            end
        end
    end

    // ------------------------------------------------------------
    // Runtime monitors
    // ------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            reset_pc_seen <= 1'b0;
            illegal_seen  <= 1'b0;
            trap_seen     <= 1'b0;
            branch_count  <= 0;
            jal_count     <= 0;
            jalr_count    <= 0;
            retired_instruction_count <= 0;
            for (cov_reset_i = 0; cov_reset_i < 37; cov_reset_i = cov_reset_i + 1)
                rv32i_cov[cov_reset_i] <= 0;
        end
        else begin
            if (imem_req && (imem_addr == RESET_PC))
                reset_pc_seen <= 1'b1;
            if (illegal_inst_dbg)
                illegal_seen <= 1'b1;
            if (trap_taken && !allow_trap_in_irq_phase)
                trap_seen <= 1'b1;
            if (core_instruction_retire) begin
                cov_index = rv32i_cov_index(inst_debug);
                if (cov_index >= 0) begin
                    rv32i_cov[cov_index] <= rv32i_cov[cov_index] + 1;
                    retired_instruction_count <= retired_instruction_count + 1;
                end
            end
            if (br_taken_dbg)
                branch_count <= branch_count + 1;
            if (inst_debug[6:0] == 7'b1101111 && rf_we)
                jal_count <= jal_count + 1;
            if (inst_debug[6:0] == 7'b1100111 && rf_we)
                jalr_count <= jalr_count + 1;
        end
    end

    // ------------------------------------------------------------
    // Directed RV32I + SoC CSR program
    // ------------------------------------------------------------
    initial begin
        rst = 1'b1;
        timer_irq = 1'b0;
        software_irq = 1'b0;
        external_irq = 1'b0;
        allow_trap_in_irq_phase = 1'b0;

        reset_pc_seen = 1'b0;
        illegal_seen  = 1'b0;
        trap_seen     = 1'b0;
        branch_count  = 0;
        jal_count     = 0;
        jalr_count    = 0;

        rv32i_cov_name[0]  = "ADD";
        rv32i_cov_name[1]  = "SUB";
        rv32i_cov_name[2]  = "SLL";
        rv32i_cov_name[3]  = "SLT";
        rv32i_cov_name[4]  = "SLTU";
        rv32i_cov_name[5]  = "XOR";
        rv32i_cov_name[6]  = "SRL";
        rv32i_cov_name[7]  = "SRA";
        rv32i_cov_name[8]  = "OR";
        rv32i_cov_name[9]  = "AND";
        rv32i_cov_name[10] = "ADDI";
        rv32i_cov_name[11] = "SLTI";
        rv32i_cov_name[12] = "SLTIU";
        rv32i_cov_name[13] = "XORI";
        rv32i_cov_name[14] = "ORI";
        rv32i_cov_name[15] = "ANDI";
        rv32i_cov_name[16] = "SLLI";
        rv32i_cov_name[17] = "SRLI";
        rv32i_cov_name[18] = "SRAI";
        rv32i_cov_name[19] = "LB";
        rv32i_cov_name[20] = "LH";
        rv32i_cov_name[21] = "LW";
        rv32i_cov_name[22] = "LBU";
        rv32i_cov_name[23] = "LHU";
        rv32i_cov_name[24] = "SB";
        rv32i_cov_name[25] = "SH";
        rv32i_cov_name[26] = "SW";
        rv32i_cov_name[27] = "BEQ";
        rv32i_cov_name[28] = "BNE";
        rv32i_cov_name[29] = "BLT";
        rv32i_cov_name[30] = "BGE";
        rv32i_cov_name[31] = "BLTU";
        rv32i_cov_name[32] = "BGEU";
        rv32i_cov_name[33] = "JAL";
        rv32i_cov_name[34] = "JALR";
        rv32i_cov_name[35] = "LUI";
        rv32i_cov_name[36] = "AUIPC";

        for (i = 0; i < IMEM_WORDS; i = i + 1)
            imem[i] = 32'h0000_0013;

        for (i = 0; i < DMEM_BYTES; i = i + 1)
            dmem[i] = 8'h00;

        // Integer register/immediate operations
        imem[0]  = enc_i(5,  5'd0, 3'b000, 5'd1,  7'b0010011); // ADDI x1, x0, 5
        imem[1]  = enc_i(7,  5'd0, 3'b000, 5'd2,  7'b0010011); // ADDI x2, x0, 7
        imem[2]  = enc_r(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3,  7'b0110011); // ADD
        imem[3]  = enc_r(7'b0100000, 5'd1, 5'd2, 3'b000, 5'd4,  7'b0110011); // SUB
        imem[4]  = enc_r(7'b0000000, 5'd2, 5'd1, 3'b001, 5'd5,  7'b0110011); // SLL
        imem[5]  = enc_r(7'b0000000, 5'd2, 5'd1, 3'b010, 5'd6,  7'b0110011); // SLT
        imem[6]  = enc_r(7'b0000000, 5'd2, 5'd1, 3'b011, 5'd7,  7'b0110011); // SLTU
        imem[7]  = enc_r(7'b0000000, 5'd2, 5'd1, 3'b100, 5'd8,  7'b0110011); // XOR
        imem[8]  = enc_r(7'b0000000, 5'd1, 5'd2, 3'b101, 5'd9,  7'b0110011); // SRL
        imem[9]  = enc_r(7'b0100000, 5'd1, 5'd2, 3'b101, 5'd10, 7'b0110011); // SRA
        imem[10] = enc_r(7'b0000000, 5'd2, 5'd1, 3'b110, 5'd11, 7'b0110011); // OR
        imem[11] = enc_r(7'b0000000, 5'd2, 5'd1, 3'b111, 5'd12, 7'b0110011); // AND

        imem[12] = enc_i(-2,       5'd1, 3'b000, 5'd13, 7'b0010011); // ADDI
        imem[13] = enc_i(6,        5'd1, 3'b010, 5'd14, 7'b0010011); // SLTI
        imem[14] = enc_i(6,        5'd1, 3'b011, 5'd15, 7'b0010011); // SLTIU
        imem[15] = enc_i(3,        5'd1, 3'b100, 5'd16, 7'b0010011); // XORI
        imem[16] = enc_i(2,        5'd1, 3'b110, 5'd17, 7'b0010011); // ORI
        imem[17] = enc_i(3,        5'd1, 3'b111, 5'd18, 7'b0010011); // ANDI
        imem[18] = enc_i(2,        5'd1, 3'b001, 5'd19, 7'b0010011); // SLLI
        imem[19] = enc_i(1,        5'd2, 3'b101, 5'd20, 7'b0010011); // SRLI
        imem[20] = enc_i(12'h401,  5'd2, 3'b101, 5'd21, 7'b0010011); // SRAI

        imem[21] = enc_u(20'h12345, 5'd22, 7'b0110111); // LUI x22, 0x12345
        imem[22] = enc_u(20'h00000, 5'd23, 7'b0010111); // AUIPC x23, 0

        // Memory operations at byte address 0x100
        imem[23] = enc_s(16'h100, 5'd3,  5'd0, 3'b010, 7'b0100011); // SW x3, 0x100(x0)
        imem[24] = enc_i(16'h100, 5'd0,  3'b010, 5'd24,  7'b0000011); // LW x24
        imem[25] = enc_s(16'h104, 5'd1,  5'd0, 3'b000, 7'b0100011); // SB x1
        imem[26] = enc_i(16'h104, 5'd0,  3'b000, 5'd25,  7'b0000011); // LB
        imem[27] = enc_i(16'h104, 5'd0,  3'b100, 5'd26,  7'b0000011); // LBU
        imem[28] = enc_s(16'h106, 5'd2,  5'd0, 3'b001, 7'b0100011); // SH x2
        imem[29] = enc_i(16'h106, 5'd0,  3'b001, 5'd27,  7'b0000011); // LH
        imem[30] = enc_i(16'h106, 5'd0,  3'b101, 5'd28,  7'b0000011); // LHU
        imem[31] = enc_s(16'h108, 5'd22, 5'd0, 3'b010, 7'b0100011); // SW x22
        imem[32] = enc_i(16'h108, 5'd0,  3'b010, 5'd29,  7'b0000011); // LW

        // Six taken branches
        imem[33] = enc_b(8,  5'd1, 5'd1, 3'b000); // BEQ
        imem[34] = enc_i(99, 5'd0, 3'b000, 5'd30, 7'b0010011); // flushed
        imem[35] = enc_b(8,  5'd2, 5'd1, 3'b001); // BNE
        imem[36] = enc_i(98, 5'd0, 3'b000, 5'd30, 7'b0010011); // flushed
        imem[37] = enc_b(8,  5'd2, 5'd1, 3'b100); // BLT
        imem[38] = enc_i(97, 5'd0, 3'b000, 5'd30, 7'b0010011); // flushed
        imem[39] = enc_b(8,  5'd1, 5'd2, 3'b101); // BGE
        imem[40] = enc_i(96, 5'd0, 3'b000, 5'd30, 7'b0010011); // flushed
        imem[41] = enc_b(8,  5'd2, 5'd1, 3'b110); // BLTU
        imem[42] = enc_i(95, 5'd0, 3'b000, 5'd30, 7'b0010011); // flushed
        imem[43] = enc_b(8,  5'd1, 5'd2, 3'b111); // BGEU
        imem[44] = enc_i(94, 5'd0, 3'b000, 5'd30, 7'b0010011); // flushed

        // JAL at index 45 -> index 47, link x31 = 184
        imem[45] = enc_j(8,  5'd31);
        imem[46] = enc_i(93, 5'd0, 3'b000, 5'd30, 7'b0010011); // flushed

        // JALR at index 49 -> index 50 (PC=200)
        imem[47] = enc_u(20'h00000, 5'd5, 7'b0010111); // AUIPC x5, 0
        imem[48] = enc_i(12,       5'd5, 3'b000, 5'd5, 7'b0010011); // x5 = 200
        imem[49] = enc_i(0,        5'd5, 3'b000, 5'd6, 7'b1100111); // JALR x6, 0(x5)
        imem[50] = enc_i(111,      5'd0, 3'b000, 5'd30, 7'b0010011); // x30 = 111

        // Integrated SoC CSR toggle-coverage program (drives dut.csr_reg_i)
        imem[51] = enc_i(-1, 5'd0, 3'b000, 5'd23, 7'b0010011); // ADDI x23, x0, -1 (0xFFFF_FFFF)

        imem[52] = enc_csr(12'h340, 5'd23, 3'b001, 5'd7); // CSRRW  mscratch, x23
        imem[53] = enc_csr(12'h340, 5'd0,  3'b001, 5'd7); // CSRRW  mscratch, x0
        imem[54] = enc_csr(12'h340, 5'd1,  3'b010, 5'd7); // CSRRS  mscratch, x1
        imem[55] = enc_csr(12'h340, 5'd2,  3'b011, 5'd7); // CSRRC  mscratch, x2
        imem[56] = enc_csr(12'h340, 5'd31, 3'b101, 5'd7); // CSRRWI mscratch, 31
        imem[57] = enc_csr(12'h340, 5'd8,  3'b110, 5'd7); // CSRRSI mscratch, 8
        imem[58] = enc_csr(12'h340, 5'd31, 3'b111, 5'd7); // CSRRCI mscratch, 31

        imem[59] = enc_csr(12'h305, 5'd23, 3'b001, 5'd7); // CSRRW mtvec, x23
        imem[60] = enc_csr(12'h305, 5'd0,  3'b001, 5'd7); // CSRRW mtvec, x0
        imem[61] = enc_csr(12'h341, 5'd23, 3'b001, 5'd7); // CSRRW mepc, x23
        imem[62] = enc_csr(12'h341, 5'd0,  3'b001, 5'd7); // CSRRW mepc, x0
        imem[63] = enc_csr(12'h342, 5'd23, 3'b001, 5'd7); // CSRRW mcause, x23
        imem[64] = enc_csr(12'h342, 5'd0,  3'b001, 5'd7); // CSRRW mcause, x0
        imem[65] = enc_csr(12'h343, 5'd23, 3'b001, 5'd7); // CSRRW mtval, x23
        imem[66] = enc_csr(12'h343, 5'd0,  3'b001, 5'd7); // CSRRW mtval, x0
        imem[67] = enc_csr(12'h304, 5'd23, 3'b001, 5'd7); // CSRRW mie, x23
        imem[68] = enc_csr(12'h304, 5'd0,  3'b001, 5'd7); // CSRRW mie, x0
        imem[69] = enc_csr(12'h300, 5'd23, 3'b001, 5'd7); // CSRRW mstatus, x23
        imem[70] = enc_csr(12'h300, 5'd0,  3'b001, 5'd7); // CSRRW mstatus, x0

        imem[71] = enc_csr(12'h301, 5'd0,  3'b010, 5'd7); // CSRRS misa, x0
        imem[72] = enc_csr(12'h310, 5'd0,  3'b010, 5'd7); // CSRRS mstatush, x0
        imem[73] = enc_csr(12'h344, 5'd0,  3'b010, 5'd7); // CSRRS mip, x0
        imem[74] = enc_csr(12'hF11, 5'd0,  3'b010, 5'd7); // CSRRS mvendorid, x0
        imem[75] = enc_csr(12'hF12, 5'd0,  3'b010, 5'd7); // CSRRS marchid, x0
        imem[76] = enc_csr(12'hF13, 5'd0,  3'b010, 5'd7); // CSRRS mimpid, x0
        imem[77] = enc_csr(12'hF14, 5'd0,  3'b010, 5'd7); // CSRRS mhartid, x0
        imem[78] = enc_csr(12'hF15, 5'd0,  3'b010, 5'd7); // CSRRS mconfigptr, x0

        imem[79] = enc_i(1, 5'd0, 3'b000, 5'd7, 7'b0010011); // Restore x7 = 1
        imem[80] = 32'h0000_006F;                            // JAL x0, 0 (terminal loop)

        // Trap handler at byte address 0x0180 (imem[96])
        imem[96] = 32'h3020_0073;                            // MRET

        repeat (5) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        $display("");
        $display("==================================================");
        $display(" RV32I CORE SANITY TEST START");
        $display("==================================================");

        repeat (1800) @(posedge clk);
        #1;

        check_reg(0,  32'h0000_0000);
        check_reg(1,  32'h0000_0005);
        check_reg(2,  32'h0000_0007);
        check_reg(3,  32'h0000_000C);
        check_reg(4,  32'h0000_0002);
        check_reg(5,  32'h0000_00C8);
        check_reg(6,  32'h0000_00C8);
        check_reg(7,  32'h0000_0001);
        check_reg(8,  32'h0000_0002);
        check_reg(9,  32'h0000_0000);
        check_reg(10, 32'h0000_0000);
        check_reg(11, 32'h0000_0007);
        check_reg(12, 32'h0000_0005);
        check_reg(13, 32'h0000_0003);
        check_reg(14, 32'h0000_0001);
        check_reg(15, 32'h0000_0001);
        check_reg(16, 32'h0000_0006);
        check_reg(17, 32'h0000_0007);
        check_reg(18, 32'h0000_0001);
        check_reg(19, 32'h0000_0014);
        check_reg(20, 32'h0000_0003);
        check_reg(21, 32'h0000_0003);
        check_reg(22, 32'h1234_5000);
        check_reg(23, 32'hFFFF_FFFF);
        check_reg(24, 32'h0000_000C);
        check_reg(25, 32'h0000_0005);
        check_reg(26, 32'h0000_0005);
        check_reg(27, 32'h0000_0007);
        check_reg(28, 32'h0000_0007);
        check_reg(29, 32'h1234_5000);
        check_reg(30, 32'h0000_006F);
        check_reg(31, 32'h0000_00B8);

        check_mem_byte(16'h0100, 8'h0C);
        check_mem_byte(16'h0101, 8'h00);
        check_mem_byte(16'h0102, 8'h00);
        check_mem_byte(16'h0103, 8'h00);
        check_mem_byte(16'h0104, 8'h05);
        check_mem_byte(16'h0106, 8'h07);
        check_mem_byte(16'h0108, 8'h00);
        check_mem_byte(16'h0109, 8'h50);
        check_mem_byte(16'h010A, 8'h34);
        check_mem_byte(16'h010B, 8'h12);

        if (!reset_pc_seen)
            $fatal(1, "FAIL: first instruction fetch was not observed at RESET_PC");
        if (branch_count < 6)
            $fatal(1, "FAIL: expected six taken branches, observed %0d", branch_count);
        if (jal_count < 1)
            $fatal(1, "FAIL: JAL was not observed");
        if (jalr_count < 1)
            $fatal(1, "FAIL: JALR was not observed");
        if (data_read_count < 6 || data_write_count < 3)
            $fatal(1, "FAIL: memory transactions missing (reads=%0d writes=%0d)",
                   data_read_count, data_write_count);
        if (imem_wait_cycles == 0 || dmem_wait_cycles == 0)
            $fatal(1, "FAIL: expected instruction/data memory wait states were not exercised");
        if (illegal_seen)
            $fatal(1, "FAIL: illegal instruction indication asserted");
        if (trap_seen)
            $fatal(1, "FAIL: unexpected trap observed in base RV32I test");

        not_covered_count = 0;
        $display("\n==================================================");
        $display(" RV32I INSTRUCTION FUNCTIONAL COVERAGE");
        $display("==================================================");
        for (cov_i = 0; cov_i < 37; cov_i = cov_i + 1) begin
            $display("  %-8s : %0d", rv32i_cov_name[cov_i], rv32i_cov[cov_i]);
            if (rv32i_cov[cov_i] == 0)
                not_covered_count = not_covered_count + 1;
        end
        $display("--------------------------------------------------");
        $display("Retired recognized instructions : %0d", retired_instruction_count);
        $display("Covered mnemonics               : %0d / 37", 37 - not_covered_count);
        $display("Mnemonic coverage               : %0.2f%%", 100.0 * (37 - not_covered_count) / 37.0);
        $display("==================================================");
        if (not_covered_count != 0)
            $fatal(1, "RV32I functional coverage incomplete: %0d mnemonics missing", not_covered_count);

        $display("");
        $display("--------------------------------------------------");
        $display("Coverage counters:");
        $display("  Taken branches       : %0d", branch_count);
        $display("  JAL count            : %0d", jal_count);
        $display("  JALR count           : %0d", jalr_count);
        $display("  Data-memory reads    : %0d", data_read_count);
        $display("  Data-memory writes   : %0d", data_write_count);
        $display("  I-memory wait cycles : %0d", imem_wait_cycles);
        $display("  D-memory wait cycles : %0d", dmem_wait_cycles);
        $display("--------------------------------------------------");

        // PHASE 2: EXTERNAL MACHINE-MODE INTERRUPT + MRET + SW/TIMER IRQ TOGGLES
        $display("");
        $display("==================================================");
        $display(" EXTERNAL MACHINE INTERRUPT TEST START");
        $display("==================================================");

        allow_trap_in_irq_phase = 1'b1;

        @(negedge clk);
        external_irq = 1'b0;
        software_irq = 1'b0;
        timer_irq    = 1'b0;

        dut.csr_reg_i.csr_mem[2] = 32'h0000_0180; // mtvec -> 0x0180 (imem[96], MRET)
        dut.csr_reg_i.csr_mem[1] = 32'h0000_0888; // mie: MEIE | MTIE | MSIE
        dut.csr_reg_i.csr_mem[0][3] = 1'b1;       // mstatus.MIE = 1

        #1;
        if (dut.csr_reg_i.csr_mem[1][11] !== 1'b1)
            $fatal(1, "FAIL: mie.MEIE was not configured");
        if (dut.csr_reg_i.csr_mem[0][3] !== 1'b1)
            $fatal(1, "FAIL: mstatus.MIE was not configured");

        external_irq = 1'b1;
        #1;

        if (dut.external_irq_taken_MW !== 1'b1)
            $fatal(1, "FAIL: external interrupt was not qualified; check data_wait/redirect gating");

        $display("PASS: external_irq_taken_MW asserted");

        @(posedge clk);
        #1;

        if (dut.csr_reg_i.csr_mem[4] !== 32'h8000_000B)
            $fatal(1, "FAIL: mcause expected 8000000B, got %08h", dut.csr_reg_i.csr_mem[4]);
        $display("PASS: mcause = %08h (machine external interrupt)", dut.csr_reg_i.csr_mem[4]);

        if (dut.csr_reg_i.csr_mem[5] !== 32'h0000_0000)
            $fatal(1, "FAIL: mtval expected 00000000, got %08h", dut.csr_reg_i.csr_mem[5]);
        $display("PASS: mtval = 00000000");

        if (dut.csr_reg_i.csr_mem[3][1:0] !== 2'b00)
            $fatal(1, "FAIL: mepc is not 4-byte aligned: %08h", dut.csr_reg_i.csr_mem[3]);
        $display("PASS: mepc captured aligned resume PC = %08h", dut.csr_reg_i.csr_mem[3]);

        if (epc_debug !== 32'h0000_0180)
            $fatal(1, "FAIL: trap redirect expected 00000180, got %08h", epc_debug);
        $display("PASS: trap redirected to mtvec = %08h", epc_debug);

        if (trap_taken !== 1'b1)
            $fatal(1, "FAIL: trap_taken/epc_taken was not asserted on entry");
        $display("PASS: trap_taken asserted for interrupt entry");

        if (dut.csr_reg_i.csr_mem[0][3] !== 1'b0)
            $fatal(1, "FAIL: mstatus.MIE was not cleared on interrupt entry");
        if (dut.csr_reg_i.csr_mem[0][7] !== 1'b1)
            $fatal(1, "FAIL: mstatus.MPIE did not capture previous MIE=1");
        $display("PASS: mstatus updated (MIE=0, MPIE=1)");

        @(negedge clk);
        external_irq = 1'b0;

        // Let the core fetch and retire MRET at 0x0180 so is_mret and epc_taken toggle 0->1->0
        repeat (16) @(posedge clk);

        // Exercise software_irq and timer_irq acceptance + MRET return in SoC
        @(negedge clk);
        dut.csr_reg_i.csr_mem[2] = 32'h0000_0180;
        dut.csr_reg_i.csr_mem[1] = 32'h0000_0888;
        dut.csr_reg_i.csr_mem[0][3] = 1'b1;
        software_irq = 1'b1;
        repeat (6) @(posedge clk);
        @(negedge clk);
        software_irq = 1'b0;
        repeat (14) @(posedge clk);

        @(negedge clk);
        dut.csr_reg_i.csr_mem[2] = 32'h0000_0180;
        dut.csr_reg_i.csr_mem[1] = 32'h0000_0888;
        dut.csr_reg_i.csr_mem[0][3] = 1'b1;
        timer_irq = 1'b1;
        repeat (6) @(posedge clk);
        @(negedge clk);
        timer_irq = 1'b0;
        repeat (14) @(posedge clk);

        $display("==================================================");
        $display(" EXTERNAL MACHINE INTERRUPT TEST COMPLETED");
        $display("==================================================");
        $display(" RV32I CORE SANITY TEST COMPLETED");
        $display("Waiting for standalone CSR directed tests...");
        wait (csr_tests_done === 1'b1);
        $display("--------------------------------------------------");
        $finish;
    end

    // ------------------------------------------------------------
    // CSR directed-test helpers
    // ------------------------------------------------------------
    task automatic csr_set_inst;
        input [11:0] csr_number;
        input [2:0]  funct3;
        input [4:0]  rs1_or_zimm;
        begin
            csr_inst = {csr_number, rs1_or_zimm, funct3, 5'd1, 7'b1110011};
        end
    endtask

    task automatic csr_write_check;
        input [11:0] csr_number;
        input [2:0]  funct3;
        input [4:0]  rs1_or_zimm;
        input [31:0] write_data;
        input [31:0] expected;
        begin
            @(negedge clk);
            csr_set_inst(csr_number, funct3, rs1_or_zimm);
            csr_wdata = write_data;
            csr_rd    = 1'b0;
            csr_wr    = 1'b1;

            @(posedge clk);
            @(negedge clk);
            csr_wr    = 1'b0;
            csr_wdata = 32'b0;

            csr_set_inst(csr_number, 3'b010, 5'd1);
            csr_rd = 1'b1;
            #1;
            if (csr_rdata !== expected)
                $fatal(1, "CSR WRITE FAIL addr=%03h funct3=%b expected=%08h actual=%08h",
                       csr_number, funct3, expected, csr_rdata);

            @(negedge clk);
            csr_rd = 1'b0;
        end
    endtask

    task automatic csr_read_check;
        input [11:0] csr_number;
        input [31:0] expected;
        begin
            @(negedge clk);
            csr_set_inst(csr_number, 3'b010, 5'd1);
            csr_rd = 1'b1;
            #1;
            if (csr_rdata !== expected)
                $fatal(1, "CSR READ FAIL addr=%03h expected=%08h actual=%08h",
                       csr_number, expected, csr_rdata);
            csr_rd = 1'b0;
        end
    endtask

    // ------------------------------------------------------------
    // CSR functional coverage stimulus
    // ------------------------------------------------------------
    initial begin : csr_directed_tests
        csr_tests_done = 1'b0;
        csr_rst = 1'b1;
        csr_addr_unused = 32'b0;
        csr_wdata = 32'b0;
        csr_pc = 32'h0000_0120;
        csr_timer_irq = 1'b0;
        csr_software_irq = 1'b0;
        csr_external_irq = 1'b0;
        csr_exception = 1'b0;
        csr_exception_cause = 32'b0;
        csr_exception_value = 32'b0;
        csr_rd = 1'b0;
        csr_wr = 1'b0;
        csr_is_mret = 1'b0;
        csr_inst = 32'b0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        csr_rst = 1'b0;
        @(posedge clk);
        @(negedge clk);

        // Reset values and read-enable/default-address paths
        csr_read_check(12'h300, 32'h0000_1800);
        csr_read_check(12'h304, 32'h0000_0000);
        csr_read_check(12'h305, 32'h0000_0000);
        csr_read_check(12'h340, 32'h0000_0000);
        csr_read_check(12'h341, 32'h0000_0000);
        csr_read_check(12'h342, 32'h0000_0000);
        csr_read_check(12'h343, 32'h0000_0000);
        csr_read_check(12'h301, 32'h0000_0000);
        csr_read_check(12'h310, 32'h0000_0000);
        csr_read_check(12'hF11, 32'h0000_0000);
        csr_read_check(12'hF12, 32'h0000_0000);
        csr_read_check(12'hF13, 32'h0000_0000);
        csr_read_check(12'hF14, 32'h0000_0000);
        csr_read_check(12'hF15, 32'h0000_0000);
        csr_read_check(12'h3FF, 32'h0000_0000);

        // csr_rd low must force rdata to zero
        @(negedge clk);
        csr_set_inst(12'h300, 3'b010, 5'd1);
        csr_rd = 1'b0;
        #1;
        if (csr_rdata !== 32'b0)
            $fatal(1, "CSR read-disable path failed");

        // All six Zicsr operation encodings (including rs1/zimm bit 4 = 16 and 31)
        csr_write_check(12'h340, 3'b001, 5'd16, 32'hA5A5_5A5A, 32'hA5A5_5A5A);
        csr_write_check(12'h340, 3'b010, 5'd31, 32'h0000_000F, 32'hA5A5_5A5F);
        csr_write_check(12'h340, 3'b011, 5'd16, 32'h0000_000C, 32'hA5A5_5A53);
        csr_write_check(12'h340, 3'b101, 5'd7,  32'hFFFF_FFFF, 32'h0000_0007);
        csr_write_check(12'h340, 3'b110, 5'd8,  32'hFFFF_FFFF, 32'h0000_000F);
        csr_write_check(12'h340, 3'b111, 5'd3,  32'hFFFF_FFFF, 32'h0000_000C);

        // rs1/zimm=0 suppresses writes
        csr_write_check(12'h340, 3'b001, 5'd1, 32'h1234_5678, 32'h1234_5678);
        @(negedge clk);
        csr_set_inst(12'h340, 3'b010, 5'd0);
        csr_wdata = 32'hFFFF_FFFF; csr_wr = 1'b1;
        @(posedge clk); @(negedge clk); csr_wr = 1'b0;
        csr_read_check(12'h340, 32'h1234_5678);

        @(negedge clk);
        csr_set_inst(12'h340, 3'b011, 5'd0);
        csr_wdata = 32'hFFFF_FFFF; csr_wr = 1'b1;
        @(posedge clk); @(negedge clk); csr_wr = 1'b0;
        csr_read_check(12'h340, 32'h1234_5678);

        @(negedge clk);
        csr_set_inst(12'h340, 3'b110, 5'd0);
        csr_wr = 1'b1;
        @(posedge clk); @(negedge clk); csr_wr = 1'b0;
        csr_read_check(12'h340, 32'h1234_5678);

        @(negedge clk);
        csr_set_inst(12'h340, 3'b111, 5'd0);
        csr_wr = 1'b1;
        @(posedge clk); @(negedge clk); csr_wr = 1'b0;
        csr_read_check(12'h340, 32'h1234_5678);

        // WARL masks and read-only CSRs
        csr_write_check(12'h300, 3'b001, 5'd1, 32'hFFFF_FFFF, 32'h0000_1888);
        csr_write_check(12'h304, 3'b001, 5'd1, 32'hFFFF_FFFF, 32'h0000_0888);
        csr_write_check(12'h305, 3'b001, 5'd1, 32'h0000_0103, 32'h0000_0100);
        csr_write_check(12'h341, 3'b001, 5'd1, 32'h0000_0223, 32'h0000_0220);
        csr_write_check(12'h310, 3'b001, 5'd1, 32'hFFFF_FFFF, 32'h0000_0000);
        csr_write_check(12'h301, 3'b001, 5'd1, 32'hFFFF_FFFF, 32'h0000_0000);
        csr_write_check(12'h344, 3'b001, 5'd1, 32'hFFFF_FFFF, 32'h0000_0000);
        csr_write_check(12'hF11, 3'b001, 5'd1, 32'hFFFF_FFFF, 32'h0000_0000);

        // Full-width 0 <-> 1 toggle sweep
        csr_write_check(12'h340, 3'b001, 5'd16, 32'hFFFF_FFFF, 32'hFFFF_FFFF);
        csr_write_check(12'h340, 3'b001, 5'd0,  32'h0000_0000, 32'h0000_0000);
        csr_write_check(12'h305, 3'b001, 5'd1,  32'hFFFF_FFFF, 32'hFFFF_FFFC);
        csr_write_check(12'h305, 3'b001, 5'd1,  32'h0000_0000, 32'h0000_0000);
        csr_write_check(12'h341, 3'b001, 5'd1,  32'hFFFF_FFFF, 32'hFFFF_FFFC);
        csr_write_check(12'h341, 3'b001, 5'd1,  32'h0000_0000, 32'h0000_0000);
        csr_write_check(12'h342, 3'b001, 5'd1,  32'hFFFF_FFFF, 32'hFFFF_FFFF);
        csr_write_check(12'h342, 3'b001, 5'd1,  32'h0000_0000, 32'h0000_0000);
        csr_write_check(12'h343, 3'b001, 5'd1,  32'hFFFF_FFFF, 32'hFFFF_FFFF);
        csr_write_check(12'h343, 3'b001, 5'd1,  32'h0000_0000, 32'h0000_0000);
        csr_write_check(12'h304, 3'b001, 5'd1,  32'hFFFF_FFFF, 32'h0000_0888);
        csr_write_check(12'h304, 3'b001, 5'd1,  32'h0000_0000, 32'h0000_0000);
        csr_write_check(12'h300, 3'b001, 5'd1,  32'hFFFF_FFFF, 32'h0000_1888);
        csr_write_check(12'h300, 3'b001, 5'd1,  32'h0000_0000, 32'h0000_1800);

        // MIP pending reflection
        @(negedge clk);
        csr_timer_irq = 1'b1;
        csr_software_irq = 1'b1;
        csr_external_irq = 1'b1;
        csr_set_inst(12'h344, 3'b010, 5'd1);
        csr_rd = 1'b1; #1;
        if (csr_rdata !== 32'h0000_0888)
            $fatal(1, "MIP pending reflection failed: %08h", csr_rdata);
        csr_rd = 1'b0;
        csr_timer_irq = 1'b0;
        csr_software_irq = 1'b0;
        csr_external_irq = 1'b0;

        // Synchronous exception + MRET (including 1->0 return on pc/cause/value/inst)
        csr_write_check(12'h305, 3'b001, 5'd1, 32'h0000_0300, 32'h0000_0300);
        csr_write_check(12'h300, 3'b001, 5'd1, 32'h0000_1888, 32'h0000_1888);
        @(negedge clk);
        csr_pc = 32'h0000_0456;
        csr_exception_cause = 32'd2;
        csr_exception_value = 32'hDEAD_BEEF;
        csr_exception = 1'b1;
        @(posedge clk); @(negedge clk);
        csr_exception = 1'b0;
        csr_pc = 32'h0000_0000;
        csr_exception_cause = 32'd0;
        csr_exception_value = 32'h0000_0000;
        csr_inst = 32'h0000_0000;
        if (csr_epc_taken !== 1'b1 || csr_epc !== 32'h0000_0300)
            $fatal(1, "Exception redirect failed epc=%08h taken=%b", csr_epc, csr_epc_taken);
        csr_read_check(12'h341, 32'h0000_0456);
        csr_read_check(12'h342, 32'd2);
        csr_read_check(12'h343, 32'hDEAD_BEEF);
        csr_read_check(12'h300, 32'h0000_1880);

        @(negedge clk);
        csr_is_mret = 1'b1;
        @(posedge clk); @(negedge clk);
        csr_is_mret = 1'b0;
        if (csr_epc_taken !== 1'b1 || csr_epc !== 32'h0000_0456)
            $fatal(1, "MRET redirect failed epc=%08h taken=%b", csr_epc, csr_epc_taken);
        csr_read_check(12'h300, 32'h0000_1888);

        // Interrupt sources and priority
        csr_write_check(12'h300, 3'b001, 5'd1, 32'h0000_1888, 32'h0000_1888);
        csr_write_check(12'h304, 3'b001, 5'd1, 32'h0000_0888, 32'h0000_0888);
        csr_write_check(12'h305, 3'b001, 5'd1, 32'h0000_0400, 32'h0000_0400);

        @(negedge clk); csr_pc = 32'h0000_0500; csr_external_irq = 1'b1;
        #1;
        if (csr_external_irq_taken !== 1'b1 || csr_irq_taken !== 1'b1)
            $fatal(1, "External IRQ acceptance failed");
        @(posedge clk); @(negedge clk); csr_external_irq = 1'b0; csr_pc = 32'h0000_0000;
        csr_read_check(12'h342, 32'h8000_000B);

        csr_write_check(12'h300, 3'b001, 5'd1, 32'h0000_1888, 32'h0000_1888);
        @(negedge clk); csr_pc = 32'h0000_0600; csr_software_irq = 1'b1;
        #1;
        if (csr_software_irq_taken !== 1'b1)
            $fatal(1, "Software IRQ acceptance failed");
        @(posedge clk); @(negedge clk); csr_software_irq = 1'b0; csr_pc = 32'h0000_0000;
        csr_read_check(12'h342, 32'h8000_0003);

        csr_write_check(12'h300, 3'b001, 5'd1, 32'h0000_1888, 32'h0000_1888);
        @(negedge clk); csr_pc = 32'h0000_0700; csr_timer_irq = 1'b1;
        #1;
        if (csr_timer_irq_taken !== 1'b1)
            $fatal(1, "Timer IRQ acceptance failed");
        @(posedge clk); @(negedge clk); csr_timer_irq = 1'b0; csr_pc = 32'h0000_0000;
        csr_read_check(12'h342, 32'h8000_0007);

        csr_write_check(12'h300, 3'b001, 5'd1, 32'h0000_1888, 32'h0000_1888);
        @(negedge clk);
        csr_external_irq = 1'b1; csr_software_irq = 1'b1; csr_timer_irq = 1'b1;
        #1;
        if (csr_external_irq_taken !== 1'b1 ||
            csr_software_irq_taken !== 1'b0 ||
            csr_timer_irq_taken !== 1'b0)
            $fatal(1, "IRQ priority external > software > timer failed");
        @(posedge clk); @(negedge clk);
        csr_external_irq = 1'b0; csr_software_irq = 1'b0; csr_timer_irq = 1'b0;
        csr_read_check(12'h342, 32'h8000_000B);

        csr_write_check(12'h300, 3'b001, 5'd1, 32'h0000_1888, 32'h0000_1888);
        @(negedge clk);
        csr_external_irq = 1'b1;
        csr_exception = 1'b1;
        #1;
        if (csr_irq_taken !== 1'b0 || csr_external_irq_taken !== 1'b0)
            $fatal(1, "Exception did not suppress IRQ-taken outputs");
        @(posedge clk); @(negedge clk);
        csr_exception = 1'b0;
        csr_external_irq = 1'b0;

        $display("PASS: Standalone CSR directed tests completed");
        csr_tests_done = 1'b1;
    end

    task automatic check_reg;
        input integer reg_num;
        input [31:0] expected;
        reg [31:0] actual;
        begin
            if (reg_num == 0)
                actual = 32'b0;
            else
                actual = dut.reg_file_i.reg_mem[reg_num];

            if (actual !== expected) begin
                $display("FAIL: x%0d expected %08h, got %08h", reg_num, expected, actual);
                $fatal(1, "CORE SANITY FAILED");
            end
            else begin
                $display("PASS: x%0d = %08h", reg_num, actual);
            end
        end
    endtask

    task automatic check_mem_byte;
        input [15:0] address;
        input [7:0] expected;
        begin
            if (dmem[address] !== expected) begin
                $display("FAIL: DMEM[%04h] expected %02h, got %02h",
                         address, expected, dmem[address]);
                $fatal(1, "CORE SANITY FAILED");
            end
        end
    endtask

    initial begin
        #200000;
        $fatal(1, "WATCHDOG TIMEOUT: Core sanity test did not complete");
    end

    // ============================================================
    // INTEGRATED CSR PIPELINE DIAGNOSTIC MONITOR
    // ============================================================
    always @(posedge clk) begin
        if (rst === 1'b0) begin
            if (dut.valid_DE &&
                (dut.inst_DE[6:0] == 7'b1110011) &&
                (dut.inst_DE[14:12] != 3'b000)) begin
                $display(
                    "[CSR_DIAG][DE] t=%0t pc=%08h inst=%08h csr=%03h funct3=%b rs1=%0d rd=%0d csr_rd_DE=%b csr_wr_DE=%b mret_DE=%b",
                    $time, dut.pc_out_DE, dut.inst_DE, dut.inst_DE[31:20],
                    dut.inst_DE[14:12], dut.inst_DE[19:15], dut.inst_DE[11:7],
                    dut.csr_rd_DE, dut.csr_wr_DE, dut.is_mret_DE
                );
            end

            if (dut.valid_MW &&
                (dut.inst_MW[6:0] == 7'b1110011) &&
                (dut.inst_MW[14:12] != 3'b000)) begin
                $display(
                    "[CSR_DIAG][MW] t=%0t pc=%08h inst=%08h csr=%03h funct3=%b csr_rd_MW=%b csr_wr_MW=%b csr_access=%b funct3_valid=%b addr_implemented=%b read_only=%b write_attempt=%b illegal_csr=%b exception_block=%b exception=%b cause=%08h value=%08h",
                    $time, dut.pc_out_MW, dut.inst_MW, dut.inst_MW[31:20],
                    dut.inst_MW[14:12], dut.csr_rd_MW, dut.csr_wr_MW,
                    dut.csr_access_MW, dut.csr_valid_funct3_MW,
                    dut.csr_implemented_addr_MW, dut.csr_read_only_addr_MW,
                    dut.csr_write_attempt_MW, dut.csr_illegal_access_MW,
                    dut.exception_block_wb_MW, dut.exception_redirect_MW,
                    dut.exception_cause_MW, dut.exception_value_MW
                );
            end
        end
    end

endmodule
