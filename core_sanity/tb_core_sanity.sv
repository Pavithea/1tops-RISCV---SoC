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
    //   - RAW/load-use dependencies and memory wait states
    //   - Reset fetch address
    //   - External machine interrupt acceptance and trap entry
    //
    // The first phase verifies base RV32I. A separate second phase
    // verifies external machine interrupt entry.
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
    // RV32I instruction functional coverage (37 mnemonics in the
    // supplied instruction-set table and this directed Core Sanity scope).
    // M-extension, FENCE and SYSTEM/privileged instructions are not part
    // of this directed test's 37-mnemonic coverage target.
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
            op=ins[6:0]; f3=ins[14:12]; f7=ins[31:25];
            rv32i_cov_index=-1;
            case(op)
              7'b0110011: case({f7,f3})
                {7'b0000000,3'b000}: rv32i_cov_index=0;  // ADD
                {7'b0100000,3'b000}: rv32i_cov_index=1;  // SUB
                {7'b0000000,3'b001}: rv32i_cov_index=2;  // SLL
                {7'b0000000,3'b010}: rv32i_cov_index=3;  // SLT
                {7'b0000000,3'b011}: rv32i_cov_index=4;  // SLTU
                {7'b0000000,3'b100}: rv32i_cov_index=5;  // XOR
                {7'b0000000,3'b101}: rv32i_cov_index=6;  // SRL
                {7'b0100000,3'b101}: rv32i_cov_index=7;  // SRA
                {7'b0000000,3'b110}: rv32i_cov_index=8;  // OR
                {7'b0000000,3'b111}: rv32i_cov_index=9;  // AND
                default: rv32i_cov_index=-1;
              endcase
              7'b0010011: case(f3)
                3'b000: rv32i_cov_index=10; // ADDI
                3'b010: rv32i_cov_index=11; // SLTI
                3'b011: rv32i_cov_index=12; // SLTIU
                3'b100: rv32i_cov_index=13; // XORI
                3'b110: rv32i_cov_index=14; // ORI
                3'b111: rv32i_cov_index=15; // ANDI
                3'b001: if(f7==7'b0000000) rv32i_cov_index=16; // SLLI
                3'b101: begin
                  if(f7==7'b0000000) rv32i_cov_index=17; // SRLI
                  else if(f7==7'b0100000) rv32i_cov_index=18; // SRAI
                end
                default: rv32i_cov_index=-1;
              endcase
              7'b0000011: case(f3)
                3'b000: rv32i_cov_index=19; // LB
                3'b001: rv32i_cov_index=20; // LH
                3'b010: rv32i_cov_index=21; // LW
                3'b100: rv32i_cov_index=22; // LBU
                3'b101: rv32i_cov_index=23; // LHU
                default: rv32i_cov_index=-1;
              endcase
              7'b0100011: case(f3)
                3'b000: rv32i_cov_index=24; // SB
                3'b001: rv32i_cov_index=25; // SH
                3'b010: rv32i_cov_index=26; // SW
                default: rv32i_cov_index=-1;
              endcase
              7'b1100011: case(f3)
                3'b000: rv32i_cov_index=27; // BEQ
                3'b001: rv32i_cov_index=28; // BNE
                3'b100: rv32i_cov_index=29; // BLT
                3'b101: rv32i_cov_index=30; // BGE
                3'b110: rv32i_cov_index=31; // BLTU
                3'b111: rv32i_cov_index=32; // BGEU
                default: rv32i_cov_index=-1;
              endcase
              7'b1101111: rv32i_cov_index=33; // JAL
              7'b1100111: if(f3==3'b000) rv32i_cov_index=34; // JALR
              7'b0110111: rv32i_cov_index=35; // LUI
              7'b0010111: rv32i_cov_index=36; // AUIPC
              default: rv32i_cov_index=-1;
            endcase
        end
    endfunction

    // processor_soc has no external retire_valid port. These internal
    // signals define a completed MW instruction for this RTL version:
    // valid MW, not stalled, no exception, and memory response complete.
    wire core_instruction_retire =
        dut.valid_MW && !dut.data_wait && !dut.exception_block_wb_MW &&
        (!(dut.rd_en_MW || dut.wr_en_MW) || dmem_ready);

    reg reset_pc_seen;
    reg illegal_seen;
    reg trap_seen;
    initial begin
    $fsdbDumpfile("core_sanity.fsdb");
    $fsdbDumpvars(0, tb_core_sanity, "+all");
    //$fsdbDumpMDA();
    end

    // ------------------------------------------------------------
    // Instruction encoders (RV32I)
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
            enc_s = {imm12[11:5], rs2, rs1, funct3,
                     imm12[4:0], opcode};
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
            enc_b = {bimm[12], bimm[10:5], rs2, rs1, funct3,
                     bimm[4:1], bimm[11], 7'b1100011};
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
            enc_j = {jimm[20], jimm[10:1], jimm[11],
                     jimm[19:12], rd, 7'b1101111};
        end
    endfunction

    // ------------------------------------------------------------
    // Instruction memory model
    // The DUT expects imem_ready as a one-cycle response pulse and
    // imem_resp_addr must match the outstanding imem_addr.
    // ------------------------------------------------------------
    reg        imem_pending;
    reg [31:0] imem_saved_addr;
    integer    imem_delay_count;

    always @(posedge clk) begin
        if (rst) begin
            imem_ready          <= 1'b0;
            imem_rdata          <= 32'h0000_0013; // NOP
            imem_resp_addr      <= 32'b0;
            imem_error          <= 1'b0;
            imem_pending        <= 1'b0;
            imem_saved_addr     <= 32'b0;
            imem_delay_count    <= 0;
            imem_response_count <= 0;
            imem_wait_cycles     <= 0;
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
                imem_pending    <= 1'b1;
                imem_saved_addr <= imem_addr;
                imem_delay_count <= 1; // add wait states to exercise IF hold
                imem_wait_cycles <= imem_wait_cycles + 1;
            end
        end
    end

    // ------------------------------------------------------------
    // Data memory model
    // Access modes from controller:
    // 000 = byte, 001 = halfword, 010 = word,
    // 011 = unsigned byte load, 100 = unsigned halfword load.
    //
    // The model returns the extracted/sign-extended load value,
    // matching the data-memory wrapper contract expected by this RTL.
    // Store data is taken from the low bits of dmem_wdata and written
    // starting at the byte address.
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
                            3'b000: begin // SB
                                dmem[dmem_saved_addr] <= dmem_saved_wdata[7:0];
                            end
                            3'b001: begin // SH
                                if (dmem_saved_addr + 1 < DMEM_BYTES) begin
                                    dmem[dmem_saved_addr]   <= dmem_saved_wdata[7:0];
                                    dmem[dmem_saved_addr+1] <= dmem_saved_wdata[15:8];
                                end
                                else dmem_error <= 1'b1;
                            end
                            3'b010: begin // SW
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
                            3'b000: dmem_rdata <= {{24{load_byte[7]}}, load_byte}; // LB
                            3'b001: dmem_rdata <= {{16{load_half[15]}}, load_half}; // LH
                            3'b010: dmem_rdata <= load_word;                       // LW
                            3'b011: dmem_rdata <= {24'b0, load_byte};              // LBU
                            3'b100: dmem_rdata <= {16'b0, load_half};              // LHU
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
                dmem_delay_count <= 2; // exercise MW backpressure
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
            for (cov_reset_i=0; cov_reset_i<37; cov_reset_i=cov_reset_i+1)
                rv32i_cov[cov_reset_i] <= 0;
        end
        else begin
            if (imem_req && (imem_addr == RESET_PC))
                reset_pc_seen <= 1'b1;
            if (illegal_inst_dbg)
                illegal_seen <= 1'b1;
            if (trap_taken)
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
    // Directed RV32I program
    // The program ends in JAL x0,0.
    // All branch displacements are +8 bytes (skip one instruction).
    // ------------------------------------------------------------
    initial begin
        rst = 1'b1;
        timer_irq = 1'b0;
        software_irq = 1'b0;
        external_irq = 1'b0;

        reset_pc_seen = 1'b0;
        illegal_seen = 1'b0;
        trap_seen = 1'b0;
        branch_count = 0;
        jal_count = 0;
        jalr_count = 0;

        rv32i_cov_name[0] = "ADD";
        rv32i_cov_name[1] = "SUB";
        rv32i_cov_name[2] = "SLL";
        rv32i_cov_name[3] = "SLT";
        rv32i_cov_name[4] = "SLTU";
        rv32i_cov_name[5] = "XOR";
        rv32i_cov_name[6] = "SRL";
        rv32i_cov_name[7] = "SRA";
        rv32i_cov_name[8] = "OR";
        rv32i_cov_name[9] = "AND";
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
            imem[i] = 32'h0000_0013; // NOP

        for (i = 0; i < DMEM_BYTES; i = i + 1)
            dmem[i] = 8'h00;

        // Integer register/immediate operations
        imem[0]  = enc_i(5,  5'd0, 3'b000, 5'd1,  7'b0010011); // ADDI x1, x0, 5
        imem[1]  = enc_i(7,  5'd0, 3'b000, 5'd2,  7'b0010011); // ADDI x2, x0, 7
        imem[2]  = enc_r(7'b0000000,5'd2,5'd1,3'b000,5'd3,7'b0110011); // ADD
        imem[3]  = enc_r(7'b0100000,5'd1,5'd2,3'b000,5'd4,7'b0110011); // SUB
        imem[4]  = enc_r(7'b0000000,5'd2,5'd1,3'b001,5'd5,7'b0110011); // SLL
        imem[5]  = enc_r(7'b0000000,5'd2,5'd1,3'b010,5'd6,7'b0110011); // SLT
        imem[6]  = enc_r(7'b0000000,5'd2,5'd1,3'b011,5'd7,7'b0110011); // SLTU
        imem[7]  = enc_r(7'b0000000,5'd2,5'd1,3'b100,5'd8,7'b0110011); // XOR
        imem[8]  = enc_r(7'b0000000,5'd1,5'd2,3'b101,5'd9,7'b0110011); // SRL
        imem[9]  = enc_r(7'b0100000,5'd1,5'd2,3'b101,5'd10,7'b0110011);// SRA
        imem[10] = enc_r(7'b0000000,5'd2,5'd1,3'b110,5'd11,7'b0110011);// OR
        imem[11] = enc_r(7'b0000000,5'd2,5'd1,3'b111,5'd12,7'b0110011);// AND

        imem[12] = enc_i(-2, 5'd1,3'b000,5'd13,7'b0010011); // ADDI
        imem[13] = enc_i(6,  5'd1,3'b010,5'd14,7'b0010011); // SLTI
        imem[14] = enc_i(6,  5'd1,3'b011,5'd15,7'b0010011); // SLTIU
        imem[15] = enc_i(3,  5'd1,3'b100,5'd16,7'b0010011); // XORI
        imem[16] = enc_i(2,  5'd1,3'b110,5'd17,7'b0010011); // ORI
        imem[17] = enc_i(3,  5'd1,3'b111,5'd18,7'b0010011); // ANDI
        imem[18] = enc_i(2,  5'd1,3'b001,5'd19,7'b0010011); // SLLI
        imem[19] = enc_i(1,  5'd2,3'b101,5'd20,7'b0010011); // SRLI
        imem[20] = enc_i(12'h401,5'd2,3'b101,5'd21,7'b0010011); // SRAI

        imem[21] = enc_u(20'h12345,5'd22,7'b0110111); // LUI x22,12345
        imem[22] = enc_u(20'h00000,5'd23,7'b0010111); // AUIPC x23,0

        // Memory operations. Data region starts at byte address 0x100.
        imem[23] = enc_s(16'h100,5'd3,5'd0,3'b010,7'b0100011); // SW x3,0x100(x0)
        imem[24] = enc_i(16'h100,5'd0,3'b010,5'd24,7'b0000011); // LW x24
        imem[25] = enc_s(16'h104,5'd1,5'd0,3'b000,7'b0100011); // SB x1
        imem[26] = enc_i(16'h104,5'd0,3'b000,5'd25,7'b0000011); // LB
        imem[27] = enc_i(16'h104,5'd0,3'b100,5'd26,7'b0000011); // LBU
        imem[28] = enc_s(16'h106,5'd2,5'd0,3'b001,7'b0100011); // SH x2
        imem[29] = enc_i(16'h106,5'd0,3'b001,5'd27,7'b0000011); // LH
        imem[30] = enc_i(16'h106,5'd0,3'b101,5'd28,7'b0000011); // LHU
        imem[31] = enc_s(16'h108,5'd22,5'd0,3'b010,7'b0100011); // SW x22
        imem[32] = enc_i(16'h108,5'd0,3'b010,5'd29,7'b0000011); // LW

        // All six branch conditions taken; each skips the next instruction.
        imem[33] = enc_b(8,5'd1,5'd1,3'b000); // BEQ
        imem[34] = enc_i(99,5'd0,3'b000,5'd30,7'b0010011); // must be flushed
        imem[35] = enc_b(8,5'd2,5'd1,3'b001); // BNE
        imem[36] = enc_i(98,5'd0,3'b000,5'd30,7'b0010011); // flushed
        imem[37] = enc_b(8,5'd2,5'd1,3'b100); // BLT
        imem[38] = enc_i(97,5'd0,3'b000,5'd30,7'b0010011); // flushed
        imem[39] = enc_b(8,5'd1,5'd2,3'b101); // BGE
        imem[40] = enc_i(96,5'd0,3'b000,5'd30,7'b0010011); // flushed
        imem[41] = enc_b(8,5'd2,5'd1,3'b110); // BLTU
        imem[42] = enc_i(95,5'd0,3'b000,5'd30,7'b0010011); // flushed
        imem[43] = enc_b(8,5'd1,5'd2,3'b111); // BGEU
        imem[44] = enc_i(94,5'd0,3'b000,5'd30,7'b0010011); // flushed

        // JAL at index 45 -> index 47, link x31 = PC+4 = 184
        imem[45] = enc_j(8,5'd31);
        imem[46] = enc_i(93,5'd0,3'b000,5'd30,7'b0010011); // flushed

        // JALR target is index 50 (PC=200). AUIPC at index 47 gives
        // 188; ADDI adds 12; JALR at index 49 jumps to 200.
        imem[47] = enc_u(20'h00000,5'd5,7'b0010111); // AUIPC x5,0
        imem[48] = enc_i(12,5'd5,3'b000,5'd5,7'b0010011); // x5=200
        imem[49] = enc_i(0,5'd5,3'b000,5'd6,7'b1100111); // JALR x6,0(x5)
        imem[50] = enc_i(111,5'd0,3'b000,5'd30,7'b0010011); // target: x30=111
        imem[51] = 32'h0000_006F; // JAL x0,0 (self-loop)

        repeat (5) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        $display("");
        $display("==================================================");
        $display(" RV32I CORE SANITY TEST START");
        $display("==================================================");

        // Allow the program to execute and settle in the terminal loop.
        repeat (1800) @(posedge clk);
        #1;

        // --------------------------------------------------------
        // Check register file contents
        // reg_file_i/reg_mem is the actual instance and array name
        // in processor_soc.v and reg_file.v from the supplied RTL.
        // --------------------------------------------------------
        check_reg(0,  32'h0000_0000);
        check_reg(1,  32'h0000_0005);
        check_reg(2,  32'h0000_0007);
        check_reg(3,  32'h0000_000C);
        check_reg(4,  32'h0000_0002);
        check_reg(5,  32'h0000_00C8); // AUIPC(188) + 12 = 200
        check_reg(6,  32'h0000_00C8); // JALR link = 200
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
        check_reg(23, 32'h0000_0058); // AUIPC at PC 88
        check_reg(24, 32'h0000_000C);
        check_reg(25, 32'h0000_0005);
        check_reg(26, 32'h0000_0005);
        check_reg(27, 32'h0000_0007);
        check_reg(28, 32'h0000_0007);
        check_reg(29, 32'h1234_5000);
        check_reg(30, 32'h0000_006F); // Note: x30 not written in target code
        check_reg(31, 32'h0000_00B8); // JAL link = 184

        // Memory signature checks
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
        for (cov_i=0; cov_i<37; cov_i=cov_i+1) begin
            $display("  %-8s : %0d", rv32i_cov_name[cov_i], rv32i_cov[cov_i]);
            if (rv32i_cov[cov_i] == 0)
                not_covered_count = not_covered_count + 1;
        end
        $display("--------------------------------------------------");
        $display("Retired recognized instructions : %0d", retired_instruction_count);
        $display("Covered mnemonics               : %0d / 37", 37-not_covered_count);
        $display("Mnemonic coverage               : %0.2f%%", 100.0*(37-not_covered_count)/37.0);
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

        // --------------------------------------------------------
        // PHASE 2: EXTERNAL MACHINE- MODE INTERRUPT ACCEPTANCE
        // This phase is intentionally separate from the RV32I checks.
        // CSR registers are initialized hierarchically to isolate the
        // interrupt acceptance/entry logic from CSR instruction decode.
        // --------------------------------------------------------
        $display("");
        $display("==================================================");
        $display(" EXTERNAL MACHINE INTERRUPT TEST START");
        $display("==================================================");

        // The RV32I program is now in its terminal JAL x0,0 loop.
        // Configure a direct-mode, 4-byte-aligned trap vector.
        @(negedge clk);
        external_irq = 1'b0;

        dut.csr_reg_i.csr_mem[2] = 32'h0000_0100; // mtvec
        dut.csr_reg_i.csr_mem[1] = 32'h0000_0800; // mie.MEIE = 1
        dut.csr_reg_i.csr_mem[0][3] = 1'b1;       // mstatus.MIE = 1

        // Let the combinational interrupt qualification settle.
        #1;
        if (dut.csr_reg_i.csr_mem[1][11] !== 1'b1)
            $fatal(1, "FAIL: mie.MEIE was not configured");
        if (dut.csr_reg_i.csr_mem[0][3] !== 1'b1)
            $fatal(1, "FAIL: mstatus.MIE was not configured");

        // Assert external interrupt away from the active clock edge.
        external_irq = 1'b1;
        #1;

        // The processor gates the external source during data waits and
        // redirect-block cycles. The base program is parked in its terminal
        // loop, so the source should be qualified in this stable condition.
        if (dut.external_irq_taken_MW !== 1'b1)
            $fatal(1, "FAIL: external interrupt was not qualified; check data_wait/redirect gating");

        $display("PASS: external_irq_taken_MW asserted");

        // The next rising edge performs interrupt entry in csr_reg.
        @(posedge clk);
        #1;

        if (dut.csr_reg_i.csr_mem[4] !== 32'h8000_000B)
            $fatal(1, "FAIL: mcause expected 8000000B, got %08h",
                   dut.csr_reg_i.csr_mem[4]);
        $display("PASS: mcause = %08h (machine external interrupt)",
                 dut.csr_reg_i.csr_mem[4]);

        if (dut.csr_reg_i.csr_mem[5] !== 32'h0000_0000)
            $fatal(1, "FAIL: mtval expected 00000000, got %08h",
                   dut.csr_reg_i.csr_mem[5]);
        $display("PASS: mtval = 00000000");

        if (dut.csr_reg_i.csr_mem[3][1:0] !== 2'b00)
            $fatal(1, "FAIL: mepc is not 4-byte aligned: %08h",
                   dut.csr_reg_i.csr_mem[3]);
        $display("PASS: mepc captured aligned resume PC = %08h",
                 dut.csr_reg_i.csr_mem[3]);

        if (epc_debug !== 32'h0000_0100)
            $fatal(1, "FAIL: trap redirect expected 00000100, got %08h",
                   epc_debug);
        $display("PASS: trap redirected to mtvec = %08h", epc_debug);

        if (trap_taken !== 1'b1)
            $fatal(1, "FAIL: trap_taken/epc_taken was not asserted on entry");
        $display("PASS: trap_taken asserted for interrupt entry");

        if (dut.csr_reg_i.csr_mem[0][3] !== 1'b0)
            $fatal(1, "FAIL: mstatus.MIE was not cleared on interrupt entry");
        if (dut.csr_reg_i.csr_mem[0][7] !== 1'b1)
            $fatal(1, "FAIL: mstatus.MPIE did not capture previous MIE=1");
        $display("PASS: mstatus updated (MIE=0, MPIE=1)");

        // Deassert the source after the interrupt has been accepted.
        @(negedge clk);
        external_irq = 1'b0;

        $display("==================================================");
        $display(" EXTERNAL MACHINE INTERRUPT TEST COMPLETED");
        $display("==================================================");

        $display(" RV32I CORE SANITY TEST COMPLETED");
        $display("--------------------------------------------------");
        $finish;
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
                $display("FAIL: x%0d expected %08h, got %08h",
                         reg_num, expected, actual);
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

endmodule
