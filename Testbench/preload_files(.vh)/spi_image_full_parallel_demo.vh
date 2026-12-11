// Auto-generated CRC-protected SPI boot image: full_parallel_demo
// Demonstrates RV32I instruction flow plus concurrent GPIO/SPI/UART/Timer/CLINT/PLIC operation.
// Bytes=1320 payload_words=325
localparam integer FLASH_IMAGE_WORDS = 325;
localparam [31:0] FLASH_IMAGE_CRC = 32'h33bee33b;
initial begin : preload_full_parallel_demo
    flash_image_loaded = 1'b0;
    #1;

    // ------------------------------------------------------------------------
    // SPI BOOT HEADER (20 bytes)
    // magic      = 0x52563332 = ASCII "RV32"
    // words      = 0x00000145 = 325 instructions/words
    // load_addr  = 0x00010000
    // entry_addr = 0x00010000
    // CRC32      = 0x33BEE33B
    // ------------------------------------------------------------------------
    flash.mem[0] = 8'h52; // Magic byte 0: 'R'
    flash.mem[1] = 8'h56; // Magic byte 1: 'V'
    flash.mem[2] = 8'h33; // Magic byte 2: '3'
    flash.mem[3] = 8'h32; // Magic byte 3: '2'
    flash.mem[4] = 8'h45; // Payload word count byte0 = 0x45
    flash.mem[5] = 8'h01; // Payload word count byte1 = 0x01
    flash.mem[6] = 8'h00; // Payload word count byte2
    flash.mem[7] = 8'h00; // Payload word count byte3
    flash.mem[8] = 8'h00; // Load address byte0
    flash.mem[9] = 8'h00; // Load address byte1
    flash.mem[10] = 8'h01; // Load address byte2 = 0x01
    flash.mem[11] = 8'h00; // Load address byte3
    flash.mem[12] = 8'h00; // Entry address byte0
    flash.mem[13] = 8'h00; // Entry address byte1
    flash.mem[14] = 8'h01; // Entry address byte2 = 0x01
    flash.mem[15] = 8'h00; // Entry address byte3
    flash.mem[16] = 8'h3b; // CRC byte0
    flash.mem[17] = 8'he3; // CRC byte1
    flash.mem[18] = 8'hbe; // CRC byte2
    flash.mem[19] = 8'h33; // CRC byte3

    // ========================================================================
    // RV32I/Zicsr PAYLOAD
    // ========================================================================

    // ========================================================================
    // SECTION: CPU / CSR STARTUP AND TRAP-VECTOR SETUP
    // ========================================================================
    // PC 0x00010000 | WORD 0x00000297 | auipc t0, 0x0
    // -> Start forming the trap-handler address relative to the current PC.
    flash.mem[20] = 8'h97; // byte 0 of instruction @ PC 0x00010000
    flash.mem[21] = 8'h02;
    flash.mem[22] = 8'h00;
    flash.mem[23] = 8'h00;
    // PC 0x00010004 | WORD 0x3BC28293 | addi t0, t0, 0x3bc
    // -> Completes t0 = 0x000103BC, the trap-handler entry address.
    flash.mem[24] = 8'h93; // byte 0 of instruction @ PC 0x00010004
    flash.mem[25] = 8'h82;
    flash.mem[26] = 8'hc2;
    flash.mem[27] = 8'h3b;
    // PC 0x00010008 | WORD 0x30529073 | csrw mtvec, t0
    // -> Sets mtvec to 0x000103BC so all machine traps/interrupts enter the handler.
    flash.mem[28] = 8'h73; // byte 0 of instruction @ PC 0x00010008
    flash.mem[29] = 8'h90;
    flash.mem[30] = 8'h52;
    flash.mem[31] = 8'h30;
    // PC 0x0001000C | WORD 0x000202B7 | lui t0, 0x20
    // -> Starts forming the scratch-RAM base 0x00020000.
    flash.mem[32] = 8'hb7; // byte 0 of instruction @ PC 0x0001000C
    flash.mem[33] = 8'h02;
    flash.mem[34] = 8'h02;
    flash.mem[35] = 8'h00;
    // PC 0x00010010 | WORD 0x20028293 | addi t0, t0, 0x200
    // -> t0 = 0x00020200; reserve a scratch save area for the trap handler.
    flash.mem[36] = 8'h93; // byte 0 of instruction @ PC 0x00010010
    flash.mem[37] = 8'h82;
    flash.mem[38] = 8'h02;
    flash.mem[39] = 8'h20;
    // PC 0x00010014 | WORD 0x34029073 | csrw mscratch, t0
    // -> Stores the trap-save-area pointer in mscratch.
    flash.mem[40] = 8'h73; // byte 0 of instruction @ PC 0x00010014
    flash.mem[41] = 8'h90;
    flash.mem[42] = 8'h02;
    flash.mem[43] = 8'h34;
    // PC 0x00010018 | WORD 0x00800293 | li t0, 0x8
    // -> Load mask 0x8 for mstatus.MIE.
    flash.mem[44] = 8'h93; // byte 0 of instruction @ PC 0x00010018
    flash.mem[45] = 8'h02;
    flash.mem[46] = 8'h80;
    flash.mem[47] = 8'h00;
    // PC 0x0001001C | WORD 0x3002B073 | csrc mstatus, t0
    // -> Clear mstatus.MIE, globally masking machine interrupts during setup.
    flash.mem[48] = 8'h73; // byte 0 of instruction @ PC 0x0001001C
    flash.mem[49] = 8'hb0;
    flash.mem[50] = 8'h02;
    flash.mem[51] = 8'h30;
    // PC 0x00010020 | WORD 0x30401073 | csrw mie, zero
    // -> Disable all individual machine interrupt enables while peripherals are configured.
    flash.mem[52] = 8'h73; // byte 0 of instruction @ PC 0x00010020
    flash.mem[53] = 8'h10;
    flash.mem[54] = 8'h40;
    flash.mem[55] = 8'h30;

    // ========================================================================
    // SECTION: CLEAR DATA-SRAM SCRATCH / LOG AREA
    // ========================================================================
    // PC 0x00010024 | WORD 0x000202B7 | lui t0, 0x20
    // -> Point t0 to data SRAM base 0x00020000.
    flash.mem[56] = 8'hb7; // byte 0 of instruction @ PC 0x00010024
    flash.mem[57] = 8'h02;
    flash.mem[58] = 8'h02;
    flash.mem[59] = 8'h00;
    // PC 0x00010028 | WORD 0x02800313 | li t1, 0x28
    // -> Prepare to clear 40 words of scratch/log memory.
    flash.mem[60] = 8'h13; // byte 0 of instruction @ PC 0x00010028
    flash.mem[61] = 8'h03;
    flash.mem[62] = 8'h80;
    flash.mem[63] = 8'h02;
    // PC 0x0001002C | WORD 0x0002A023 | sw zero, 0x0(t0)
    // -> Clear one 32-bit scratch/log word.
    flash.mem[64] = 8'h23; // byte 0 of instruction @ PC 0x0001002C
    flash.mem[65] = 8'ha0;
    flash.mem[66] = 8'h02;
    flash.mem[67] = 8'h00;
    // PC 0x00010030 | WORD 0x00428293 | addi t0, t0, 0x4
    // -> Advance to the next scratch word.
    flash.mem[68] = 8'h93; // byte 0 of instruction @ PC 0x00010030
    flash.mem[69] = 8'h82;
    flash.mem[70] = 8'h42;
    flash.mem[71] = 8'h00;
    // PC 0x00010034 | WORD 0xFFF30313 | addi t1, t1, -0x1
    // -> Decrement the clear-loop counter.
    flash.mem[72] = 8'h13; // byte 0 of instruction @ PC 0x00010034
    flash.mem[73] = 8'h03;
    flash.mem[74] = 8'hf3;
    flash.mem[75] = 8'hff;
    // PC 0x00010038 | WORD 0xFE031AE3 | bnez t1, 0x1002c <_start+0x2c>
    // -> Repeat scratch clearing until all 40 words are zero.
    flash.mem[76] = 8'he3; // byte 0 of instruction @ PC 0x00010038
    flash.mem[77] = 8'h1a;
    flash.mem[78] = 8'h03;
    flash.mem[79] = 8'hfe;

    // ========================================================================
    // SECTION: VISIBLE CPU DEMO: ADD 3 + 4 = 7, THEN DRIVE GPIO
    // ========================================================================
    // PC 0x0001003C | WORD 0x00300313 | li t1, 0x3
    // -> Load operand 3 for the visible CPU arithmetic demo.
    flash.mem[80] = 8'h13; // byte 0 of instruction @ PC 0x0001003C
    flash.mem[81] = 8'h03;
    flash.mem[82] = 8'h30;
    flash.mem[83] = 8'h00;
    // PC 0x00010040 | WORD 0x00400393 | li t2, 0x4
    // -> Load operand 4 for the visible CPU arithmetic demo.
    flash.mem[84] = 8'h93; // byte 0 of instruction @ PC 0x00010040
    flash.mem[85] = 8'h03;
    flash.mem[86] = 8'h40;
    flash.mem[87] = 8'h00;
    // PC 0x00010044 | WORD 0x00730E33 | add t3, t1, t2
    // -> Compute 3 + 4 = 7 in t3.
    flash.mem[88] = 8'h33; // byte 0 of instruction @ PC 0x00010044
    flash.mem[89] = 8'h0e;
    flash.mem[90] = 8'h73;
    flash.mem[91] = 8'h00;
    // PC 0x00010048 | WORD 0x100012B7 | lui t0, 0x10001
    // -> Set t0 = GPIO base 0x10001000.
    flash.mem[92] = 8'hb7; // byte 0 of instruction @ PC 0x00010048
    flash.mem[93] = 8'h12;
    flash.mem[94] = 8'h00;
    flash.mem[95] = 8'h10;
    // PC 0x0001004C | WORD 0x01C2A023 | sw t3, 0x0(t0)
    // -> Write arithmetic result 7 to GPIO_OUT.
    flash.mem[96] = 8'h23; // byte 0 of instruction @ PC 0x0001004C
    flash.mem[97] = 8'ha0;
    flash.mem[98] = 8'hc2;
    flash.mem[99] = 8'h01;
    // PC 0x00010050 | WORD 0x0FF00313 | li t1, 0xff
    // -> Load GPIO output-enable mask 0x000000FF.
    flash.mem[100] = 8'h13; // byte 0 of instruction @ PC 0x00010050
    flash.mem[101] = 8'h03;
    flash.mem[102] = 8'hf0;
    flash.mem[103] = 8'h0f;
    // PC 0x00010054 | WORD 0x0062A223 | sw t1, 0x4(t0)
    // -> Configure GPIO[7:0] as outputs and GPIO[31:8] as inputs.
    flash.mem[104] = 8'h23; // byte 0 of instruction @ PC 0x00010054
    flash.mem[105] = 8'ha2;
    flash.mem[106] = 8'h62;
    flash.mem[107] = 8'h00;
    // PC 0x00010058 | WORD 0xD3A00337 | lui t1, 0xd3a00
    // -> Start constructing PHASE_BOOT = 0xD3A00001.
    flash.mem[108] = 8'h37; // byte 0 of instruction @ PC 0x00010058
    flash.mem[109] = 8'h03;
    flash.mem[110] = 8'ha0;
    flash.mem[111] = 8'hd3;
    // PC 0x0001005C | WORD 0x00130313 | addi t1, t1, 0x1
    // -> Complete PHASE_BOOT marker.
    flash.mem[112] = 8'h13; // byte 0 of instruction @ PC 0x0001005C
    flash.mem[113] = 8'h03;
    flash.mem[114] = 8'h13;
    flash.mem[115] = 8'h00;
    // PC 0x00010060 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write PHASE_BOOT marker to the GPIO/debug register at +0x0C.
    flash.mem[116] = 8'h23; // byte 0 of instruction @ PC 0x00010060
    flash.mem[117] = 8'ha6;
    flash.mem[118] = 8'h62;
    flash.mem[119] = 8'h00;
    // PC 0x00010064 | WORD 0xFFF00313 | li t1, -0x1
    // -> Load all-ones mask for GPIO interrupt configuration.
    flash.mem[120] = 8'h13; // byte 0 of instruction @ PC 0x00010064
    flash.mem[121] = 8'h03;
    flash.mem[122] = 8'hf0;
    flash.mem[123] = 8'hff;
    // PC 0x00010068 | WORD 0x0062AA23 | sw t1, 0x14(t0)
    // -> Configure GPIO interrupt mask/register at +0x14.
    flash.mem[124] = 8'h23; // byte 0 of instruction @ PC 0x00010068
    flash.mem[125] = 8'haa;
    flash.mem[126] = 8'h62;
    flash.mem[127] = 8'h00;
    // PC 0x0001006C | WORD 0x80000337 | lui t1, 0x80000
    // -> Load bit31 mask; the TB later toggles GPIO31.
    flash.mem[128] = 8'h37; // byte 0 of instruction @ PC 0x0001006C
    flash.mem[129] = 8'h03;
    flash.mem[130] = 8'h00;
    flash.mem[131] = 8'h80;
    // PC 0x00010070 | WORD 0x0062A823 | sw t1, 0x10(t0)
    // -> Configure GPIO interrupt edge/polarity register at +0x10.
    flash.mem[132] = 8'h23; // byte 0 of instruction @ PC 0x00010070
    flash.mem[133] = 8'ha8;
    flash.mem[134] = 8'h62;
    flash.mem[135] = 8'h00;
    // PC 0x00010074 | WORD 0x0062AC23 | sw t1, 0x18(t0)
    // -> Configure second GPIO interrupt control register at +0x18.
    flash.mem[136] = 8'h23; // byte 0 of instruction @ PC 0x00010074
    flash.mem[137] = 8'hac;
    flash.mem[138] = 8'h62;
    flash.mem[139] = 8'h00;
    // PC 0x00010078 | WORD 0x0002AE23 | sw zero, 0x1c(t0)
    // -> Clear GPIO interrupt status/pending register at +0x1C.
    flash.mem[140] = 8'h23; // byte 0 of instruction @ PC 0x00010078
    flash.mem[141] = 8'hae;
    flash.mem[142] = 8'h02;
    flash.mem[143] = 8'h00;

    // ========================================================================
    // SECTION: PLIC PRIORITY / ENABLE / THRESHOLD PROGRAMMING
    // ========================================================================
    // PC 0x0001007C | WORD 0x100062B7 | lui t0, 0x10006
    // -> Set t0 = PLIC priority base 0x10006000 (source 0 reserved at +0x0).
    flash.mem[144] = 8'hb7; // byte 0 of instruction @ PC 0x0001007C
    flash.mem[145] = 8'h62;
    flash.mem[146] = 8'h00;
    flash.mem[147] = 8'h10;
    // PC 0x00010080 | WORD 0x00500313 | li t1, 0x5
    // -> GPIO source ID1 priority = 5 (highest).
    flash.mem[148] = 8'h13; // byte 0 of instruction @ PC 0x00010080
    flash.mem[149] = 8'h03;
    flash.mem[150] = 8'h50;
    flash.mem[151] = 8'h00;
    // PC 0x00010084 | WORD 0x0062A223 | sw t1, 0x4(t0)
    // -> Write GPIO source ID1 priority = 5 at PRIORITY1 (+0x4).
    flash.mem[152] = 8'h23; // byte 0 of instruction @ PC 0x00010084
    flash.mem[153] = 8'ha2;
    flash.mem[154] = 8'h62;
    flash.mem[155] = 8'h00;
    // PC 0x00010088 | WORD 0x00400313 | li t1, 0x4
    // -> Load priority 4 for general timer source ID2.
    flash.mem[156] = 8'h13; // byte 0 of instruction @ PC 0x00010088
    flash.mem[157] = 8'h03;
    flash.mem[158] = 8'h40;
    flash.mem[159] = 8'h00;
    // PC 0x0001008C | WORD 0x0062A423 | sw t1, 0x8(t0)
    // -> Write general timer source ID2 priority = 4 at PRIORITY2 (+0x8).
    flash.mem[160] = 8'h23; // byte 0 of instruction @ PC 0x0001008C
    flash.mem[161] = 8'ha4;
    flash.mem[162] = 8'h62;
    flash.mem[163] = 8'h00;
    // PC 0x00010090 | WORD 0x00300313 | li t1, 0x3
    // -> Load priority 3 for UART0 source ID3.
    flash.mem[164] = 8'h13; // byte 0 of instruction @ PC 0x00010090
    flash.mem[165] = 8'h03;
    flash.mem[166] = 8'h30;
    flash.mem[167] = 8'h00;
    // PC 0x00010094 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write UART0 source ID3 priority = 3 at PRIORITY3 (+0xC).
    flash.mem[168] = 8'h23; // byte 0 of instruction @ PC 0x00010094
    flash.mem[169] = 8'ha6;
    flash.mem[170] = 8'h62;
    flash.mem[171] = 8'h00;
    // PC 0x00010098 | WORD 0x00200313 | li t1, 0x2
    // -> Load priority 2 for UART1 source ID4.
    flash.mem[172] = 8'h13; // byte 0 of instruction @ PC 0x00010098
    flash.mem[173] = 8'h03;
    flash.mem[174] = 8'h20;
    flash.mem[175] = 8'h00;
    // PC 0x0001009C | WORD 0x0062A823 | sw t1, 0x10(t0)
    // -> Write UART1 source ID4 priority = 2 at PRIORITY4 (+0x10).
    flash.mem[176] = 8'h23; // byte 0 of instruction @ PC 0x0001009C
    flash.mem[177] = 8'ha8;
    flash.mem[178] = 8'h62;
    flash.mem[179] = 8'h00;
    // PC 0x000100A0 | WORD 0x00100313 | li t1, 0x1
    // -> Load priority 1 for SPI source ID5.
    flash.mem[180] = 8'h13; // byte 0 of instruction @ PC 0x000100A0
    flash.mem[181] = 8'h03;
    flash.mem[182] = 8'h10;
    flash.mem[183] = 8'h00;
    // PC 0x000100A4 | WORD 0x0062AA23 | sw t1, 0x14(t0)
    // -> Write SPI source ID5 priority = 1 at PRIORITY5 (+0x14).
    flash.mem[184] = 8'h23; // byte 0 of instruction @ PC 0x000100A4
    flash.mem[185] = 8'haa;
    flash.mem[186] = 8'h62;
    flash.mem[187] = 8'h00;
    // PC 0x000100A8 | WORD 0x100082B7 | lui t0, 0x10008
    // -> Set t0 = PLIC enable base 0x10008000.
    flash.mem[188] = 8'hb7; // byte 0 of instruction @ PC 0x000100A8
    flash.mem[189] = 8'h82;
    flash.mem[190] = 8'h00;
    flash.mem[191] = 8'h10;
    // PC 0x000100AC | WORD 0x03E00313 | li t1, 0x3e
    // -> Load source-enable mask 0x3E (IDs 1..5).
    flash.mem[192] = 8'h13; // byte 0 of instruction @ PC 0x000100AC
    flash.mem[193] = 8'h03;
    flash.mem[194] = 8'he0;
    flash.mem[195] = 8'h03;
    // PC 0x000100B0 | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Enable all five PLIC peripheral interrupt sources.
    flash.mem[196] = 8'h23; // byte 0 of instruction @ PC 0x000100B0
    flash.mem[197] = 8'ha0;
    flash.mem[198] = 8'h62;
    flash.mem[199] = 8'h00;
    // PC 0x000100B4 | WORD 0x102062B7 | lui t0, 0x10206
    // -> Set t0 = PLIC context-0 threshold base 0x10206000.
    flash.mem[200] = 8'hb7; // byte 0 of instruction @ PC 0x000100B4
    flash.mem[201] = 8'h62;
    flash.mem[202] = 8'h20;
    flash.mem[203] = 8'h10;
    // PC 0x000100B8 | WORD 0x0002A023 | sw zero, 0x0(t0)
    // -> Set PLIC threshold to 0 so every enabled priority above 0 can interrupt.
    flash.mem[204] = 8'h23; // byte 0 of instruction @ PC 0x000100B8
    flash.mem[205] = 8'ha0;
    flash.mem[206] = 8'h02;
    flash.mem[207] = 8'h00;

    // ========================================================================
    // SECTION: UART0 CONFIGURATION AND TRANSMIT 'A'
    // ========================================================================
    // PC 0x000100BC | WORD 0x100032B7 | lui t0, 0x10003
    // -> Set t0 = UART0 base 0x10003000.
    flash.mem[208] = 8'hb7; // byte 0 of instruction @ PC 0x000100BC
    flash.mem[209] = 8'h32;
    flash.mem[210] = 8'h00;
    flash.mem[211] = 8'h10;
    // PC 0x000100C0 | WORD 0x08300313 | li t1, 0x83
    // -> UART0 LCR = 0x83: DLAB=1, 8-bit format.
    flash.mem[212] = 8'h13; // byte 0 of instruction @ PC 0x000100C0
    flash.mem[213] = 8'h03;
    flash.mem[214] = 8'h30;
    flash.mem[215] = 8'h08;
    // PC 0x000100C4 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write UART0 LCR.
    flash.mem[216] = 8'h23; // byte 0 of instruction @ PC 0x000100C4
    flash.mem[217] = 8'ha6;
    flash.mem[218] = 8'h62;
    flash.mem[219] = 8'h00;
    // PC 0x000100C8 | WORD 0x00100313 | li t1, 0x1
    // -> Prepare UART0 divisor LSB = 1.
    flash.mem[220] = 8'h13; // byte 0 of instruction @ PC 0x000100C8
    flash.mem[221] = 8'h03;
    flash.mem[222] = 8'h10;
    flash.mem[223] = 8'h00;
    // PC 0x000100CC | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Write UART0 DLL = 1.
    flash.mem[224] = 8'h23; // byte 0 of instruction @ PC 0x000100CC
    flash.mem[225] = 8'ha0;
    flash.mem[226] = 8'h62;
    flash.mem[227] = 8'h00;
    // PC 0x000100D0 | WORD 0x0002A223 | sw zero, 0x4(t0)
    // -> Write UART0 DLM = 0, giving divisor 1.
    flash.mem[228] = 8'h23; // byte 0 of instruction @ PC 0x000100D0
    flash.mem[229] = 8'ha2;
    flash.mem[230] = 8'h02;
    flash.mem[231] = 8'h00;
    // PC 0x000100D4 | WORD 0x00300313 | li t1, 0x3
    // -> UART0 LCR = 0x03: close DLAB, 8N1 normal mode.
    flash.mem[232] = 8'h13; // byte 0 of instruction @ PC 0x000100D4
    flash.mem[233] = 8'h03;
    flash.mem[234] = 8'h30;
    flash.mem[235] = 8'h00;
    // PC 0x000100D8 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write UART0 LCR = 0x03.
    flash.mem[236] = 8'h23; // byte 0 of instruction @ PC 0x000100D8
    flash.mem[237] = 8'ha6;
    flash.mem[238] = 8'h62;
    flash.mem[239] = 8'h00;
    // PC 0x000100DC | WORD 0x00700313 | li t1, 0x7
    // -> UART0 FCR = 0x07: enable/reset FIFOs.
    flash.mem[240] = 8'h13; // byte 0 of instruction @ PC 0x000100DC
    flash.mem[241] = 8'h03;
    flash.mem[242] = 8'h70;
    flash.mem[243] = 8'h00;
    // PC 0x000100E0 | WORD 0x0062A423 | sw t1, 0x8(t0)
    // -> Write UART0 FIFO control.
    flash.mem[244] = 8'h23; // byte 0 of instruction @ PC 0x000100E0
    flash.mem[245] = 8'ha4;
    flash.mem[246] = 8'h62;
    flash.mem[247] = 8'h00;
    // PC 0x000100E4 | WORD 0x04100313 | li t1, 0x41
    // -> Load ASCII 'A' = 0x41.
    flash.mem[248] = 8'h13; // byte 0 of instruction @ PC 0x000100E4
    flash.mem[249] = 8'h03;
    flash.mem[250] = 8'h10;
    flash.mem[251] = 8'h04;
    // PC 0x000100E8 | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Write 'A' to UART0 THR, starting UART0 transmission.
    flash.mem[252] = 8'h23; // byte 0 of instruction @ PC 0x000100E8
    flash.mem[253] = 8'ha0;
    flash.mem[254] = 8'h62;
    flash.mem[255] = 8'h00;
    // PC 0x000100EC | WORD 0x00200313 | li t1, 0x2
    // -> UART0 IER = 0x02, enabling the intended UART0 interrupt source.
    flash.mem[256] = 8'h13; // byte 0 of instruction @ PC 0x000100EC
    flash.mem[257] = 8'h03;
    flash.mem[258] = 8'h20;
    flash.mem[259] = 8'h00;
    // PC 0x000100F0 | WORD 0x0062A223 | sw t1, 0x4(t0)
    // -> Write UART0 interrupt enable register.
    flash.mem[260] = 8'h23; // byte 0 of instruction @ PC 0x000100F0
    flash.mem[261] = 8'ha2;
    flash.mem[262] = 8'h62;
    flash.mem[263] = 8'h00;

    // ========================================================================
    // SECTION: UART1 CONFIGURATION AND TRANSMIT 'B'
    // ========================================================================
    // PC 0x000100F4 | WORD 0x100042B7 | lui t0, 0x10004
    // -> Set t0 = UART1 base 0x10004000.
    flash.mem[264] = 8'hb7; // byte 0 of instruction @ PC 0x000100F4
    flash.mem[265] = 8'h42;
    flash.mem[266] = 8'h00;
    flash.mem[267] = 8'h10;
    // PC 0x000100F8 | WORD 0x08300313 | li t1, 0x83
    // -> UART1 LCR = 0x83: DLAB=1, 8-bit format.
    flash.mem[268] = 8'h13; // byte 0 of instruction @ PC 0x000100F8
    flash.mem[269] = 8'h03;
    flash.mem[270] = 8'h30;
    flash.mem[271] = 8'h08;
    // PC 0x000100FC | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write UART1 LCR.
    flash.mem[272] = 8'h23; // byte 0 of instruction @ PC 0x000100FC
    flash.mem[273] = 8'ha6;
    flash.mem[274] = 8'h62;
    flash.mem[275] = 8'h00;
    // PC 0x00010100 | WORD 0x00100313 | li t1, 0x1
    // -> Prepare UART1 divisor LSB = 1.
    flash.mem[276] = 8'h13; // byte 0 of instruction @ PC 0x00010100
    flash.mem[277] = 8'h03;
    flash.mem[278] = 8'h10;
    flash.mem[279] = 8'h00;
    // PC 0x00010104 | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Write UART1 DLL = 1.
    flash.mem[280] = 8'h23; // byte 0 of instruction @ PC 0x00010104
    flash.mem[281] = 8'ha0;
    flash.mem[282] = 8'h62;
    flash.mem[283] = 8'h00;
    // PC 0x00010108 | WORD 0x0002A223 | sw zero, 0x4(t0)
    // -> Write UART1 DLM = 0.
    flash.mem[284] = 8'h23; // byte 0 of instruction @ PC 0x00010108
    flash.mem[285] = 8'ha2;
    flash.mem[286] = 8'h02;
    flash.mem[287] = 8'h00;
    // PC 0x0001010C | WORD 0x00300313 | li t1, 0x3
    // -> UART1 LCR = 0x03: normal 8N1 mode.
    flash.mem[288] = 8'h13; // byte 0 of instruction @ PC 0x0001010C
    flash.mem[289] = 8'h03;
    flash.mem[290] = 8'h30;
    flash.mem[291] = 8'h00;
    // PC 0x00010110 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write UART1 LCR.
    flash.mem[292] = 8'h23; // byte 0 of instruction @ PC 0x00010110
    flash.mem[293] = 8'ha6;
    flash.mem[294] = 8'h62;
    flash.mem[295] = 8'h00;
    // PC 0x00010114 | WORD 0x00700313 | li t1, 0x7
    // -> UART1 FIFO control = 0x07.
    flash.mem[296] = 8'h13; // byte 0 of instruction @ PC 0x00010114
    flash.mem[297] = 8'h03;
    flash.mem[298] = 8'h70;
    flash.mem[299] = 8'h00;
    // PC 0x00010118 | WORD 0x0062A423 | sw t1, 0x8(t0)
    // -> Write UART1 FIFO control.
    flash.mem[300] = 8'h23; // byte 0 of instruction @ PC 0x00010118
    flash.mem[301] = 8'ha4;
    flash.mem[302] = 8'h62;
    flash.mem[303] = 8'h00;
    // PC 0x0001011C | WORD 0x04200313 | li t1, 0x42
    // -> Load ASCII 'B' = 0x42.
    flash.mem[304] = 8'h13; // byte 0 of instruction @ PC 0x0001011C
    flash.mem[305] = 8'h03;
    flash.mem[306] = 8'h20;
    flash.mem[307] = 8'h04;
    // PC 0x00010120 | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Write 'B' to UART1 THR, starting UART1 transmission.
    flash.mem[308] = 8'h23; // byte 0 of instruction @ PC 0x00010120
    flash.mem[309] = 8'ha0;
    flash.mem[310] = 8'h62;
    flash.mem[311] = 8'h00;
    // PC 0x00010124 | WORD 0x00200313 | li t1, 0x2
    // -> UART1 IER = 0x02, enabling the intended UART1 interrupt source.
    flash.mem[312] = 8'h13; // byte 0 of instruction @ PC 0x00010124
    flash.mem[313] = 8'h03;
    flash.mem[314] = 8'h20;
    flash.mem[315] = 8'h00;
    // PC 0x00010128 | WORD 0x0062A223 | sw t1, 0x4(t0)
    // -> Write UART1 interrupt enable register.
    flash.mem[316] = 8'h23; // byte 0 of instruction @ PC 0x00010128
    flash.mem[317] = 8'ha2;
    flash.mem[318] = 8'h62;
    flash.mem[319] = 8'h00;

    // ========================================================================
    // SECTION: RUNTIME SPI TRANSFER: TX 0xA5
    // ========================================================================
    // PC 0x0001012C | WORD 0x100022B7 | lui t0, 0x10002
    // -> Set t0 = runtime SPI base 0x10002000.
    flash.mem[320] = 8'hb7; // byte 0 of instruction @ PC 0x0001012C
    flash.mem[321] = 8'h22;
    flash.mem[322] = 8'h00;
    flash.mem[323] = 8'h10;
    // PC 0x00010130 | WORD 0x00200313 | li t1, 0x2
    // -> Load SPI control value 0x2.
    flash.mem[324] = 8'h13; // byte 0 of instruction @ PC 0x00010130
    flash.mem[325] = 8'h03;
    flash.mem[326] = 8'h20;
    flash.mem[327] = 8'h00;
    // PC 0x00010134 | WORD 0x0062A823 | sw t1, 0x10(t0)
    // -> Program SPI control/clock register at +0x10.
    flash.mem[328] = 8'h23; // byte 0 of instruction @ PC 0x00010134
    flash.mem[329] = 8'ha8;
    flash.mem[330] = 8'h62;
    flash.mem[331] = 8'h00;
    // PC 0x00010138 | WORD 0x0A500313 | li t1, 0xa5
    // -> Load SPI TX byte 0xA5.
    flash.mem[332] = 8'h13; // byte 0 of instruction @ PC 0x00010138
    flash.mem[333] = 8'h03;
    flash.mem[334] = 8'h50;
    flash.mem[335] = 8'h0a;
    // PC 0x0001013C | WORD 0x0062A423 | sw t1, 0x8(t0)
    // -> Write 0xA5 into SPI TX register at +0x08.
    flash.mem[336] = 8'h23; // byte 0 of instruction @ PC 0x0001013C
    flash.mem[337] = 8'ha4;
    flash.mem[338] = 8'h62;
    flash.mem[339] = 8'h00;
    // PC 0x00010140 | WORD 0x00100313 | li t1, 0x1
    // -> Load SPI START bit/value.
    flash.mem[340] = 8'h13; // byte 0 of instruction @ PC 0x00010140
    flash.mem[341] = 8'h03;
    flash.mem[342] = 8'h10;
    flash.mem[343] = 8'h00;
    // PC 0x00010144 | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Write START to SPI control at +0x00, beginning the runtime SPI transfer.
    flash.mem[344] = 8'h23; // byte 0 of instruction @ PC 0x00010144
    flash.mem[345] = 8'ha0;
    flash.mem[346] = 8'h62;
    flash.mem[347] = 8'h00;

    // ========================================================================
    // SECTION: GENERAL APB TIMER SETUP
    // ========================================================================
    // PC 0x00010148 | WORD 0x100002B7 | lui t0, 0x10000
    // -> Set t0 = general APB timer base 0x10000000.
    flash.mem[348] = 8'hb7; // byte 0 of instruction @ PC 0x00010148
    flash.mem[349] = 8'h02;
    flash.mem[350] = 8'h00;
    flash.mem[351] = 8'h10;
    // PC 0x0001014C | WORD 0x0002A223 | sw zero, 0x4(t0)
    // -> Clear/program timer register at +0x04 before starting.
    flash.mem[352] = 8'h23; // byte 0 of instruction @ PC 0x0001014C
    flash.mem[353] = 8'ha2;
    flash.mem[354] = 8'h02;
    flash.mem[355] = 8'h00;
    // PC 0x00010150 | WORD 0x03200313 | li t1, 0x32
    // -> Load timer compare/count value 0x32.
    flash.mem[356] = 8'h13; // byte 0 of instruction @ PC 0x00010150
    flash.mem[357] = 8'h03;
    flash.mem[358] = 8'h20;
    flash.mem[359] = 8'h03;
    // PC 0x00010154 | WORD 0x0062A423 | sw t1, 0x8(t0)
    // -> Program timer compare/count at +0x08.
    flash.mem[360] = 8'h23; // byte 0 of instruction @ PC 0x00010154
    flash.mem[361] = 8'ha4;
    flash.mem[362] = 8'h62;
    flash.mem[363] = 8'h00;
    // PC 0x00010158 | WORD 0x00300313 | li t1, 0x3
    // -> Load timer control value 0x3.
    flash.mem[364] = 8'h13; // byte 0 of instruction @ PC 0x00010158
    flash.mem[365] = 8'h03;
    flash.mem[366] = 8'h30;
    flash.mem[367] = 8'h00;
    // PC 0x0001015C | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Start/enable the general timer and its interrupt.
    flash.mem[368] = 8'h23; // byte 0 of instruction @ PC 0x0001015C
    flash.mem[369] = 8'ha0;
    flash.mem[370] = 8'h62;
    flash.mem[371] = 8'h00;

    // ========================================================================
    // SECTION: CLINT SOFTWARE + MACHINE-TIMER INTERRUPT SETUP
    // ========================================================================
    // PC 0x00010160 | WORD 0x100052B7 | lui t0, 0x10005
    // -> Set t0 = CLINT base 0x10005000.
    flash.mem[372] = 8'hb7; // byte 0 of instruction @ PC 0x00010160
    flash.mem[373] = 8'h52;
    flash.mem[374] = 8'h00;
    flash.mem[375] = 8'h10;
    // PC 0x00010164 | WORD 0x0002A823 | sw zero, 0x10(t0)
    // -> Clear low word of CLINT MTIME counter (+0x10).
    flash.mem[376] = 8'h23; // byte 0 of instruction @ PC 0x00010164
    flash.mem[377] = 8'ha8;
    flash.mem[378] = 8'h02;
    flash.mem[379] = 8'h00;
    // PC 0x00010168 | WORD 0x0002AA23 | sw zero, 0x14(t0)
    // -> Clear high word of CLINT MTIME counter (+0x14).
    flash.mem[380] = 8'h23; // byte 0 of instruction @ PC 0x00010168
    flash.mem[381] = 8'haa;
    flash.mem[382] = 8'h02;
    flash.mem[383] = 8'h00;
    // PC 0x0001016C | WORD 0x00100313 | li t1, 0x1
    // -> Load 1 for MSIP.
    flash.mem[384] = 8'h13; // byte 0 of instruction @ PC 0x0001016C
    flash.mem[385] = 8'h03;
    flash.mem[386] = 8'h10;
    flash.mem[387] = 8'h00;
    // PC 0x00010170 | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Set CLINT MSIP = 1, creating a machine software interrupt request.
    flash.mem[388] = 8'h23; // byte 0 of instruction @ PC 0x00010170
    flash.mem[389] = 8'ha0;
    flash.mem[390] = 8'h62;
    flash.mem[391] = 8'h00;
    // PC 0x00010174 | WORD 0x0002A423 | sw zero, 0x8(t0)
    // -> Set CLINT MTIMECMP low word to 0 (+0x08).
    flash.mem[392] = 8'h23; // byte 0 of instruction @ PC 0x00010174
    flash.mem[393] = 8'ha4;
    flash.mem[394] = 8'h02;
    flash.mem[395] = 8'h00;
    // PC 0x00010178 | WORD 0x0002A623 | sw zero, 0xc(t0)
    // -> Set CLINT MTIMECMP high word to 0 (+0x0C), making MTIP pending once MTIME >= 0.
    flash.mem[396] = 8'h23; // byte 0 of instruction @ PC 0x00010178
    flash.mem[397] = 8'ha6;
    flash.mem[398] = 8'h02;
    flash.mem[399] = 8'h00;

    // ========================================================================
    // SECTION: ENABLE MACHINE INTERRUPT CLASSES IN mie
    // ========================================================================
    // PC 0x0001017C | WORD 0x00001337 | lui t1, 0x1
    // -> Start constructing mie mask 0x00000888.
    flash.mem[400] = 8'h37; // byte 0 of instruction @ PC 0x0001017C
    flash.mem[401] = 8'h13;
    flash.mem[402] = 8'h00;
    flash.mem[403] = 8'h00;
    // PC 0x00010180 | WORD 0x88830313 | addi t1, t1, -0x778
    // -> Complete 0x888 = MSIE(bit3)+MTIE(bit7)+MEIE(bit11).
    flash.mem[404] = 8'h13; // byte 0 of instruction @ PC 0x00010180
    flash.mem[405] = 8'h03;
    flash.mem[406] = 8'h83;
    flash.mem[407] = 8'h88;
    // PC 0x00010184 | WORD 0x30431073 | csrw mie, t1
    // -> Enable machine software, timer, and external interrupt classes in mie.
    flash.mem[408] = 8'h73; // byte 0 of instruction @ PC 0x00010184
    flash.mem[409] = 8'h10;
    flash.mem[410] = 8'h43;
    flash.mem[411] = 8'h30;

    // ========================================================================
    // SECTION: PARALLEL PHASE: ARM TB GPIO EDGE AND WAIT FOR ALL PLIC SOURCES
    // ========================================================================
    // PC 0x00010188 | WORD 0x100012B7 | lui t0, 0x10001
    // -> Set t0 = GPIO/debug base.
    flash.mem[412] = 8'hb7; // byte 0 of instruction @ PC 0x00010188
    flash.mem[413] = 8'h12;
    flash.mem[414] = 8'h00;
    flash.mem[415] = 8'h10;
    // PC 0x0001018C | WORD 0xD3A00337 | lui t1, 0xd3a00
    // -> Start constructing PHASE_PARALLEL = 0xD3A00002.
    flash.mem[416] = 8'h37; // byte 0 of instruction @ PC 0x0001018C
    flash.mem[417] = 8'h03;
    flash.mem[418] = 8'ha0;
    flash.mem[419] = 8'hd3;
    // PC 0x00010190 | WORD 0x00230313 | addi t1, t1, 0x2
    // -> Complete PHASE_PARALLEL marker.
    flash.mem[420] = 8'h13; // byte 0 of instruction @ PC 0x00010190
    flash.mem[421] = 8'h03;
    flash.mem[422] = 8'h23;
    flash.mem[423] = 8'h00;
    // PC 0x00010194 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Publish PHASE_PARALLEL so the TB injects the GPIO31 edge.
    flash.mem[424] = 8'h23; // byte 0 of instruction @ PC 0x00010194
    flash.mem[425] = 8'ha6;
    flash.mem[426] = 8'h62;
    flash.mem[427] = 8'h00;
    // PC 0x00010198 | WORD 0x100072B7 | lui t0, 0x10007
    // -> Set t0 = PLIC pending-register base 0x10007000.
    flash.mem[428] = 8'hb7; // byte 0 of instruction @ PC 0x00010198
    flash.mem[429] = 8'h72;
    flash.mem[430] = 8'h00;
    flash.mem[431] = 8'h10;
    // PC 0x0001019C | WORD 0x03E00393 | li t2, 0x3e
    // -> Expected PLIC pending mask = 0x3E (all five sources).
    flash.mem[432] = 8'h93; // byte 0 of instruction @ PC 0x0001019C
    flash.mem[433] = 8'h03;
    flash.mem[434] = 8'he0;
    flash.mem[435] = 8'h03;
    // PC 0x000101A0 | WORD 0x0000CEB7 | lui t4, 0xc
    // -> Start timeout counter used while waiting for simultaneous pending sources.
    flash.mem[436] = 8'hb7; // byte 0 of instruction @ PC 0x000101A0
    flash.mem[437] = 8'hce;
    flash.mem[438] = 8'h00;
    flash.mem[439] = 8'h00;
    // PC 0x000101A4 | WORD 0x350E8E93 | addi t4, t4, 0x350
    // -> Complete timeout counter.
    flash.mem[440] = 8'h93; // byte 0 of instruction @ PC 0x000101A4
    flash.mem[441] = 8'h8e;
    flash.mem[442] = 8'h0e;
    flash.mem[443] = 8'h35;
    // PC 0x000101A8 | WORD 0x0002A303 | lw t1, 0x0(t0)
    // -> Read PLIC pending register.
    flash.mem[444] = 8'h03; // byte 0 of instruction @ PC 0x000101A8
    flash.mem[445] = 8'ha3;
    flash.mem[446] = 8'h02;
    flash.mem[447] = 8'h00;
    // PC 0x000101AC | WORD 0x03E37313 | andi t1, t1, 0x3e
    // -> Keep only source bits 1..5.
    flash.mem[448] = 8'h13; // byte 0 of instruction @ PC 0x000101AC
    flash.mem[449] = 8'h73;
    flash.mem[450] = 8'he3;
    flash.mem[451] = 8'h03;
    // PC 0x000101B0 | WORD 0x00730C63 | beq t1, t2, 0x101c8 <_start+0x1c8>
    // -> If all five sources are pending, continue to the demo's pending phase.
    flash.mem[452] = 8'h63; // byte 0 of instruction @ PC 0x000101B0
    flash.mem[453] = 8'h0c;
    flash.mem[454] = 8'h73;
    flash.mem[455] = 8'h00;
    // PC 0x000101B4 | WORD 0xFFFE8E93 | addi t4, t4, -0x1
    // -> Decrement pending-wait timeout.
    flash.mem[456] = 8'h93; // byte 0 of instruction @ PC 0x000101B4
    flash.mem[457] = 8'h8e;
    flash.mem[458] = 8'hfe;
    flash.mem[459] = 8'hff;
    // PC 0x000101B8 | WORD 0xFE0E98E3 | bnez t4, 0x101a8 <_start+0x1a8>
    // -> Loop while waiting for all five PLIC sources.
    flash.mem[460] = 8'he3; // byte 0 of instruction @ PC 0x000101B8
    flash.mem[461] = 8'h98;
    flash.mem[462] = 8'h0e;
    flash.mem[463] = 8'hfe;
    // PC 0x000101BC | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Construct firmware error signature D3A0E001 if pending overlap never appears.
    flash.mem[464] = 8'h37; // byte 0 of instruction @ PC 0x000101BC
    flash.mem[465] = 8'he3;
    flash.mem[466] = 8'ha0;
    flash.mem[467] = 8'hd3;
    // PC 0x000101C0 | WORD 0x00130313 | addi t1, t1, 0x1
    // -> Complete error code 1.
    flash.mem[468] = 8'h13; // byte 0 of instruction @ PC 0x000101C0
    flash.mem[469] = 8'h03;
    flash.mem[470] = 8'h13;
    flash.mem[471] = 8'h00;
    // PC 0x000101C4 | WORD 0x1EC0006F | j 0x103b0 <_start+0x3b0>
    // -> Jump to common failure-signature writer.
    flash.mem[472] = 8'h6f; // byte 0 of instruction @ PC 0x000101C4
    flash.mem[473] = 8'h00;
    flash.mem[474] = 8'hc0;
    flash.mem[475] = 8'h1e;

    // ========================================================================
    // SECTION: CAPTURE GPIO INPUT, PUBLISH PENDING MARKER, ENABLE GLOBAL MIE
    // ========================================================================
    // PC 0x000101C8 | WORD 0x100012B7 | lui t0, 0x10001
    // -> Set t0 = GPIO base.
    flash.mem[476] = 8'hb7; // byte 0 of instruction @ PC 0x000101C8
    flash.mem[477] = 8'h12;
    flash.mem[478] = 8'h00;
    flash.mem[479] = 8'h10;
    // PC 0x000101CC | WORD 0x0082A303 | lw t1, 0x8(t0)
    // -> Read common bidirectional GPIO input value from GPIO_IN.
    flash.mem[480] = 8'h03; // byte 0 of instruction @ PC 0x000101CC
    flash.mem[481] = 8'ha3;
    flash.mem[482] = 8'h82;
    flash.mem[483] = 8'h00;
    // PC 0x000101D0 | WORD 0x000203B7 | lui t2, 0x20
    // -> Set t2 = data SRAM base 0x00020000.
    flash.mem[484] = 8'hb7; // byte 0 of instruction @ PC 0x000101D0
    flash.mem[485] = 8'h03;
    flash.mem[486] = 8'h02;
    flash.mem[487] = 8'h00;
    // PC 0x000101D4 | WORD 0x0063A823 | sw t1, 0x10(t2)
    // -> Store captured GPIO input at scratch offset 0x10 for later checking.
    flash.mem[488] = 8'h23; // byte 0 of instruction @ PC 0x000101D4
    flash.mem[489] = 8'ha8;
    flash.mem[490] = 8'h63;
    flash.mem[491] = 8'h00;
    // PC 0x000101D8 | WORD 0xD3A00337 | lui t1, 0xd3a00
    // -> Start PHASE_PENDING = 0xD3A00003.
    flash.mem[492] = 8'h37; // byte 0 of instruction @ PC 0x000101D8
    flash.mem[493] = 8'h03;
    flash.mem[494] = 8'ha0;
    flash.mem[495] = 8'hd3;
    // PC 0x000101DC | WORD 0x00330313 | addi t1, t1, 0x3
    // -> Complete PHASE_PENDING.
    flash.mem[496] = 8'h13; // byte 0 of instruction @ PC 0x000101DC
    flash.mem[497] = 8'h03;
    flash.mem[498] = 8'h33;
    flash.mem[499] = 8'h00;
    // PC 0x000101E0 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Publish PHASE_PENDING marker while all interrupt sources are still pending.
    flash.mem[500] = 8'h23; // byte 0 of instruction @ PC 0x000101E0
    flash.mem[501] = 8'ha6;
    flash.mem[502] = 8'h62;
    flash.mem[503] = 8'h00;
    // PC 0x000101E4 | WORD 0x00800313 | li t1, 0x8
    // -> Load mstatus.MIE mask 0x8.
    flash.mem[504] = 8'h13; // byte 0 of instruction @ PC 0x000101E4
    flash.mem[505] = 8'h03;
    flash.mem[506] = 8'h80;
    flash.mem[507] = 8'h00;
    // PC 0x000101E8 | WORD 0x30032073 | csrs mstatus, t1
    // -> Set global mstatus.MIE; CPU may now accept pending machine interrupts.
    flash.mem[508] = 8'h73; // byte 0 of instruction @ PC 0x000101E8
    flash.mem[509] = 8'h20;
    flash.mem[510] = 8'h03;
    flash.mem[511] = 8'h30;

    // ========================================================================
    // SECTION: WAIT UNTIL ALL SEVEN ARCHITECTURAL INTERRUPTS ARE SERVICED
    // ========================================================================
    // PC 0x000101EC | WORD 0x000203B7 | lui t2, 0x20
    // -> Set t2 = scratch/log base.
    flash.mem[512] = 8'hb7; // byte 0 of instruction @ PC 0x000101EC
    flash.mem[513] = 8'h03;
    flash.mem[514] = 8'h02;
    flash.mem[515] = 8'h00;
    // PC 0x000101F0 | WORD 0x0000CEB7 | lui t4, 0xc
    // -> Start timeout counter while waiting for seven accepted interrupts.
    flash.mem[516] = 8'hb7; // byte 0 of instruction @ PC 0x000101F0
    flash.mem[517] = 8'hce;
    flash.mem[518] = 8'h00;
    flash.mem[519] = 8'h00;
    // PC 0x000101F4 | WORD 0x350E8E93 | addi t4, t4, 0x350
    // -> Complete timeout counter.
    flash.mem[520] = 8'h93; // byte 0 of instruction @ PC 0x000101F4
    flash.mem[521] = 8'h8e;
    flash.mem[522] = 8'h0e;
    flash.mem[523] = 8'h35;
    // PC 0x000101F8 | WORD 0x0003A303 | lw t1, 0x0(t2)
    // -> Read interrupt-count word maintained by the trap handler.
    flash.mem[524] = 8'h03; // byte 0 of instruction @ PC 0x000101F8
    flash.mem[525] = 8'ha3;
    flash.mem[526] = 8'h03;
    flash.mem[527] = 8'h00;
    // PC 0x000101FC | WORD 0x00700E13 | li t3, 0x7
    // -> Expected total interrupt count = 7.
    flash.mem[528] = 8'h13; // byte 0 of instruction @ PC 0x000101FC
    flash.mem[529] = 8'h0e;
    flash.mem[530] = 8'h70;
    flash.mem[531] = 8'h00;
    // PC 0x00010200 | WORD 0x01C30C63 | beq t1, t3, 0x10218 <_start+0x218>
    // -> When count reaches 7, all expected interrupts have been serviced.
    flash.mem[532] = 8'h63; // byte 0 of instruction @ PC 0x00010200
    flash.mem[533] = 8'h0c;
    flash.mem[534] = 8'hc3;
    flash.mem[535] = 8'h01;
    // PC 0x00010204 | WORD 0xFFFE8E93 | addi t4, t4, -0x1
    // -> Decrement interrupt-completion timeout.
    flash.mem[536] = 8'h93; // byte 0 of instruction @ PC 0x00010204
    flash.mem[537] = 8'h8e;
    flash.mem[538] = 8'hfe;
    flash.mem[539] = 8'hff;
    // PC 0x00010208 | WORD 0xFE0E98E3 | bnez t4, 0x101f8 <_start+0x1f8>
    // -> Continue waiting for seven interrupts.
    flash.mem[540] = 8'he3; // byte 0 of instruction @ PC 0x00010208
    flash.mem[541] = 8'h98;
    flash.mem[542] = 8'h0e;
    flash.mem[543] = 8'hfe;
    // PC 0x0001020C | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Construct error signature D3A0E002 if seven interrupts do not complete.
    flash.mem[544] = 8'h37; // byte 0 of instruction @ PC 0x0001020C
    flash.mem[545] = 8'he3;
    flash.mem[546] = 8'ha0;
    flash.mem[547] = 8'hd3;
    // PC 0x00010210 | WORD 0x00230313 | addi t1, t1, 0x2
    // -> Complete error code 2.
    flash.mem[548] = 8'h13; // byte 0 of instruction @ PC 0x00010210
    flash.mem[549] = 8'h03;
    flash.mem[550] = 8'h23;
    flash.mem[551] = 8'h00;
    // PC 0x00010214 | WORD 0x19C0006F | j 0x103b0 <_start+0x3b0>
    // -> Jump to common failure writer.
    flash.mem[552] = 8'h6f; // byte 0 of instruction @ PC 0x00010214
    flash.mem[553] = 8'h00;
    flash.mem[554] = 8'hc0;
    flash.mem[555] = 8'h19;

    // ========================================================================
    // SECTION: FIRMWARE SELF-CHECKS
    // ========================================================================
    // PC 0x00010218 | WORD 0x100012B7 | lui t0, 0x10001
    // -> Set GPIO/debug base.
    flash.mem[556] = 8'hb7; // byte 0 of instruction @ PC 0x00010218
    flash.mem[557] = 8'h12;
    flash.mem[558] = 8'h00;
    flash.mem[559] = 8'h10;
    // PC 0x0001021C | WORD 0xD3A00337 | lui t1, 0xd3a00
    // -> Start PHASE_IRQS_DONE = 0xD3A00004.
    flash.mem[560] = 8'h37; // byte 0 of instruction @ PC 0x0001021C
    flash.mem[561] = 8'h03;
    flash.mem[562] = 8'ha0;
    flash.mem[563] = 8'hd3;
    // PC 0x00010220 | WORD 0x00430313 | addi t1, t1, 0x4
    // -> Complete PHASE_IRQS_DONE.
    flash.mem[564] = 8'h13; // byte 0 of instruction @ PC 0x00010220
    flash.mem[565] = 8'h03;
    flash.mem[566] = 8'h43;
    flash.mem[567] = 8'h00;
    // PC 0x00010224 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Publish marker showing interrupt servicing is complete.
    flash.mem[568] = 8'h23; // byte 0 of instruction @ PC 0x00010224
    flash.mem[569] = 8'ha6;
    flash.mem[570] = 8'h62;
    flash.mem[571] = 8'h00;
    // PC 0x00010228 | WORD 0x000202B7 | lui t0, 0x20
    // -> Set t0 = scratch/log base to verify recorded interrupt causes.
    flash.mem[572] = 8'hb7; // byte 0 of instruction @ PC 0x00010228
    flash.mem[573] = 8'h02;
    flash.mem[574] = 8'h02;
    flash.mem[575] = 8'h00;
    // PC 0x0001022C | WORD 0x80000337 | lui t1, 0x80000
    // -> Construct expected external mcause 0x8000000B.
    flash.mem[576] = 8'h37; // byte 0 of instruction @ PC 0x0001022C
    flash.mem[577] = 8'h03;
    flash.mem[578] = 8'h00;
    flash.mem[579] = 8'h80;
    // PC 0x00010230 | WORD 0x00B30313 | addi t1, t1, 0xb
    // -> Complete expected external mcause constant.
    flash.mem[580] = 8'h13; // byte 0 of instruction @ PC 0x00010230
    flash.mem[581] = 8'h03;
    flash.mem[582] = 8'hb3;
    flash.mem[583] = 8'h00;
    // PC 0x00010234 | WORD 0x0202A383 | lw t2, 0x20(t0)
    // -> Read logged interrupt cause #1.
    flash.mem[584] = 8'h83; // byte 0 of instruction @ PC 0x00010234
    flash.mem[585] = 8'ha3;
    flash.mem[586] = 8'h02;
    flash.mem[587] = 8'h02;
    // PC 0x00010238 | WORD 0x12639A63 | bne t2, t1, 0x1036c <_start+0x36c>
    // -> Fail if interrupt #1 was not external.
    flash.mem[588] = 8'h63; // byte 0 of instruction @ PC 0x00010238
    flash.mem[589] = 8'h9a;
    flash.mem[590] = 8'h63;
    flash.mem[591] = 8'h12;
    // PC 0x0001023C | WORD 0x0242A383 | lw t2, 0x24(t0)
    // -> Read logged interrupt cause #2.
    flash.mem[592] = 8'h83; // byte 0 of instruction @ PC 0x0001023C
    flash.mem[593] = 8'ha3;
    flash.mem[594] = 8'h42;
    flash.mem[595] = 8'h02;
    // PC 0x00010240 | WORD 0x12639663 | bne t2, t1, 0x1036c <_start+0x36c>
    // -> Fail if interrupt #2 was not external.
    flash.mem[596] = 8'h63; // byte 0 of instruction @ PC 0x00010240
    flash.mem[597] = 8'h96;
    flash.mem[598] = 8'h63;
    flash.mem[599] = 8'h12;
    // PC 0x00010244 | WORD 0x0282A383 | lw t2, 0x28(t0)
    // -> Read logged interrupt cause #3.
    flash.mem[600] = 8'h83; // byte 0 of instruction @ PC 0x00010244
    flash.mem[601] = 8'ha3;
    flash.mem[602] = 8'h82;
    flash.mem[603] = 8'h02;
    // PC 0x00010248 | WORD 0x12639263 | bne t2, t1, 0x1036c <_start+0x36c>
    // -> Fail if interrupt #3 was not external.
    flash.mem[604] = 8'h63; // byte 0 of instruction @ PC 0x00010248
    flash.mem[605] = 8'h92;
    flash.mem[606] = 8'h63;
    flash.mem[607] = 8'h12;
    // PC 0x0001024C | WORD 0x02C2A383 | lw t2, 0x2c(t0)
    // -> Read logged interrupt cause #4.
    flash.mem[608] = 8'h83; // byte 0 of instruction @ PC 0x0001024C
    flash.mem[609] = 8'ha3;
    flash.mem[610] = 8'hc2;
    flash.mem[611] = 8'h02;
    // PC 0x00010250 | WORD 0x10639E63 | bne t2, t1, 0x1036c <_start+0x36c>
    // -> Fail if interrupt #4 was not external.
    flash.mem[612] = 8'h63; // byte 0 of instruction @ PC 0x00010250
    flash.mem[613] = 8'h9e;
    flash.mem[614] = 8'h63;
    flash.mem[615] = 8'h10;
    // PC 0x00010254 | WORD 0x0302A383 | lw t2, 0x30(t0)
    // -> Read logged interrupt cause #5.
    flash.mem[616] = 8'h83; // byte 0 of instruction @ PC 0x00010254
    flash.mem[617] = 8'ha3;
    flash.mem[618] = 8'h02;
    flash.mem[619] = 8'h03;
    // PC 0x00010258 | WORD 0x10639A63 | bne t2, t1, 0x1036c <_start+0x36c>
    // -> Fail if interrupt #5 was not external.
    flash.mem[620] = 8'h63; // byte 0 of instruction @ PC 0x00010258
    flash.mem[621] = 8'h9a;
    flash.mem[622] = 8'h63;
    flash.mem[623] = 8'h10;
    // PC 0x0001025C | WORD 0x80000337 | lui t1, 0x80000
    // -> Construct expected software mcause 0x80000003.
    flash.mem[624] = 8'h37; // byte 0 of instruction @ PC 0x0001025C
    flash.mem[625] = 8'h03;
    flash.mem[626] = 8'h00;
    flash.mem[627] = 8'h80;
    // PC 0x00010260 | WORD 0x00330313 | addi t1, t1, 0x3
    // -> Complete expected software mcause constant.
    flash.mem[628] = 8'h13; // byte 0 of instruction @ PC 0x00010260
    flash.mem[629] = 8'h03;
    flash.mem[630] = 8'h33;
    flash.mem[631] = 8'h00;
    // PC 0x00010264 | WORD 0x0342A383 | lw t2, 0x34(t0)
    // -> Read logged interrupt cause #6.
    flash.mem[632] = 8'h83; // byte 0 of instruction @ PC 0x00010264
    flash.mem[633] = 8'ha3;
    flash.mem[634] = 8'h42;
    flash.mem[635] = 8'h03;
    // PC 0x00010268 | WORD 0x10639263 | bne t2, t1, 0x1036c <_start+0x36c>
    // -> Fail if interrupt #6 was not software.
    flash.mem[636] = 8'h63; // byte 0 of instruction @ PC 0x00010268
    flash.mem[637] = 8'h92;
    flash.mem[638] = 8'h63;
    flash.mem[639] = 8'h10;
    // PC 0x0001026C | WORD 0x80000337 | lui t1, 0x80000
    // -> Construct expected timer mcause 0x80000007.
    flash.mem[640] = 8'h37; // byte 0 of instruction @ PC 0x0001026C
    flash.mem[641] = 8'h03;
    flash.mem[642] = 8'h00;
    flash.mem[643] = 8'h80;
    // PC 0x00010270 | WORD 0x00730313 | addi t1, t1, 0x7
    // -> Complete expected timer mcause constant.
    flash.mem[644] = 8'h13; // byte 0 of instruction @ PC 0x00010270
    flash.mem[645] = 8'h03;
    flash.mem[646] = 8'h73;
    flash.mem[647] = 8'h00;
    // PC 0x00010274 | WORD 0x0382A383 | lw t2, 0x38(t0)
    // -> Read logged interrupt cause #7.
    flash.mem[648] = 8'h83; // byte 0 of instruction @ PC 0x00010274
    flash.mem[649] = 8'ha3;
    flash.mem[650] = 8'h82;
    flash.mem[651] = 8'h03;
    // PC 0x00010278 | WORD 0x0E639A63 | bne t2, t1, 0x1036c <_start+0x36c>
    // -> Fail if interrupt #7 was not timer.
    flash.mem[652] = 8'h63; // byte 0 of instruction @ PC 0x00010278
    flash.mem[653] = 8'h9a;
    flash.mem[654] = 8'h63;
    flash.mem[655] = 8'h0e;
    // PC 0x0001027C | WORD 0x00100313 | li t1, 0x1
    // -> Expected first PLIC claim/source ID = 1 (GPIO).
    flash.mem[656] = 8'h13; // byte 0 of instruction @ PC 0x0001027C
    flash.mem[657] = 8'h03;
    flash.mem[658] = 8'h10;
    flash.mem[659] = 8'h00;
    // PC 0x00010280 | WORD 0x0602A383 | lw t2, 0x60(t0)
    // -> Read recorded PLIC claim #1.
    flash.mem[660] = 8'h83; // byte 0 of instruction @ PC 0x00010280
    flash.mem[661] = 8'ha3;
    flash.mem[662] = 8'h02;
    flash.mem[663] = 8'h06;
    // PC 0x00010284 | WORD 0x0E639A63 | bne t2, t1, 0x10378 <_start+0x378>
    // -> Fail if claim #1 was not GPIO.
    flash.mem[664] = 8'h63; // byte 0 of instruction @ PC 0x00010284
    flash.mem[665] = 8'h9a;
    flash.mem[666] = 8'h63;
    flash.mem[667] = 8'h0e;
    // PC 0x00010288 | WORD 0x00200313 | li t1, 0x2
    // -> Expected second PLIC claim ID = 2 (general timer).
    flash.mem[668] = 8'h13; // byte 0 of instruction @ PC 0x00010288
    flash.mem[669] = 8'h03;
    flash.mem[670] = 8'h20;
    flash.mem[671] = 8'h00;
    // PC 0x0001028C | WORD 0x0642A383 | lw t2, 0x64(t0)
    // -> Read recorded claim #2.
    flash.mem[672] = 8'h83; // byte 0 of instruction @ PC 0x0001028C
    flash.mem[673] = 8'ha3;
    flash.mem[674] = 8'h42;
    flash.mem[675] = 8'h06;
    // PC 0x00010290 | WORD 0x0E639463 | bne t2, t1, 0x10378 <_start+0x378>
    // -> Fail if claim #2 was not timer.
    flash.mem[676] = 8'h63; // byte 0 of instruction @ PC 0x00010290
    flash.mem[677] = 8'h94;
    flash.mem[678] = 8'h63;
    flash.mem[679] = 8'h0e;
    // PC 0x00010294 | WORD 0x00300313 | li t1, 0x3
    // -> Expected third PLIC claim ID = 3 (UART0).
    flash.mem[680] = 8'h13; // byte 0 of instruction @ PC 0x00010294
    flash.mem[681] = 8'h03;
    flash.mem[682] = 8'h30;
    flash.mem[683] = 8'h00;
    // PC 0x00010298 | WORD 0x0682A383 | lw t2, 0x68(t0)
    // -> Read recorded claim #3.
    flash.mem[684] = 8'h83; // byte 0 of instruction @ PC 0x00010298
    flash.mem[685] = 8'ha3;
    flash.mem[686] = 8'h82;
    flash.mem[687] = 8'h06;
    // PC 0x0001029C | WORD 0x0C639E63 | bne t2, t1, 0x10378 <_start+0x378>
    // -> Fail if claim #3 was not UART0.
    flash.mem[688] = 8'h63; // byte 0 of instruction @ PC 0x0001029C
    flash.mem[689] = 8'h9e;
    flash.mem[690] = 8'h63;
    flash.mem[691] = 8'h0c;
    // PC 0x000102A0 | WORD 0x00400313 | li t1, 0x4
    // -> Expected fourth PLIC claim ID = 4 (UART1).
    flash.mem[692] = 8'h13; // byte 0 of instruction @ PC 0x000102A0
    flash.mem[693] = 8'h03;
    flash.mem[694] = 8'h40;
    flash.mem[695] = 8'h00;
    // PC 0x000102A4 | WORD 0x06C2A383 | lw t2, 0x6c(t0)
    // -> Read recorded claim #4.
    flash.mem[696] = 8'h83; // byte 0 of instruction @ PC 0x000102A4
    flash.mem[697] = 8'ha3;
    flash.mem[698] = 8'hc2;
    flash.mem[699] = 8'h06;
    // PC 0x000102A8 | WORD 0x0C639863 | bne t2, t1, 0x10378 <_start+0x378>
    // -> Fail if claim #4 was not UART1.
    flash.mem[700] = 8'h63; // byte 0 of instruction @ PC 0x000102A8
    flash.mem[701] = 8'h98;
    flash.mem[702] = 8'h63;
    flash.mem[703] = 8'h0c;
    // PC 0x000102AC | WORD 0x00500313 | li t1, 0x5
    // -> Expected fifth PLIC claim ID = 5 (SPI).
    flash.mem[704] = 8'h13; // byte 0 of instruction @ PC 0x000102AC
    flash.mem[705] = 8'h03;
    flash.mem[706] = 8'h50;
    flash.mem[707] = 8'h00;
    // PC 0x000102B0 | WORD 0x0702A383 | lw t2, 0x70(t0)
    // -> Read recorded claim #5.
    flash.mem[708] = 8'h83; // byte 0 of instruction @ PC 0x000102B0
    flash.mem[709] = 8'ha3;
    flash.mem[710] = 8'h02;
    flash.mem[711] = 8'h07;
    // PC 0x000102B4 | WORD 0x0C639263 | bne t2, t1, 0x10378 <_start+0x378>
    // -> Fail if claim #5 was not SPI.
    flash.mem[712] = 8'h63; // byte 0 of instruction @ PC 0x000102B4
    flash.mem[713] = 8'h92;
    flash.mem[714] = 8'h63;
    flash.mem[715] = 8'h0c;
    // PC 0x000102B8 | WORD 0x100022B7 | lui t0, 0x10002
    // -> Set t0 = runtime SPI base.
    flash.mem[716] = 8'hb7; // byte 0 of instruction @ PC 0x000102B8
    flash.mem[717] = 8'h22;
    flash.mem[718] = 8'h00;
    flash.mem[719] = 8'h10;
    // PC 0x000102BC | WORD 0x00C2A303 | lw t1, 0xc(t0)
    // -> Read SPI RX register at +0x0C.
    flash.mem[720] = 8'h03; // byte 0 of instruction @ PC 0x000102BC
    flash.mem[721] = 8'ha3;
    flash.mem[722] = 8'hc2;
    flash.mem[723] = 8'h00;
    // PC 0x000102C0 | WORD 0x0FF37313 | andi t1, t1, 0xff
    // -> Mask SPI RX to one byte.
    flash.mem[724] = 8'h13; // byte 0 of instruction @ PC 0x000102C0
    flash.mem[725] = 8'h73;
    flash.mem[726] = 8'hf3;
    flash.mem[727] = 8'h0f;
    // PC 0x000102C4 | WORD 0x0A500393 | li t2, 0xa5
    // -> Expected SPI loopback byte = 0xA5.
    flash.mem[728] = 8'h93; // byte 0 of instruction @ PC 0x000102C4
    flash.mem[729] = 8'h03;
    flash.mem[730] = 8'h50;
    flash.mem[731] = 8'h0a;
    // PC 0x000102C8 | WORD 0x0A731E63 | bne t1, t2, 0x10384 <_start+0x384>
    // -> Fail if SPI RX byte is not A5.
    flash.mem[732] = 8'h63; // byte 0 of instruction @ PC 0x000102C8
    flash.mem[733] = 8'h1e;
    flash.mem[734] = 8'h73;
    flash.mem[735] = 8'h0a;
    // PC 0x000102CC | WORD 0x100032B7 | lui t0, 0x10003
    // -> Set t0 = UART0 base.
    flash.mem[736] = 8'hb7; // byte 0 of instruction @ PC 0x000102CC
    flash.mem[737] = 8'h32;
    flash.mem[738] = 8'h00;
    flash.mem[739] = 8'h10;
    // PC 0x000102D0 | WORD 0x0000CEB7 | lui t4, 0xc
    // -> Start UART0 RX wait timeout.
    flash.mem[740] = 8'hb7; // byte 0 of instruction @ PC 0x000102D0
    flash.mem[741] = 8'hce;
    flash.mem[742] = 8'h00;
    flash.mem[743] = 8'h00;
    // PC 0x000102D4 | WORD 0x350E8E93 | addi t4, t4, 0x350
    // -> Complete UART0 timeout counter.
    flash.mem[744] = 8'h93; // byte 0 of instruction @ PC 0x000102D4
    flash.mem[745] = 8'h8e;
    flash.mem[746] = 8'h0e;
    flash.mem[747] = 8'h35;
    // PC 0x000102D8 | WORD 0x0142A303 | lw t1, 0x14(t0)
    // -> Read UART0 line/status register at +0x14.
    flash.mem[748] = 8'h03; // byte 0 of instruction @ PC 0x000102D8
    flash.mem[749] = 8'ha3;
    flash.mem[750] = 8'h42;
    flash.mem[751] = 8'h01;
    // PC 0x000102DC | WORD 0x00137313 | andi t1, t1, 0x1
    // -> Test UART0 data-ready bit.
    flash.mem[752] = 8'h13; // byte 0 of instruction @ PC 0x000102DC
    flash.mem[753] = 8'h73;
    flash.mem[754] = 8'h13;
    flash.mem[755] = 8'h00;
    // PC 0x000102E0 | WORD 0x00031863 | bnez t1, 0x102f0 <_start+0x2f0>
    // -> If data ready, go read UART0 receive buffer.
    flash.mem[756] = 8'h63; // byte 0 of instruction @ PC 0x000102E0
    flash.mem[757] = 8'h18;
    flash.mem[758] = 8'h03;
    flash.mem[759] = 8'h00;
    // PC 0x000102E4 | WORD 0xFFFE8E93 | addi t4, t4, -0x1
    // -> Decrement UART0 RX timeout.
    flash.mem[760] = 8'h93; // byte 0 of instruction @ PC 0x000102E4
    flash.mem[761] = 8'h8e;
    flash.mem[762] = 8'hfe;
    flash.mem[763] = 8'hff;
    // PC 0x000102E8 | WORD 0xFE0E98E3 | bnez t4, 0x102d8 <_start+0x2d8>
    // -> Continue waiting for UART0 RX data.
    flash.mem[764] = 8'he3; // byte 0 of instruction @ PC 0x000102E8
    flash.mem[765] = 8'h98;
    flash.mem[766] = 8'h0e;
    flash.mem[767] = 8'hfe;
    // PC 0x000102EC | WORD 0x0A40006F | j 0x10390 <_start+0x390>
    // -> Timeout: jump to UART0 failure code.
    flash.mem[768] = 8'h6f; // byte 0 of instruction @ PC 0x000102EC
    flash.mem[769] = 8'h00;
    flash.mem[770] = 8'h40;
    flash.mem[771] = 8'h0a;
    // PC 0x000102F0 | WORD 0x0002A303 | lw t1, 0x0(t0)
    // -> Read UART0 RBR received byte.
    flash.mem[772] = 8'h03; // byte 0 of instruction @ PC 0x000102F0
    flash.mem[773] = 8'ha3;
    flash.mem[774] = 8'h02;
    flash.mem[775] = 8'h00;
    // PC 0x000102F4 | WORD 0x0FF37313 | andi t1, t1, 0xff
    // -> Mask received byte to 8 bits.
    flash.mem[776] = 8'h13; // byte 0 of instruction @ PC 0x000102F4
    flash.mem[777] = 8'h73;
    flash.mem[778] = 8'hf3;
    flash.mem[779] = 8'h0f;
    // PC 0x000102F8 | WORD 0x04100393 | li t2, 0x41
    // -> Expected UART0 loopback byte = ASCII 'A' (0x41).
    flash.mem[780] = 8'h93; // byte 0 of instruction @ PC 0x000102F8
    flash.mem[781] = 8'h03;
    flash.mem[782] = 8'h10;
    flash.mem[783] = 8'h04;
    // PC 0x000102FC | WORD 0x08731A63 | bne t1, t2, 0x10390 <_start+0x390>
    // -> Fail if UART0 received byte is not 'A'.
    flash.mem[784] = 8'h63; // byte 0 of instruction @ PC 0x000102FC
    flash.mem[785] = 8'h1a;
    flash.mem[786] = 8'h73;
    flash.mem[787] = 8'h08;
    // PC 0x00010300 | WORD 0x100042B7 | lui t0, 0x10004
    // -> Set t0 = UART1 base.
    flash.mem[788] = 8'hb7; // byte 0 of instruction @ PC 0x00010300
    flash.mem[789] = 8'h42;
    flash.mem[790] = 8'h00;
    flash.mem[791] = 8'h10;
    // PC 0x00010304 | WORD 0x0000CEB7 | lui t4, 0xc
    // -> Start UART1 RX wait timeout.
    flash.mem[792] = 8'hb7; // byte 0 of instruction @ PC 0x00010304
    flash.mem[793] = 8'hce;
    flash.mem[794] = 8'h00;
    flash.mem[795] = 8'h00;
    // PC 0x00010308 | WORD 0x350E8E93 | addi t4, t4, 0x350
    // -> Complete UART1 timeout counter.
    flash.mem[796] = 8'h93; // byte 0 of instruction @ PC 0x00010308
    flash.mem[797] = 8'h8e;
    flash.mem[798] = 8'h0e;
    flash.mem[799] = 8'h35;
    // PC 0x0001030C | WORD 0x0142A303 | lw t1, 0x14(t0)
    // -> Read UART1 line/status register.
    flash.mem[800] = 8'h03; // byte 0 of instruction @ PC 0x0001030C
    flash.mem[801] = 8'ha3;
    flash.mem[802] = 8'h42;
    flash.mem[803] = 8'h01;
    // PC 0x00010310 | WORD 0x00137313 | andi t1, t1, 0x1
    // -> Test UART1 data-ready bit.
    flash.mem[804] = 8'h13; // byte 0 of instruction @ PC 0x00010310
    flash.mem[805] = 8'h73;
    flash.mem[806] = 8'h13;
    flash.mem[807] = 8'h00;
    // PC 0x00010314 | WORD 0x00031863 | bnez t1, 0x10324 <_start+0x324>
    // -> If data ready, go read UART1 receive buffer.
    flash.mem[808] = 8'h63; // byte 0 of instruction @ PC 0x00010314
    flash.mem[809] = 8'h18;
    flash.mem[810] = 8'h03;
    flash.mem[811] = 8'h00;
    // PC 0x00010318 | WORD 0xFFFE8E93 | addi t4, t4, -0x1
    // -> Decrement UART1 RX timeout.
    flash.mem[812] = 8'h93; // byte 0 of instruction @ PC 0x00010318
    flash.mem[813] = 8'h8e;
    flash.mem[814] = 8'hfe;
    flash.mem[815] = 8'hff;
    // PC 0x0001031C | WORD 0xFE0E98E3 | bnez t4, 0x1030c <_start+0x30c>
    // -> Continue waiting for UART1 RX data.
    flash.mem[816] = 8'he3; // byte 0 of instruction @ PC 0x0001031C
    flash.mem[817] = 8'h98;
    flash.mem[818] = 8'h0e;
    flash.mem[819] = 8'hfe;
    // PC 0x00010320 | WORD 0x07C0006F | j 0x1039c <_start+0x39c>
    // -> Timeout: jump to UART1 failure code.
    flash.mem[820] = 8'h6f; // byte 0 of instruction @ PC 0x00010320
    flash.mem[821] = 8'h00;
    flash.mem[822] = 8'hc0;
    flash.mem[823] = 8'h07;
    // PC 0x00010324 | WORD 0x0002A303 | lw t1, 0x0(t0)
    // -> Read UART1 RBR received byte.
    flash.mem[824] = 8'h03; // byte 0 of instruction @ PC 0x00010324
    flash.mem[825] = 8'ha3;
    flash.mem[826] = 8'h02;
    flash.mem[827] = 8'h00;
    // PC 0x00010328 | WORD 0x0FF37313 | andi t1, t1, 0xff
    // -> Mask received byte to 8 bits.
    flash.mem[828] = 8'h13; // byte 0 of instruction @ PC 0x00010328
    flash.mem[829] = 8'h73;
    flash.mem[830] = 8'hf3;
    flash.mem[831] = 8'h0f;
    // PC 0x0001032C | WORD 0x04200393 | li t2, 0x42
    // -> Expected UART1 loopback byte = ASCII 'B' (0x42).
    flash.mem[832] = 8'h93; // byte 0 of instruction @ PC 0x0001032C
    flash.mem[833] = 8'h03;
    flash.mem[834] = 8'h20;
    flash.mem[835] = 8'h04;
    // PC 0x00010330 | WORD 0x06731663 | bne t1, t2, 0x1039c <_start+0x39c>
    // -> Fail if UART1 received byte is not 'B'.
    flash.mem[836] = 8'h63; // byte 0 of instruction @ PC 0x00010330
    flash.mem[837] = 8'h16;
    flash.mem[838] = 8'h73;
    flash.mem[839] = 8'h06;
    // PC 0x00010334 | WORD 0x100012B7 | lui t0, 0x10001
    // -> Set t0 = GPIO base.
    flash.mem[840] = 8'hb7; // byte 0 of instruction @ PC 0x00010334
    flash.mem[841] = 8'h12;
    flash.mem[842] = 8'h00;
    flash.mem[843] = 8'h10;
    // PC 0x00010338 | WORD 0x0082A303 | lw t1, 0x8(t0)
    // -> Read GPIO_IN.
    flash.mem[844] = 8'h03; // byte 0 of instruction @ PC 0x00010338
    flash.mem[845] = 8'ha3;
    flash.mem[846] = 8'h82;
    flash.mem[847] = 8'h00;
    // PC 0x0001033C | WORD 0x800003B7 | lui t2, 0x80000
    // -> Construct expected common-pad value 0x80000007.
    flash.mem[848] = 8'hb7; // byte 0 of instruction @ PC 0x0001033C
    flash.mem[849] = 8'h03;
    flash.mem[850] = 8'h00;
    flash.mem[851] = 8'h80;
    // PC 0x00010340 | WORD 0x00738393 | addi t2, t2, 0x7
    // -> Complete expected GPIO value.
    flash.mem[852] = 8'h93; // byte 0 of instruction @ PC 0x00010340
    flash.mem[853] = 8'h83;
    flash.mem[854] = 8'h73;
    flash.mem[855] = 8'h00;
    // PC 0x00010344 | WORD 0x06731263 | bne t1, t2, 0x103a8 <_start+0x3a8>
    // -> Fail if GPIO readback is not external GPIO31 + output result 7.
    flash.mem[856] = 8'h63; // byte 0 of instruction @ PC 0x00010344
    flash.mem[857] = 8'h12;
    flash.mem[858] = 8'h73;
    flash.mem[859] = 8'h06;
    // PC 0x00010348 | WORD 0x100072B7 | lui t0, 0x10007
    // -> Set t0 = PLIC pending-register base.
    flash.mem[860] = 8'hb7; // byte 0 of instruction @ PC 0x00010348
    flash.mem[861] = 8'h72;
    flash.mem[862] = 8'h00;
    flash.mem[863] = 8'h10;
    // PC 0x0001034C | WORD 0x0002A303 | lw t1, 0x0(t0)
    // -> Read PLIC pending register after service.
    flash.mem[864] = 8'h03; // byte 0 of instruction @ PC 0x0001034C
    flash.mem[865] = 8'ha3;
    flash.mem[866] = 8'h02;
    flash.mem[867] = 8'h00;
    // PC 0x00010350 | WORD 0x03E37313 | andi t1, t1, 0x3e
    // -> Mask source IDs 1..5.
    flash.mem[868] = 8'h13; // byte 0 of instruction @ PC 0x00010350
    flash.mem[869] = 8'h73;
    flash.mem[870] = 8'he3;
    flash.mem[871] = 8'h03;
    // PC 0x00010354 | WORD 0x02031263 | bnez t1, 0x10378 <_start+0x378>
    // -> Fail if any PLIC source is still pending.
    flash.mem[872] = 8'h63; // byte 0 of instruction @ PC 0x00010354
    flash.mem[873] = 8'h12;
    flash.mem[874] = 8'h03;
    flash.mem[875] = 8'h02;

    // ========================================================================
    // SECTION: PASS SIGNATURE
    // ========================================================================
    // PC 0x00010358 | WORD 0x100012B7 | lui t0, 0x10001
    // -> Set GPIO/debug base before writing the final PASS signature.
    flash.mem[876] = 8'hb7; // byte 0 of instruction @ PC 0x00010358
    flash.mem[877] = 8'h12;
    flash.mem[878] = 8'h00;
    flash.mem[879] = 8'h10;
    // PC 0x0001035C | WORD 0xD3A0D337 | lui t1, 0xd3a0d
    // -> Start PASS signature D3A0CAFE.
    flash.mem[880] = 8'h37; // byte 0 of instruction @ PC 0x0001035C
    flash.mem[881] = 8'hd3;
    flash.mem[882] = 8'ha0;
    flash.mem[883] = 8'hd3;
    // PC 0x00010360 | WORD 0xAFE30313 | addi t1, t1, -0x502
    // -> Complete PASS signature.
    flash.mem[884] = 8'h13; // byte 0 of instruction @ PC 0x00010360
    flash.mem[885] = 8'h03;
    flash.mem[886] = 8'he3;
    flash.mem[887] = 8'haf;
    // PC 0x00010364 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write PASS signature to debug register.
    flash.mem[888] = 8'h23; // byte 0 of instruction @ PC 0x00010364
    flash.mem[889] = 8'ha6;
    flash.mem[890] = 8'h62;
    flash.mem[891] = 8'h00;
    // PC 0x00010368 | WORD 0x0000006F | j 0x10368 <_start+0x368>
    // -> Stay in an infinite loop after successful self-check.
    flash.mem[892] = 8'h6f; // byte 0 of instruction @ PC 0x00010368
    flash.mem[893] = 8'h00;
    flash.mem[894] = 8'h00;
    flash.mem[895] = 8'h00;

    // ========================================================================
    // SECTION: FAILURE SIGNATURE PATHS
    // ========================================================================
    // PC 0x0001036C | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Failure E003: interrupt-cause sequence mismatch.
    flash.mem[896] = 8'h37; // byte 0 of instruction @ PC 0x0001036C
    flash.mem[897] = 8'he3;
    flash.mem[898] = 8'ha0;
    flash.mem[899] = 8'hd3;
    // PC 0x00010370 | WORD 0x00330313 | addi t1, t1, 0x3
    // -> Complete failure signature D3A0E003.
    flash.mem[900] = 8'h13; // byte 0 of instruction @ PC 0x00010370
    flash.mem[901] = 8'h03;
    flash.mem[902] = 8'h33;
    flash.mem[903] = 8'h00;
    // PC 0x00010374 | WORD 0x03C0006F | j 0x103b0 <_start+0x3b0>
    // -> Jump to common failure writer.
    flash.mem[904] = 8'h6f; // byte 0 of instruction @ PC 0x00010374
    flash.mem[905] = 8'h00;
    flash.mem[906] = 8'hc0;
    flash.mem[907] = 8'h03;
    // PC 0x00010378 | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Failure E004: PLIC claim order/pending state mismatch.
    flash.mem[908] = 8'h37; // byte 0 of instruction @ PC 0x00010378
    flash.mem[909] = 8'he3;
    flash.mem[910] = 8'ha0;
    flash.mem[911] = 8'hd3;
    // PC 0x0001037C | WORD 0x00430313 | addi t1, t1, 0x4
    // -> Complete failure signature D3A0E004.
    flash.mem[912] = 8'h13; // byte 0 of instruction @ PC 0x0001037C
    flash.mem[913] = 8'h03;
    flash.mem[914] = 8'h43;
    flash.mem[915] = 8'h00;
    // PC 0x00010380 | WORD 0x0300006F | j 0x103b0 <_start+0x3b0>
    // -> Jump to common failure writer.
    flash.mem[916] = 8'h6f; // byte 0 of instruction @ PC 0x00010380
    flash.mem[917] = 8'h00;
    flash.mem[918] = 8'h00;
    flash.mem[919] = 8'h03;
    // PC 0x00010384 | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Failure E005: SPI loopback mismatch.
    flash.mem[920] = 8'h37; // byte 0 of instruction @ PC 0x00010384
    flash.mem[921] = 8'he3;
    flash.mem[922] = 8'ha0;
    flash.mem[923] = 8'hd3;
    // PC 0x00010388 | WORD 0x00530313 | addi t1, t1, 0x5
    // -> Complete failure signature D3A0E005.
    flash.mem[924] = 8'h13; // byte 0 of instruction @ PC 0x00010388
    flash.mem[925] = 8'h03;
    flash.mem[926] = 8'h53;
    flash.mem[927] = 8'h00;
    // PC 0x0001038C | WORD 0x0240006F | j 0x103b0 <_start+0x3b0>
    // -> Jump to common failure writer.
    flash.mem[928] = 8'h6f; // byte 0 of instruction @ PC 0x0001038C
    flash.mem[929] = 8'h00;
    flash.mem[930] = 8'h40;
    flash.mem[931] = 8'h02;
    // PC 0x00010390 | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Failure E006: UART0 loopback/timeout failure.
    flash.mem[932] = 8'h37; // byte 0 of instruction @ PC 0x00010390
    flash.mem[933] = 8'he3;
    flash.mem[934] = 8'ha0;
    flash.mem[935] = 8'hd3;
    // PC 0x00010394 | WORD 0x00630313 | addi t1, t1, 0x6
    // -> Complete failure signature D3A0E006.
    flash.mem[936] = 8'h13; // byte 0 of instruction @ PC 0x00010394
    flash.mem[937] = 8'h03;
    flash.mem[938] = 8'h63;
    flash.mem[939] = 8'h00;
    // PC 0x00010398 | WORD 0x0180006F | j 0x103b0 <_start+0x3b0>
    // -> Jump to common failure writer.
    flash.mem[940] = 8'h6f; // byte 0 of instruction @ PC 0x00010398
    flash.mem[941] = 8'h00;
    flash.mem[942] = 8'h80;
    flash.mem[943] = 8'h01;
    // PC 0x0001039C | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Failure E007: UART1 loopback/timeout failure.
    flash.mem[944] = 8'h37; // byte 0 of instruction @ PC 0x0001039C
    flash.mem[945] = 8'he3;
    flash.mem[946] = 8'ha0;
    flash.mem[947] = 8'hd3;
    // PC 0x000103A0 | WORD 0x00730313 | addi t1, t1, 0x7
    // -> Complete failure signature D3A0E007.
    flash.mem[948] = 8'h13; // byte 0 of instruction @ PC 0x000103A0
    flash.mem[949] = 8'h03;
    flash.mem[950] = 8'h73;
    flash.mem[951] = 8'h00;
    // PC 0x000103A4 | WORD 0x00C0006F | j 0x103b0 <_start+0x3b0>
    // -> Jump to common failure writer.
    flash.mem[952] = 8'h6f; // byte 0 of instruction @ PC 0x000103A4
    flash.mem[953] = 8'h00;
    flash.mem[954] = 8'hc0;
    flash.mem[955] = 8'h00;
    // PC 0x000103A8 | WORD 0xD3A0E337 | lui t1, 0xd3a0e
    // -> Failure E008: GPIO common-pad readback mismatch.
    flash.mem[956] = 8'h37; // byte 0 of instruction @ PC 0x000103A8
    flash.mem[957] = 8'he3;
    flash.mem[958] = 8'ha0;
    flash.mem[959] = 8'hd3;
    // PC 0x000103AC | WORD 0x00830313 | addi t1, t1, 0x8
    // -> Complete failure signature D3A0E008.
    flash.mem[960] = 8'h13; // byte 0 of instruction @ PC 0x000103AC
    flash.mem[961] = 8'h03;
    flash.mem[962] = 8'h83;
    flash.mem[963] = 8'h00;
    // PC 0x000103B0 | WORD 0x100012B7 | lui t0, 0x10001
    // -> Common failure writer: set t0 = GPIO/debug base.
    flash.mem[964] = 8'hb7; // byte 0 of instruction @ PC 0x000103B0
    flash.mem[965] = 8'h12;
    flash.mem[966] = 8'h00;
    flash.mem[967] = 8'h10;
    // PC 0x000103B4 | WORD 0x0062A623 | sw t1, 0xc(t0)
    // -> Write failure signature to debug output register.
    flash.mem[968] = 8'h23; // byte 0 of instruction @ PC 0x000103B4
    flash.mem[969] = 8'ha6;
    flash.mem[970] = 8'h62;
    flash.mem[971] = 8'h00;
    // PC 0x000103B8 | WORD 0x0000006F | j 0x103b8 <_start+0x3b8>
    // -> Stop in infinite loop after failure.
    flash.mem[972] = 8'h6f; // byte 0 of instruction @ PC 0x000103B8
    flash.mem[973] = 8'h00;
    flash.mem[974] = 8'h00;
    flash.mem[975] = 8'h00;

    // ========================================================================
    // SECTION: MACHINE-MODE TRAP / INTERRUPT HANDLER
    // ========================================================================
    // PC 0x000103BC | WORD 0x340292F3 | csrrw t0, mscratch, t0
    // -> Trap-handler entry: swap t0 with mscratch so t0 points to the trap-save area.
    flash.mem[976] = 8'hf3; // byte 0 of instruction @ PC 0x000103BC
    flash.mem[977] = 8'h92;
    flash.mem[978] = 8'h02;
    flash.mem[979] = 8'h34;
    // PC 0x000103C0 | WORD 0x0062A223 | sw t1, 0x4(t0)
    // -> Save t1 into trap-save memory.
    flash.mem[980] = 8'h23; // byte 0 of instruction @ PC 0x000103C0
    flash.mem[981] = 8'ha2;
    flash.mem[982] = 8'h62;
    flash.mem[983] = 8'h00;
    // PC 0x000103C4 | WORD 0x0072A423 | sw t2, 0x8(t0)
    // -> Save t2.
    flash.mem[984] = 8'h23; // byte 0 of instruction @ PC 0x000103C4
    flash.mem[985] = 8'ha4;
    flash.mem[986] = 8'h72;
    flash.mem[987] = 8'h00;
    // PC 0x000103C8 | WORD 0x01C2A623 | sw t3, 0xc(t0)
    // -> Save t3.
    flash.mem[988] = 8'h23; // byte 0 of instruction @ PC 0x000103C8
    flash.mem[989] = 8'ha6;
    flash.mem[990] = 8'hc2;
    flash.mem[991] = 8'h01;
    // PC 0x000103CC | WORD 0x01D2A823 | sw t4, 0x10(t0)
    // -> Save t4.
    flash.mem[992] = 8'h23; // byte 0 of instruction @ PC 0x000103CC
    flash.mem[993] = 8'ha8;
    flash.mem[994] = 8'hd2;
    flash.mem[995] = 8'h01;
    // PC 0x000103D0 | WORD 0x01E2AA23 | sw t5, 0x14(t0)
    // -> Save t5.
    flash.mem[996] = 8'h23; // byte 0 of instruction @ PC 0x000103D0
    flash.mem[997] = 8'haa;
    flash.mem[998] = 8'he2;
    flash.mem[999] = 8'h01;
    // PC 0x000103D4 | WORD 0x01F2AC23 | sw t6, 0x18(t0)
    // -> Save t6.
    flash.mem[1000] = 8'h23; // byte 0 of instruction @ PC 0x000103D4
    flash.mem[1001] = 8'hac;
    flash.mem[1002] = 8'hf2;
    flash.mem[1003] = 8'h01;
    // PC 0x000103D8 | WORD 0x34002373 | csrr t1, mscratch
    // -> Read saved pre-trap t0 from mscratch.
    flash.mem[1004] = 8'h73; // byte 0 of instruction @ PC 0x000103D8
    flash.mem[1005] = 8'h23;
    flash.mem[1006] = 8'h00;
    flash.mem[1007] = 8'h34;
    // PC 0x000103DC | WORD 0x0062A023 | sw t1, 0x0(t0)
    // -> Save original t0 into the trap-save area.
    flash.mem[1008] = 8'h23; // byte 0 of instruction @ PC 0x000103DC
    flash.mem[1009] = 8'ha0;
    flash.mem[1010] = 8'h62;
    flash.mem[1011] = 8'h00;
    // PC 0x000103E0 | WORD 0x34202373 | csrr t1, mcause
    // -> Read mcause to determine which machine interrupt occurred.
    flash.mem[1012] = 8'h73; // byte 0 of instruction @ PC 0x000103E0
    flash.mem[1013] = 8'h23;
    flash.mem[1014] = 8'h20;
    flash.mem[1015] = 8'h34;
    // PC 0x000103E4 | WORD 0x000203B7 | lui t2, 0x20
    // -> Point t2 to scratch/log memory.
    flash.mem[1016] = 8'hb7; // byte 0 of instruction @ PC 0x000103E4
    flash.mem[1017] = 8'h03;
    flash.mem[1018] = 8'h02;
    flash.mem[1019] = 8'h00;
    // PC 0x000103E8 | WORD 0x0003AE03 | lw t3, 0x0(t2)
    // -> Read total interrupt count.
    flash.mem[1020] = 8'h03; // byte 0 of instruction @ PC 0x000103E8
    flash.mem[1021] = 8'hae;
    flash.mem[1022] = 8'h03;
    flash.mem[1023] = 8'h00;
    // PC 0x000103EC | WORD 0x002E1E93 | slli t4, t3, 0x2
    // -> Multiply count by 4 to index the mcause log.
    flash.mem[1024] = 8'h93; // byte 0 of instruction @ PC 0x000103EC
    flash.mem[1025] = 8'h1e;
    flash.mem[1026] = 8'h2e;
    flash.mem[1027] = 8'h00;
    // PC 0x000103F0 | WORD 0x007E8EB3 | add t4, t4, t2
    // -> Form address of the next mcause log slot.
    flash.mem[1028] = 8'hb3; // byte 0 of instruction @ PC 0x000103F0
    flash.mem[1029] = 8'h8e;
    flash.mem[1030] = 8'h7e;
    flash.mem[1031] = 8'h00;
    // PC 0x000103F4 | WORD 0x026EA023 | sw t1, 0x20(t4)
    // -> Store this mcause value into the interrupt-cause sequence.
    flash.mem[1032] = 8'h23; // byte 0 of instruction @ PC 0x000103F4
    flash.mem[1033] = 8'ha0;
    flash.mem[1034] = 8'h6e;
    flash.mem[1035] = 8'h02;
    // PC 0x000103F8 | WORD 0x001E0E13 | addi t3, t3, 0x1
    // -> Increment architectural interrupt count.
    flash.mem[1036] = 8'h13; // byte 0 of instruction @ PC 0x000103F8
    flash.mem[1037] = 8'h0e;
    flash.mem[1038] = 8'h1e;
    flash.mem[1039] = 8'h00;
    // PC 0x000103FC | WORD 0x01C3A023 | sw t3, 0x0(t2)
    // -> Write updated interrupt count.
    flash.mem[1040] = 8'h23; // byte 0 of instruction @ PC 0x000103FC
    flash.mem[1041] = 8'ha0;
    flash.mem[1042] = 8'hc3;
    flash.mem[1043] = 8'h01;
    // PC 0x00010400 | WORD 0x80000EB7 | lui t4, 0x80000
    // -> Construct machine external-interrupt mcause = 0x8000000B.
    flash.mem[1044] = 8'hb7; // byte 0 of instruction @ PC 0x00010400
    flash.mem[1045] = 8'h0e;
    flash.mem[1046] = 8'h00;
    flash.mem[1047] = 8'h80;
    // PC 0x00010404 | WORD 0x00BE8E93 | addi t4, t4, 0xb
    // -> Complete external-interrupt cause constant.
    flash.mem[1048] = 8'h93; // byte 0 of instruction @ PC 0x00010404
    flash.mem[1049] = 8'h8e;
    flash.mem[1050] = 8'hbe;
    flash.mem[1051] = 8'h00;
    // PC 0x00010408 | WORD 0x03D30863 | beq t1, t4, 0x10438 <_start+0x438>
    // -> If mcause is external interrupt, branch to PLIC claim/service path.
    flash.mem[1052] = 8'h63; // byte 0 of instruction @ PC 0x00010408
    flash.mem[1053] = 8'h08;
    flash.mem[1054] = 8'hd3;
    flash.mem[1055] = 8'h03;
    // PC 0x0001040C | WORD 0x80000EB7 | lui t4, 0x80000
    // -> Construct machine software-interrupt mcause = 0x80000003.
    flash.mem[1056] = 8'hb7; // byte 0 of instruction @ PC 0x0001040C
    flash.mem[1057] = 8'h0e;
    flash.mem[1058] = 8'h00;
    flash.mem[1059] = 8'h80;
    // PC 0x00010410 | WORD 0x003E8E93 | addi t4, t4, 0x3
    // -> Complete software-interrupt cause constant.
    flash.mem[1060] = 8'h93; // byte 0 of instruction @ PC 0x00010410
    flash.mem[1061] = 8'h8e;
    flash.mem[1062] = 8'h3e;
    flash.mem[1063] = 8'h00;
    // PC 0x00010414 | WORD 0x0DD30263 | beq t1, t4, 0x104d8 <_start+0x4d8>
    // -> If mcause is software interrupt, branch to CLINT MSIP-clear path.
    flash.mem[1064] = 8'h63; // byte 0 of instruction @ PC 0x00010414
    flash.mem[1065] = 8'h02;
    flash.mem[1066] = 8'hd3;
    flash.mem[1067] = 8'h0d;
    // PC 0x00010418 | WORD 0x80000EB7 | lui t4, 0x80000
    // -> Construct machine timer-interrupt mcause = 0x80000007.
    flash.mem[1068] = 8'hb7; // byte 0 of instruction @ PC 0x00010418
    flash.mem[1069] = 8'h0e;
    flash.mem[1070] = 8'h00;
    flash.mem[1071] = 8'h80;
    // PC 0x0001041C | WORD 0x007E8E93 | addi t4, t4, 0x7
    // -> Complete timer-interrupt cause constant.
    flash.mem[1072] = 8'h93; // byte 0 of instruction @ PC 0x0001041C
    flash.mem[1073] = 8'h8e;
    flash.mem[1074] = 8'h7e;
    flash.mem[1075] = 8'h00;
    // PC 0x00010420 | WORD 0x0DD30263 | beq t1, t4, 0x104e4 <_start+0x4e4>
    // -> If mcause is timer interrupt, branch to CLINT timer-clear path.
    flash.mem[1076] = 8'h63; // byte 0 of instruction @ PC 0x00010420
    flash.mem[1077] = 8'h02;
    flash.mem[1078] = 8'hd3;
    flash.mem[1079] = 8'h0d;
    // PC 0x00010424 | WORD 0x10001EB7 | lui t4, 0x10001
    // -> Unexpected mcause: set GPIO/debug base.
    flash.mem[1080] = 8'hb7; // byte 0 of instruction @ PC 0x00010424
    flash.mem[1081] = 8'h1e;
    flash.mem[1082] = 8'h00;
    flash.mem[1083] = 8'h10;
    // PC 0x00010428 | WORD 0xD3A0EF37 | lui t5, 0xd3a0e
    // -> Construct trap-handler error signature D3A0E00F.
    flash.mem[1084] = 8'h37; // byte 0 of instruction @ PC 0x00010428
    flash.mem[1085] = 8'hef;
    flash.mem[1086] = 8'ha0;
    flash.mem[1087] = 8'hd3;
    // PC 0x0001042C | WORD 0x00FF0F13 | addi t5, t5, 0xf
    // -> Complete error code 0xF.
    flash.mem[1088] = 8'h13; // byte 0 of instruction @ PC 0x0001042C
    flash.mem[1089] = 8'h0f;
    flash.mem[1090] = 8'hff;
    flash.mem[1091] = 8'h00;
    // PC 0x00010430 | WORD 0x01EEA623 | sw t5, 0xc(t4)
    // -> Write unexpected-interrupt error signature.
    flash.mem[1092] = 8'h23; // byte 0 of instruction @ PC 0x00010430
    flash.mem[1093] = 8'ha6;
    flash.mem[1094] = 8'hee;
    flash.mem[1095] = 8'h01;
    // PC 0x00010434 | WORD 0x0000006F | j 0x10434 <_start+0x434>
    // -> Stop in an infinite loop on unexpected trap cause.
    flash.mem[1096] = 8'h6f; // byte 0 of instruction @ PC 0x00010434
    flash.mem[1097] = 8'h00;
    flash.mem[1098] = 8'h00;
    flash.mem[1099] = 8'h00;

    // ========================================================================
    // SECTION: PLIC EXTERNAL-INTERRUPT CLAIM / SOURCE SERVICE / COMPLETION
    // ========================================================================
    // PC 0x00010438 | WORD 0x102063B7 | lui t2, 0x10206
    // -> External IRQ path: point to PLIC claim/complete register 0x10206004.
    flash.mem[1100] = 8'hb7; // byte 0 of instruction @ PC 0x00010438
    flash.mem[1101] = 8'h63;
    flash.mem[1102] = 8'h20;
    flash.mem[1103] = 8'h10;
    // PC 0x0001043C | WORD 0x00438393 | addi t2, t2, 0x4
    // -> Select claim/complete offset +4.
    flash.mem[1104] = 8'h93; // byte 0 of instruction @ PC 0x0001043C
    flash.mem[1105] = 8'h83;
    flash.mem[1106] = 8'h43;
    flash.mem[1107] = 8'h00;
    // PC 0x00010440 | WORD 0x0003AE03 | lw t3, 0x0(t2)
    // -> Read PLIC claim; t3 receives highest-priority pending source ID.
    flash.mem[1108] = 8'h03; // byte 0 of instruction @ PC 0x00010440
    flash.mem[1109] = 8'hae;
    flash.mem[1110] = 8'h03;
    flash.mem[1111] = 8'h00;
    // PC 0x00010444 | WORD 0x00020EB7 | lui t4, 0x20
    // -> Point t4 to scratch/log memory.
    flash.mem[1112] = 8'hb7; // byte 0 of instruction @ PC 0x00010444
    flash.mem[1113] = 8'h0e;
    flash.mem[1114] = 8'h02;
    flash.mem[1115] = 8'h00;
    // PC 0x00010448 | WORD 0x004EAF03 | lw t5, 0x4(t4)
    // -> Read number of PLIC claims already handled.
    flash.mem[1116] = 8'h03; // byte 0 of instruction @ PC 0x00010448
    flash.mem[1117] = 8'haf;
    flash.mem[1118] = 8'h4e;
    flash.mem[1119] = 8'h00;
    // PC 0x0001044C | WORD 0x002F1F93 | slli t6, t5, 0x2
    // -> Multiply claim index by 4.
    flash.mem[1120] = 8'h93; // byte 0 of instruction @ PC 0x0001044C
    flash.mem[1121] = 8'h1f;
    flash.mem[1122] = 8'h2f;
    flash.mem[1123] = 8'h00;
    // PC 0x00010450 | WORD 0x01DF8FB3 | add t6, t6, t4
    // -> Build claim-log address.
    flash.mem[1124] = 8'hb3; // byte 0 of instruction @ PC 0x00010450
    flash.mem[1125] = 8'h8f;
    flash.mem[1126] = 8'hdf;
    flash.mem[1127] = 8'h01;
    // PC 0x00010454 | WORD 0x07CFA023 | sw t3, 0x60(t6)
    // -> Store claimed source ID into the claim sequence log.
    flash.mem[1128] = 8'h23; // byte 0 of instruction @ PC 0x00010454
    flash.mem[1129] = 8'ha0;
    flash.mem[1130] = 8'hcf;
    flash.mem[1131] = 8'h07;
    // PC 0x00010458 | WORD 0x001F0F13 | addi t5, t5, 0x1
    // -> Increment PLIC claim count.
    flash.mem[1132] = 8'h13; // byte 0 of instruction @ PC 0x00010458
    flash.mem[1133] = 8'h0f;
    flash.mem[1134] = 8'h1f;
    flash.mem[1135] = 8'h00;
    // PC 0x0001045C | WORD 0x01EEA223 | sw t5, 0x4(t4)
    // -> Store updated claim count.
    flash.mem[1136] = 8'h23; // byte 0 of instruction @ PC 0x0001045C
    flash.mem[1137] = 8'ha2;
    flash.mem[1138] = 8'hee;
    flash.mem[1139] = 8'h01;
    // PC 0x00010460 | WORD 0x00100F13 | li t5, 0x1
    // -> Compare claimed source against GPIO ID1.
    flash.mem[1140] = 8'h13; // byte 0 of instruction @ PC 0x00010460
    flash.mem[1141] = 8'h0f;
    flash.mem[1142] = 8'h10;
    flash.mem[1143] = 8'h00;
    // PC 0x00010464 | WORD 0x03EE0463 | beq t3, t5, 0x1048c <_start+0x48c>
    // -> If ID1, branch to GPIO interrupt-clear code.
    flash.mem[1144] = 8'h63; // byte 0 of instruction @ PC 0x00010464
    flash.mem[1145] = 8'h04;
    flash.mem[1146] = 8'hee;
    flash.mem[1147] = 8'h03;
    // PC 0x00010468 | WORD 0x00200F13 | li t5, 0x2
    // -> Compare against general timer ID2.
    flash.mem[1148] = 8'h13; // byte 0 of instruction @ PC 0x00010468
    flash.mem[1149] = 8'h0f;
    flash.mem[1150] = 8'h20;
    flash.mem[1151] = 8'h00;
    // PC 0x0001046C | WORD 0x03EE0863 | beq t3, t5, 0x1049c <_start+0x49c>
    // -> If ID2, branch to timer-clear code.
    flash.mem[1152] = 8'h63; // byte 0 of instruction @ PC 0x0001046C
    flash.mem[1153] = 8'h08;
    flash.mem[1154] = 8'hee;
    flash.mem[1155] = 8'h03;
    // PC 0x00010470 | WORD 0x00300F13 | li t5, 0x3
    // -> Compare against UART0 ID3.
    flash.mem[1156] = 8'h13; // byte 0 of instruction @ PC 0x00010470
    flash.mem[1157] = 8'h0f;
    flash.mem[1158] = 8'h30;
    flash.mem[1159] = 8'h00;
    // PC 0x00010474 | WORD 0x03EE0E63 | beq t3, t5, 0x104b0 <_start+0x4b0>
    // -> If ID3, branch to UART0-clear code.
    flash.mem[1160] = 8'h63; // byte 0 of instruction @ PC 0x00010474
    flash.mem[1161] = 8'h0e;
    flash.mem[1162] = 8'hee;
    flash.mem[1163] = 8'h03;
    // PC 0x00010478 | WORD 0x00400F13 | li t5, 0x4
    // -> Compare against UART1 ID4.
    flash.mem[1164] = 8'h13; // byte 0 of instruction @ PC 0x00010478
    flash.mem[1165] = 8'h0f;
    flash.mem[1166] = 8'h40;
    flash.mem[1167] = 8'h00;
    // PC 0x0001047C | WORD 0x05EE0063 | beq t3, t5, 0x104bc <_start+0x4bc>
    // -> If ID4, branch to UART1-clear code.
    flash.mem[1168] = 8'h63; // byte 0 of instruction @ PC 0x0001047C
    flash.mem[1169] = 8'h00;
    flash.mem[1170] = 8'hee;
    flash.mem[1171] = 8'h05;
    // PC 0x00010480 | WORD 0x00500F13 | li t5, 0x5
    // -> Compare against SPI ID5.
    flash.mem[1172] = 8'h13; // byte 0 of instruction @ PC 0x00010480
    flash.mem[1173] = 8'h0f;
    flash.mem[1174] = 8'h50;
    flash.mem[1175] = 8'h00;
    // PC 0x00010484 | WORD 0x05EE0263 | beq t3, t5, 0x104c8 <_start+0x4c8>
    // -> If ID5, branch to SPI-clear code.
    flash.mem[1176] = 8'h63; // byte 0 of instruction @ PC 0x00010484
    flash.mem[1177] = 8'h02;
    flash.mem[1178] = 8'hee;
    flash.mem[1179] = 8'h05;
    // PC 0x00010488 | WORD 0x0480006F | j 0x104d0 <_start+0x4d0>
    // -> Unknown/non-matched source: skip source-specific clear and complete claim.
    flash.mem[1180] = 8'h6f; // byte 0 of instruction @ PC 0x00010488
    flash.mem[1181] = 8'h00;
    flash.mem[1182] = 8'h80;
    flash.mem[1183] = 8'h04;
    // PC 0x0001048C | WORD 0x10001F37 | lui t5, 0x10001
    // -> GPIO ID1 service: set t5 = GPIO base.
    flash.mem[1184] = 8'h37; // byte 0 of instruction @ PC 0x0001048C
    flash.mem[1185] = 8'h1f;
    flash.mem[1186] = 8'h00;
    flash.mem[1187] = 8'h10;
    // PC 0x00010490 | WORD 0x80000FB7 | lui t6, 0x80000
    // -> Load bit31 mask.
    flash.mem[1188] = 8'hb7; // byte 0 of instruction @ PC 0x00010490
    flash.mem[1189] = 8'h0f;
    flash.mem[1190] = 8'h00;
    flash.mem[1191] = 8'h80;
    // PC 0x00010494 | WORD 0x01FF2A23 | sw t6, 0x14(t5)
    // -> Write bit31 to GPIO interrupt-clear/status register.
    flash.mem[1192] = 8'h23; // byte 0 of instruction @ PC 0x00010494
    flash.mem[1193] = 8'h2a;
    flash.mem[1194] = 8'hff;
    flash.mem[1195] = 8'h01;
    // PC 0x00010498 | WORD 0x0380006F | j 0x104d0 <_start+0x4d0>
    // -> Continue to PLIC completion.
    flash.mem[1196] = 8'h6f; // byte 0 of instruction @ PC 0x00010498
    flash.mem[1197] = 8'h00;
    flash.mem[1198] = 8'h80;
    flash.mem[1199] = 8'h03;
    // PC 0x0001049C | WORD 0x10000F37 | lui t5, 0x10000
    // -> Timer ID2 service: set t5 = general timer base.
    flash.mem[1200] = 8'h37; // byte 0 of instruction @ PC 0x0001049C
    flash.mem[1201] = 8'h0f;
    flash.mem[1202] = 8'h00;
    flash.mem[1203] = 8'h10;
    // PC 0x000104A0 | WORD 0x000F2023 | sw zero, 0x0(t5)
    // -> Stop/clear general timer control.
    flash.mem[1204] = 8'h23; // byte 0 of instruction @ PC 0x000104A0
    flash.mem[1205] = 8'h20;
    flash.mem[1206] = 8'h0f;
    flash.mem[1207] = 8'h00;
    // PC 0x000104A4 | WORD 0x00100F93 | li t6, 0x1
    // -> Load timer interrupt-clear value 1.
    flash.mem[1208] = 8'h93; // byte 0 of instruction @ PC 0x000104A4
    flash.mem[1209] = 8'h0f;
    flash.mem[1210] = 8'h10;
    flash.mem[1211] = 8'h00;
    // PC 0x000104A8 | WORD 0x01FF2623 | sw t6, 0xc(t5)
    // -> Write timer interrupt clear/acknowledge register.
    flash.mem[1212] = 8'h23; // byte 0 of instruction @ PC 0x000104A8
    flash.mem[1213] = 8'h26;
    flash.mem[1214] = 8'hff;
    flash.mem[1215] = 8'h01;
    // PC 0x000104AC | WORD 0x0240006F | j 0x104d0 <_start+0x4d0>
    // -> Continue to PLIC completion.
    flash.mem[1216] = 8'h6f; // byte 0 of instruction @ PC 0x000104AC
    flash.mem[1217] = 8'h00;
    flash.mem[1218] = 8'h40;
    flash.mem[1219] = 8'h02;
    // PC 0x000104B0 | WORD 0x10003F37 | lui t5, 0x10003
    // -> UART0 ID3 service: set t5 = UART0 base.
    flash.mem[1220] = 8'h37; // byte 0 of instruction @ PC 0x000104B0
    flash.mem[1221] = 8'h3f;
    flash.mem[1222] = 8'h00;
    flash.mem[1223] = 8'h10;
    // PC 0x000104B4 | WORD 0x000F2223 | sw zero, 0x4(t5)
    // -> Disable/clear UART0 interrupt-enable register.
    flash.mem[1224] = 8'h23; // byte 0 of instruction @ PC 0x000104B4
    flash.mem[1225] = 8'h22;
    flash.mem[1226] = 8'h0f;
    flash.mem[1227] = 8'h00;
    // PC 0x000104B8 | WORD 0x0180006F | j 0x104d0 <_start+0x4d0>
    // -> Continue to PLIC completion.
    flash.mem[1228] = 8'h6f; // byte 0 of instruction @ PC 0x000104B8
    flash.mem[1229] = 8'h00;
    flash.mem[1230] = 8'h80;
    flash.mem[1231] = 8'h01;
    // PC 0x000104BC | WORD 0x10004F37 | lui t5, 0x10004
    // -> UART1 ID4 service: set t5 = UART1 base.
    flash.mem[1232] = 8'h37; // byte 0 of instruction @ PC 0x000104BC
    flash.mem[1233] = 8'h4f;
    flash.mem[1234] = 8'h00;
    flash.mem[1235] = 8'h10;
    // PC 0x000104C0 | WORD 0x000F2223 | sw zero, 0x4(t5)
    // -> Disable/clear UART1 interrupt-enable register.
    flash.mem[1236] = 8'h23; // byte 0 of instruction @ PC 0x000104C0
    flash.mem[1237] = 8'h22;
    flash.mem[1238] = 8'h0f;
    flash.mem[1239] = 8'h00;
    // PC 0x000104C4 | WORD 0x00C0006F | j 0x104d0 <_start+0x4d0>
    // -> Continue to PLIC completion.
    flash.mem[1240] = 8'h6f; // byte 0 of instruction @ PC 0x000104C4
    flash.mem[1241] = 8'h00;
    flash.mem[1242] = 8'hc0;
    flash.mem[1243] = 8'h00;
    // PC 0x000104C8 | WORD 0x10002F37 | lui t5, 0x10002
    // -> SPI ID5 service: set t5 = SPI base.
    flash.mem[1244] = 8'h37; // byte 0 of instruction @ PC 0x000104C8
    flash.mem[1245] = 8'h2f;
    flash.mem[1246] = 8'h00;
    flash.mem[1247] = 8'h10;
    // PC 0x000104CC | WORD 0x000F2023 | sw zero, 0x0(t5)
    // -> Clear/stop SPI control to remove SPI interrupt source.
    flash.mem[1248] = 8'h23; // byte 0 of instruction @ PC 0x000104CC
    flash.mem[1249] = 8'h20;
    flash.mem[1250] = 8'h0f;
    flash.mem[1251] = 8'h00;
    // PC 0x000104D0 | WORD 0x01C3A023 | sw t3, 0x0(t2)
    // -> Write claimed ID back to PLIC claim/complete register: interrupt completion.
    flash.mem[1252] = 8'h23; // byte 0 of instruction @ PC 0x000104D0
    flash.mem[1253] = 8'ha0;
    flash.mem[1254] = 8'hc3;
    flash.mem[1255] = 8'h01;
    // PC 0x000104D4 | WORD 0x0200006F | j 0x104f4 <_start+0x4f4>
    // -> Jump to common trap-register restore path.
    flash.mem[1256] = 8'h6f; // byte 0 of instruction @ PC 0x000104D4
    flash.mem[1257] = 8'h00;
    flash.mem[1258] = 8'h00;
    flash.mem[1259] = 8'h02;

    // ========================================================================
    // SECTION: CLINT SOFTWARE-INTERRUPT CLEAR
    // ========================================================================
    // PC 0x000104D8 | WORD 0x100053B7 | lui t2, 0x10005
    // -> Software IRQ path: set t2 = CLINT base.
    flash.mem[1260] = 8'hb7; // byte 0 of instruction @ PC 0x000104D8
    flash.mem[1261] = 8'h53;
    flash.mem[1262] = 8'h00;
    flash.mem[1263] = 8'h10;
    // PC 0x000104DC | WORD 0x0003A023 | sw zero, 0x0(t2)
    // -> Write MSIP = 0, clearing the machine software interrupt.
    flash.mem[1264] = 8'h23; // byte 0 of instruction @ PC 0x000104DC
    flash.mem[1265] = 8'ha0;
    flash.mem[1266] = 8'h03;
    flash.mem[1267] = 8'h00;
    // PC 0x000104E0 | WORD 0x0140006F | j 0x104f4 <_start+0x4f4>
    // -> Jump to register restore.
    flash.mem[1268] = 8'h6f; // byte 0 of instruction @ PC 0x000104E0
    flash.mem[1269] = 8'h00;
    flash.mem[1270] = 8'h40;
    flash.mem[1271] = 8'h01;

    // ========================================================================
    // SECTION: CLINT TIMER-INTERRUPT CLEAR
    // ========================================================================
    // PC 0x000104E4 | WORD 0x100053B7 | lui t2, 0x10005
    // -> Machine timer IRQ path: set t2 = CLINT base.
    flash.mem[1272] = 8'hb7; // byte 0 of instruction @ PC 0x000104E4
    flash.mem[1273] = 8'h53;
    flash.mem[1274] = 8'h00;
    flash.mem[1275] = 8'h10;
    // PC 0x000104E8 | WORD 0xFFF00E13 | li t3, -0x1
    // -> Load 0xFFFFFFFF.
    flash.mem[1276] = 8'h13; // byte 0 of instruction @ PC 0x000104E8
    flash.mem[1277] = 8'h0e;
    flash.mem[1278] = 8'hf0;
    flash.mem[1279] = 8'hff;
    // PC 0x000104EC | WORD 0x01C3A423 | sw t3, 0x8(t2)
    // -> Write timer-compare low word high to postpone/clear MTIP.
    flash.mem[1280] = 8'h23; // byte 0 of instruction @ PC 0x000104EC
    flash.mem[1281] = 8'ha4;
    flash.mem[1282] = 8'hc3;
    flash.mem[1283] = 8'h01;
    // PC 0x000104F0 | WORD 0x01C3A623 | sw t3, 0xc(t2)
    // -> Write timer-compare high word high, fully clearing/postponing timer interrupt.
    flash.mem[1284] = 8'h23; // byte 0 of instruction @ PC 0x000104F0
    flash.mem[1285] = 8'ha6;
    flash.mem[1286] = 8'hc3;
    flash.mem[1287] = 8'h01;

    // ========================================================================
    // SECTION: RESTORE REGISTERS AND MRET
    // ========================================================================
    // PC 0x000104F4 | WORD 0x0042A303 | lw t1, 0x4(t0)
    // -> Restore t1 from trap-save area.
    flash.mem[1288] = 8'h03; // byte 0 of instruction @ PC 0x000104F4
    flash.mem[1289] = 8'ha3;
    flash.mem[1290] = 8'h42;
    flash.mem[1291] = 8'h00;
    // PC 0x000104F8 | WORD 0x0082A383 | lw t2, 0x8(t0)
    // -> Restore t2.
    flash.mem[1292] = 8'h83; // byte 0 of instruction @ PC 0x000104F8
    flash.mem[1293] = 8'ha3;
    flash.mem[1294] = 8'h82;
    flash.mem[1295] = 8'h00;
    // PC 0x000104FC | WORD 0x00C2AE03 | lw t3, 0xc(t0)
    // -> Restore t3.
    flash.mem[1296] = 8'h03; // byte 0 of instruction @ PC 0x000104FC
    flash.mem[1297] = 8'hae;
    flash.mem[1298] = 8'hc2;
    flash.mem[1299] = 8'h00;
    // PC 0x00010500 | WORD 0x0102AE83 | lw t4, 0x10(t0)
    // -> Restore t4.
    flash.mem[1300] = 8'h83; // byte 0 of instruction @ PC 0x00010500
    flash.mem[1301] = 8'hae;
    flash.mem[1302] = 8'h02;
    flash.mem[1303] = 8'h01;
    // PC 0x00010504 | WORD 0x0142AF03 | lw t5, 0x14(t0)
    // -> Restore t5.
    flash.mem[1304] = 8'h03; // byte 0 of instruction @ PC 0x00010504
    flash.mem[1305] = 8'haf;
    flash.mem[1306] = 8'h42;
    flash.mem[1307] = 8'h01;
    // PC 0x00010508 | WORD 0x0182AF83 | lw t6, 0x18(t0)
    // -> Restore t6.
    flash.mem[1308] = 8'h83; // byte 0 of instruction @ PC 0x00010508
    flash.mem[1309] = 8'haf;
    flash.mem[1310] = 8'h82;
    flash.mem[1311] = 8'h01;
    // PC 0x0001050C | WORD 0x340292F3 | csrrw t0, mscratch, t0
    // -> Swap t0 back with mscratch, restoring original t0 and scratch pointer.
    flash.mem[1312] = 8'hf3; // byte 0 of instruction @ PC 0x0001050C
    flash.mem[1313] = 8'h92;
    flash.mem[1314] = 8'h02;
    flash.mem[1315] = 8'h34;
    // PC 0x00010510 | WORD 0x30200073 | mret
    // -> Return from machine trap/interrupt to mepc.
    flash.mem[1316] = 8'h73; // byte 0 of instruction @ PC 0x00010510
    flash.mem[1317] = 8'h00;
    flash.mem[1318] = 8'h20;
    flash.mem[1319] = 8'h30;

    flash_image_loaded = 1'b1;
end
