// Compact real-peripheral interrupt-before-ADD SPI boot image.
// Corrected so mepc=0x00010058 points directly to the ADD instruction.
// No RTL force/deposit. No CLINT programming. PLIC priority registers untouched.
// Expected equal-priority claim order: GPIO ID1 -> UART0 ID3 -> SPI ID5.
// Main/demo words = 25, handler words = 6, total payload words = 31.
localparam integer FLASH_IMAGE_WORDS = 31;
localparam [31:0] FLASH_IMAGE_CRC = 32'h29e6732e;
localparam [31:0] IRQ_DEMO_ADD_PC = 32'h0001_0058;
localparam [31:0] IRQ_DEMO_DONE_PC = 32'h0001_0060;
localparam [31:0] IRQ_DEMO_HANDLER_PC = 32'h0001_0064;

initial begin : preload_irq_before_add
    flash_image_loaded = 1'b0;
    #1;
    // Header bytes 0..3: BOOT_MAGIC = 0x32335652 ('RV32')
    flash.mem[0] = 8'h52;
    flash.mem[1] = 8'h56;
    flash.mem[2] = 8'h33;
    flash.mem[3] = 8'h32;
    // Header bytes 4..7: payload word count = 31
    flash.mem[4] = 8'h1f;
    flash.mem[5] = 8'h00;
    flash.mem[6] = 8'h00;
    flash.mem[7] = 8'h00;
    // Header bytes 8..11: load address = 0x00010000
    flash.mem[8] = 8'h00;
    flash.mem[9] = 8'h00;
    flash.mem[10] = 8'h01;
    flash.mem[11] = 8'h00;
    // Header bytes 12..15: entry address = 0x00010000
    flash.mem[12] = 8'h00;
    flash.mem[13] = 8'h00;
    flash.mem[14] = 8'h01;
    flash.mem[15] = 8'h00;
    // Header bytes 16..19: CRC32/ISO-HDLC payload = 0x29E6732E
    flash.mem[16] = 8'h2e;
    flash.mem[17] = 8'h73;
    flash.mem[18] = 8'he6;
    flash.mem[19] = 8'h29;

    // ----------------------------------------------------------------
    // 25-word main/demo sequence + 6-word common interrupt handler
    // ----------------------------------------------------------------
    // PC 0x00010000 | WORD 0x100015B7
    // -> GPIO base = 0x10001000.
    flash.mem[20] = 8'hb7;
    flash.mem[21] = 8'h15;
    flash.mem[22] = 8'h00;
    flash.mem[23] = 8'h10;
    // PC 0x00010004 | WORD 0x00100213
    // -> Constant 1 for GPIO/SPI control.
    flash.mem[24] = 8'h13;
    flash.mem[25] = 8'h02;
    flash.mem[26] = 8'h10;
    flash.mem[27] = 8'h00;
    // PC 0x00010008 | WORD 0x0045A823
    // -> Enable GPIO0 interrupt delivery.
    flash.mem[28] = 8'h23;
    flash.mem[29] = 8'ha8;
    flash.mem[30] = 8'h45;
    flash.mem[31] = 8'h00;
    // PC 0x0001000C | WORD 0x0045AC23
    // -> Enable GPIO0 rising-edge detection.
    flash.mem[32] = 8'h23;
    flash.mem[33] = 8'hac;
    flash.mem[34] = 8'h45;
    flash.mem[35] = 8'h00;
    // PC 0x00010010 | WORD 0x10003637
    // -> UART0 base = 0x10003000.
    flash.mem[36] = 8'h37;
    flash.mem[37] = 8'h36;
    flash.mem[38] = 8'h00;
    flash.mem[39] = 8'h10;
    // PC 0x00010014 | WORD 0x00200313
    // -> UART IER value 0x2 = THRE interrupt enable.
    flash.mem[40] = 8'h13;
    flash.mem[41] = 8'h03;
    flash.mem[42] = 8'h20;
    flash.mem[43] = 8'h00;
    // PC 0x00010018 | WORD 0x00662223
    // -> Enable UART0 THRE interrupt.
    flash.mem[44] = 8'h23;
    flash.mem[45] = 8'h22;
    flash.mem[46] = 8'h66;
    flash.mem[47] = 8'h00;
    // PC 0x0001001C | WORD 0x100026B7
    // -> SPI peripheral base = 0x10002000.
    flash.mem[48] = 8'hb7;
    flash.mem[49] = 8'h26;
    flash.mem[50] = 8'h00;
    flash.mem[51] = 8'h10;
    // PC 0x00010020 | WORD 0x0046A823
    // -> Set SPI CLKDIV=1.
    flash.mem[52] = 8'h23;
    flash.mem[53] = 8'ha8;
    flash.mem[54] = 8'h46;
    flash.mem[55] = 8'h00;
    // PC 0x00010024 | WORD 0x0046A023
    // -> Start SPI transfer; DONE raises IRQ.
    flash.mem[56] = 8'h23;
    flash.mem[57] = 8'ha0;
    flash.mem[58] = 8'h46;
    flash.mem[59] = 8'h00;
    // PC 0x00010028 | WORD 0x100087B7
    // -> PLIC enable register base = 0x10008000.
    flash.mem[60] = 8'hb7;
    flash.mem[61] = 8'h87;
    flash.mem[62] = 8'h00;
    flash.mem[63] = 8'h10;
    // PC 0x0001002C | WORD 0xFFF00393
    // -> All-ones value for PLIC enable mask.
    flash.mem[64] = 8'h93;
    flash.mem[65] = 8'h03;
    flash.mem[66] = 8'hf0;
    flash.mem[67] = 8'hff;
    // PC 0x00010030 | WORD 0x0077A023
    // -> Enable PLIC source IDs; priorities remain untouched.
    flash.mem[68] = 8'h23;
    flash.mem[69] = 8'ha0;
    flash.mem[70] = 8'h77;
    flash.mem[71] = 8'h00;
    // PC 0x00010034 | WORD 0x10206537
    // -> PLIC context-0 threshold base = 0x10206000; claim/complete is +0x4.
    flash.mem[72] = 8'h37;
    flash.mem[73] = 8'h65;
    flash.mem[74] = 8'h20;
    flash.mem[75] = 8'h10;
    // PC 0x00010038 | WORD 0x00010437
    // -> Build upper part of trap-handler address.
    flash.mem[76] = 8'h37;
    flash.mem[77] = 8'h04;
    flash.mem[78] = 8'h01;
    flash.mem[79] = 8'h00;
    // PC 0x0001003C | WORD 0x06440413
    // -> x8 = 0x00010064 = trap handler.
    flash.mem[80] = 8'h13;
    flash.mem[81] = 8'h04;
    flash.mem[82] = 8'h44;
    flash.mem[83] = 8'h06;
    // PC 0x00010040 | WORD 0x30541073
    // -> Set mtvec to compact handler.
    flash.mem[84] = 8'h73;
    flash.mem[85] = 8'h10;
    flash.mem[86] = 8'h54;
    flash.mem[87] = 8'h30;
    // PC 0x00010044 | WORD 0x00500093
    // -> ALU operand A: x1 = 5.
    flash.mem[88] = 8'h93;
    flash.mem[89] = 8'h00;
    flash.mem[90] = 8'h50;
    flash.mem[91] = 8'h00;
    // PC 0x00010048 | WORD 0x00400113
    // -> ALU operand B: x2 = 4.
    flash.mem[92] = 8'h13;
    flash.mem[93] = 8'h01;
    flash.mem[94] = 8'h40;
    flash.mem[95] = 8'h00;
    // PC 0x0001004C | WORD 0x00B21393
    // -> x7 = 0x00000800 = mie.MEIE.
    flash.mem[96] = 8'h93;
    flash.mem[97] = 8'h13;
    flash.mem[98] = 8'hb2;
    flash.mem[99] = 8'h00;
    // PC 0x00010050 | WORD 0x30439073
    // -> Enable machine external interrupt.
    flash.mem[100] = 8'h73;
    flash.mem[101] = 8'h90;
    flash.mem[102] = 8'h43;
    flash.mem[103] = 8'h30;
    // PC 0x00010054 | WORD 0x30046073
    // -> Enable global mstatus.MIE.
    flash.mem[104] = 8'h73;
    flash.mem[105] = 8'h60;
    flash.mem[106] = 8'h04;
    flash.mem[107] = 8'h30;
    // PC 0x00010058 | WORD 0x002081B3
    // -> ADD/resume instruction: x3 = x1 + x2 = 9.
    flash.mem[108] = 8'hb3;
    flash.mem[109] = 8'h81;
    flash.mem[110] = 8'h20;
    flash.mem[111] = 8'h00;
    // PC 0x0001005C | WORD 0x0035A023
    // -> Write result 9 to GPIO_OUT.
    flash.mem[112] = 8'h23;
    flash.mem[113] = 8'ha0;
    flash.mem[114] = 8'h35;
    flash.mem[115] = 8'h00;
    // PC 0x00010060 | WORD 0x0000006F
    // -> Final loop.
    flash.mem[116] = 8'h6f;
    flash.mem[117] = 8'h00;
    flash.mem[118] = 8'h00;
    flash.mem[119] = 8'h00;

    // ---------------- common external-interrupt handler ----------------
    // PC 0x00010064 | WORD 0x00452A03
    // -> PLIC claim; expected IDs 1,3,5.
    flash.mem[120] = 8'h03;
    flash.mem[121] = 8'h2a;
    flash.mem[122] = 8'h45;
    flash.mem[123] = 8'h00;
    // PC 0x00010068 | WORD 0x0045AA23
    // -> Clear GPIO0 sticky IRQ status.
    flash.mem[124] = 8'h23;
    flash.mem[125] = 8'haa;
    flash.mem[126] = 8'h45;
    flash.mem[127] = 8'h00;
    // PC 0x0001006C | WORD 0x00062223
    // -> Disable UART0 THRE IRQ source.
    flash.mem[128] = 8'h23;
    flash.mem[129] = 8'h22;
    flash.mem[130] = 8'h06;
    flash.mem[131] = 8'h00;
    // PC 0x00010070 | WORD 0x0006A023
    // -> Clear SPI DONE/IRQ source.
    flash.mem[132] = 8'h23;
    flash.mem[133] = 8'ha0;
    flash.mem[134] = 8'h06;
    flash.mem[135] = 8'h00;
    // PC 0x00010074 | WORD 0x01452223
    // -> PLIC completion with claimed source ID.
    flash.mem[136] = 8'h23;
    flash.mem[137] = 8'h22;
    flash.mem[138] = 8'h45;
    flash.mem[139] = 8'h01;
    // PC 0x00010078 | WORD 0x30200073
    // -> Return to mepc.
    flash.mem[140] = 8'h73;
    flash.mem[141] = 8'h00;
    flash.mem[142] = 8'h20;
    flash.mem[143] = 8'h30;

    flash_image_loaded = 1'b1;
end
