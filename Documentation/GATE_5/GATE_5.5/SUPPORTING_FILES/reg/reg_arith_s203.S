.include "user_define.h"
.globl _start
.section .text
.option norvc;
_start:           
                  .include "user_init.s"
                  csrr x5, 0xf14
                  li x6, 0
                  beq x5, x6, 0f

0: la x24, h0_start
jalr x0, x24, 0
h0_start:
init:             
                  li x0, 0x0
                  li x1, 0x258f0526
                  li x2, 0x4
                  li x3, 0x0
                  li x4, 0x2b14dfca
                  li x5, 0xf3519b3b
                  li x6, 0xf0b47132
                  li x7, 0x7
                  li x8, 0x5
                  li x9, 0x0
                  li x10, 0xd
                  li x11, 0xf806a1be
                  li x12, 0xf8500566
                  li x13, 0xff8f14f3
                  li x14, 0xf5bf0364
                  li x15, 0x80000000
                  li x16, 0x56128204
                  li x17, 0x1
                  li x18, 0x5d1f35e6
                  li x19, 0x80000000
                  li x21, 0xff99d8c
                  li x22, 0x4f2af2a3
                  li x23, 0xd
                  li x24, 0x8
                  li x26, 0x1b40949c
                  li x27, 0x4ae1bf97
                  li x28, 0xf923622d
                  li x29, 0x80000000
                  li x30, 0x8211d186
                  li x31, 0x0
                  la x20, user_stack_end
main:             xor          s6, a5, a4
                  slti         t3, a1, -431
                  sra          a5, s1, t5
                  slli         ra, a1, 16
                  slti         a1, a6, 731
                  addi         a5, t2, -562
                  srli         a1, s9, 10
                  xori         a1, s11, -894
                  sra          s11, a5, tp
                  add          a7, a0, a3
                  nop
                  sltiu        t3, t1, -1224
                  sra          t5, gp, tp
                  nop
                  andi         t4, t3, 450
                  add          zero, s8, t4
                  ori          s11, a4, 893
                  ori          s3, s10, 2019
                  add          a3, t2, s1
                  sub          tp, s10, s0
                  nop
                  nop
                  xor          a1, a6, t0
                  nop
                  xor          s6, t0, ra
                  slti         t0, s8, -1092
                  xor          s5, s6, a2
                  slti         s1, s0, -818
                  ori          s0, s4, -1836
                  auipc        s1, 231149
                  sra          gp, sp, a3
                  slti         s0, t5, 1608
                  sub          s11, ra, s11
                  sra          a1, a0, ra
                  slt          gp, a5, a6
                  srl          s2, ra, sp
                  auipc        s7, 29552
                  sltu         t1, s1, ra
                  and          t1, s2, s8
                  add          a5, ra, ra
                  add          t3, s1, a1
                  sll          s6, t6, s1
                  ori          gp, t0, -1209
                  srli         t6, a2, 5
                  srl          s2, a7, a1
                  ori          sp, s7, -741
                  addi         s3, s9, 1604
                  and          s2, s9, t0
                  slti         a7, a6, 1200
                  add          s2, s0, s10
                  srl          t2, a3, a1
                  xori         a1, ra, -171
                  lui          tp, 792957
                  or           a2, t2, s2
                  nop
                  add          t3, a3, s3
                  srai         a4, t0, 14
                  sll          sp, t6, t6
                  or           s0, s5, s0
                  nop
                  or           s11, t3, sp
                  sra          sp, gp, t4
                  srai         s2, t1, 16
                  andi         zero, ra, -81
                  sra          s3, sp, a3
                  srai         s6, s4, 20
                  srli         s6, zero, 19
                  sltu         t1, s1, s0
                  addi         a2, t0, -1173
                  sll          a2, a4, s9
                  slli         t1, t6, 28
                  auipc        t1, 731187
                  sltu         s3, t2, t1
                  sub          t2, s7, t6
                  add          zero, gp, s7
                  lui          a2, 129887
                  sub          a7, tp, s10
                  ori          t5, a7, -1611
                  xori         ra, t2, 1808
                  xori         s1, s5, -320
                  srl          t0, sp, s9
                  add          s10, sp, a2
                  add          gp, t1, s6
                  sra          s0, s5, s5
                  sll          t1, t2, tp
                  add          t3, sp, s10
                  sltiu        a5, s2, 339
                  sltiu        a5, s6, -345
                  ori          t3, s9, 1524
                  auipc        a3, 894886
                  and          s5, zero, t0
                  sltiu        sp, t6, 1776
                  sll          ra, a7, s7
                  sltiu        a5, t1, 100
                  srli         a2, t6, 9
                  and          zero, s11, s0
                  and          t5, a7, t0
                  slli         gp, a3, 6
                  slt          zero, t0, a4
                  srli         a7, s2, 27
                  sub          a1, s0, s10
                  lui          s11, 522818
                  slli         gp, s0, 18
                  nop
                  sll          a0, s5, s5
                  xor          s1, t5, gp
                  xori         t2, t2, 1187
                  srl          a1, s4, t3
                  andi         t2, sp, 0
                  andi         s11, s0, -1612
                  nop
                  lui          zero, 743113
                  slli         t3, a7, 31
                  sltu         gp, gp, t5
                  or           s5, s4, s3
                  srli         a1, a5, 17
                  sra          gp, t1, sp
                  sltiu        s6, gp, 1533
                  slt          t6, gp, tp
                  slt          s10, sp, a5
                  or           s0, ra, t5
                  sltu         gp, s3, t3
                  sltu         t4, t3, t3
                  sltiu        s7, s5, -153
                  slti         zero, t4, -900
                  sll          a3, s10, s11
                  sltu         t5, s8, s10
                  nop
                  slti         s5, t2, 1716
                  andi         s2, s0, -1224
                  sll          a1, zero, t1
                  add          s10, s0, a2
                  sll          t4, gp, t4
                  xor          a2, zero, gp
                  xor          a7, s10, t4
                  andi         s3, tp, -940
                  srai         t4, s7, 29
                  srli         s11, t2, 2
                  ori          t5, a1, 1125
                  and          a6, a6, s1
                  slti         s5, a0, 993
                  ori          s3, a2, -861
                  and          sp, gp, a6
                  sra          s3, s2, s6
                  slli         s5, a0, 18
                  andi         t0, s3, -1229
                  sltu         a4, t0, sp
                  lui          a6, 667378
                  slli         a1, s6, 4
                  xori         s3, s8, -1303
                  xor          s10, s5, s5
                  auipc        s10, 1045714
                  add          t3, s0, a2
                  slt          t0, a7, a6
                  sub          zero, s8, s5
                  add          t4, a3, t5
                  xor          tp, t5, a3
                  sll          sp, t2, s3
                  lui          s6, 585124
                  slti         s0, a5, -51
                  slt          t4, s8, a2
                  xori         t3, s5, -119
                  xori         s11, s11, -776
                  xori         s3, t6, -544
                  srli         gp, s0, 16
                  andi         s3, s11, 1946
                  addi         a4, a0, 942
                  slli         t0, t5, 8
                  xori         t2, s6, -89
                  lui          a4, 18403
                  andi         gp, s4, 967
                  add          a6, s10, a4
                  nop
                  nop
                  sra          gp, t1, s3
                  lui          s2, 750513
                  srli         t1, s6, 28
                  sltiu        s10, tp, -1594
                  auipc        a2, 1036909
                  lui          t6, 220558
                  slli         s10, t0, 21
                  auipc        a0, 228456
                  sub          t2, sp, s6
                  slli         s3, s7, 14
                  sltu         s0, s11, sp
                  sra          sp, a4, s3
                  xori         zero, s3, -1494
                  xori         s10, t5, -1230
                  slli         gp, a4, 1
                  sub          a1, s4, s9
                  srli         zero, a5, 26
                  slli         t4, a4, 19
                  sltiu        tp, t3, 877
                  sll          t4, s4, s11
                  xor          a0, t5, ra
                  addi         s3, gp, -1089
                  srai         s0, s1, 12
                  slt          s5, a3, s11
                  srl          t2, s6, s10
                  slt          t5, gp, a7
                  xori         t3, a4, 869
                  slt          s6, s5, a3
                  xori         ra, s10, -900
                  addi         t4, gp, 1234
                  or           s5, t6, a0
                  sra          s10, s8, t2
                  sltu         a3, t0, s10
                  sra          a6, a7, a0
                  addi         gp, s11, -1288
                  or           t5, s9, a2
                  slli         t4, s2, 8
                  slli         zero, s7, 5
                  slti         s10, sp, -854
                  nop
                  auipc        a2, 967437
                  sltiu        a1, s5, 1161
                  xori         a2, tp, -1612
                  ori          s5, zero, -1918
                  andi         t4, s4, 1580
                  slt          s0, zero, s6
                  lui          a1, 494197
                  sra          t2, s5, a5
                  auipc        s0, 697061
                  or           t1, t1, s2
                  slti         s2, s1, -1766
                  lui          sp, 1040670
                  srli         s2, s8, 25
                  slt          s5, sp, s4
                  srl          a7, t2, s6
                  sltiu        t4, a4, 1335
                  slli         a0, gp, 15
                  add          s1, t3, s4
                  andi         s6, s6, -139
                  andi         sp, sp, 814
                  add          s3, gp, s8
                  or           a2, a7, s6
                  srl          sp, s3, a2
                  sll          a2, t0, s9
                  nop
                  lui          ra, 256675
                  or           t6, a2, s2
                  nop
                  xor          t4, t5, t1
                  sra          s7, t5, zero
                  slti         t6, ra, -478
                  andi         gp, s9, -1605
                  nop
                  srai         s10, a6, 18
                  and          a1, t5, a3
                  lui          t2, 765505
                  sltiu        s5, s10, -1909
                  srai         s6, s10, 18
                  slti         a5, s2, 352
                  ori          s3, a4, 605
                  addi         s7, s11, 20
                  andi         s10, s7, -1316
                  srli         s7, s0, 28
                  sra          t2, a5, s8
                  slti         t5, s4, 675
                  nop
                  addi         s10, s4, 1005
                  slt          s7, a4, t1
                  srai         a2, t6, 17
                  sltiu        s2, s7, -41
                  slt          s3, s9, zero
                  andi         a4, zero, -433
                  and          a4, a2, s0
                  srl          s11, a1, a2
                  slt          a3, s9, t6
                  slli         s2, tp, 19
                  addi         a3, s9, -84
                  slli         t6, t0, 18
                  slli         t3, t2, 12
                  srai         sp, s7, 16
                  slti         zero, s2, 1627
                  slti         t1, tp, 452
                  nop
                  srl          a7, a5, t3
                  slti         a4, s4, -1946
                  slt          t0, a2, a7
                  add          t6, gp, s11
                  srli         s10, ra, 5
                  and          t5, ra, s2
                  xori         t4, t1, 597
                  nop
                  srl          t4, s9, sp
                  auipc        s11, 57308
                  nop
                  andi         a6, s9, -1315
                  nop
                  or           a6, a1, a7
                  xori         s0, s6, 1373
                  add          s1, a1, s4
                  sltu         s2, t1, s0
                  xor          s6, a2, a0
                  xor          s0, s10, t2
                  srai         a7, a5, 14
                  nop
                  srl          s2, a6, s5
                  ori          s7, t0, 424
                  sltu         a5, s10, s3
                  slli         t5, a2, 4
                  addi         t1, a6, 413
                  srli         s6, t6, 20
                  and          a3, a2, a3
                  sll          t6, s11, tp
                  sll          a3, a0, a3
                  sub          a4, ra, gp
                  xori         a5, a5, 1675
                  or           a1, t0, s10
                  sll          t2, t4, gp
                  sub          s7, t4, tp
                  xori         t2, s0, -725
                  xor          s10, s1, s7
                  sll          t2, s6, t5
                  sltiu        t3, ra, 762
                  sra          t0, s5, t6
                  add          s10, a3, s11
                  xor          s6, a0, s0
                  slti         zero, zero, 1846
                  lui          s0, 141423
                  and          ra, s1, t4
                  auipc        a5, 511736
                  lui          ra, 359868
                  sra          s6, s8, a5
                  addi         s6, zero, -14
                  sltu         t0, s1, s8
                  and          a5, s5, s11
                  auipc        t0, 651093
                  slli         a1, s6, 11
                  and          ra, t4, s1
                  and          gp, s10, s11
                  sub          s2, s2, s10
                  slt          s7, s10, s1
                  xor          t0, a6, tp
                  lui          s5, 632454
                  slti         tp, gp, -1734
                  sub          s2, s2, t0
                  ori          s7, s1, -914
                  and          t4, s4, a7
                  lui          a4, 870705
                  and          a2, s7, s3
                  sra          a2, a0, a3
                  slli         a4, t6, 6
                  sub          a4, s9, a5
                  slti         s0, s2, 1874
                  srai         s1, a5, 13
                  ori          s10, t2, 1962
                  srl          a6, t0, a4
                  auipc        a0, 549676
                  xor          t1, a0, a2
                  slti         t3, s11, -397
                  srli         t5, a4, 2
                  sltiu        s6, s8, 745
                  or           t1, t0, a4
                  and          a7, s11, ra
                  slt          t4, a6, t5
                  addi         a7, a3, -1228
                  sub          t5, a6, a5
                  and          s10, t4, a1
                  nop
                  sll          a5, a4, s5
                  sltu         zero, gp, s5
                  srai         sp, gp, 18
                  add          t2, a1, a4
                  sltu         sp, t1, a0
                  or           a3, t4, a7
                  andi         t5, a2, -73
                  add          s10, gp, ra
                  slti         a3, a5, -844
                  srli         a2, s1, 3
                  or           a3, a3, a6
                  sltu         s11, s5, s0
                  ori          zero, ra, -1376
                  ori          s11, s4, -1725
                  srai         s10, s1, 10
                  srai         s7, s0, 24
                  xor          gp, s4, a3
                  addi         s0, s9, -909
                  lui          s2, 962679
                  slti         t5, a3, 1669
                  auipc        a4, 685579
                  slti         a6, s5, 1126
                  xor          s11, a6, t5
                  nop
                  or           t5, gp, t2
                  sll          t2, s3, s8
                  xor          t4, s6, t4
                  add          a0, s2, t0
                  sub          s7, s9, t2
                  addi         a2, a0, -1126
                  srli         a6, a7, 8
                  srl          s6, t4, s6
                  addi         t2, t5, 1844
                  and          a2, tp, gp
                  auipc        a1, 63848
                  addi         t3, t3, -1563
                  slti         s3, zero, 501
                  addi         t4, a4, -659
                  sltiu        ra, s2, 1929
                  srl          s10, s2, tp
                  xor          a3, s3, s6
                  srl          a5, s2, t3
                  xori         tp, s3, 229
                  and          a0, t6, a4
                  add          sp, s2, s3
                  lui          ra, 384669
                  slt          ra, t5, a7
                  sltu         t5, a6, s9
                  or           t4, t5, ra
                  nop
                  lui          t5, 597084
                  srli         s2, t4, 1
                  sra          s6, gp, s7
                  srl          s7, s8, sp
                  sltiu        t0, s1, -542
                  sub          s10, t0, s1
                  sra          a6, ra, a2
                  slli         a3, tp, 9
                  srai         t1, t0, 13
                  slt          a0, s1, s8
                  andi         t0, a6, -1570
                  and          a1, a2, s0
                  sra          a7, s9, t6
                  srli         s11, a6, 5
                  or           t5, zero, zero
                  andi         ra, s1, -1821
                  slti         t6, sp, 1401
                  slt          a3, s11, sp
                  srai         s2, zero, 20
                  xor          gp, s3, tp
                  slti         a7, s8, 407
                  lui          zero, 796843
                  slti         s6, a2, 386
                  and          s6, a1, t2
                  add          sp, sp, s6
                  nop
                  xor          t6, zero, tp
                  slt          t2, t1, s4
                  addi         s11, t1, -223
                  addi         s5, a5, -1315
                  add          a5, a4, a2
                  lui          t3, 62282
                  srai         s2, s11, 0
                  slli         s2, a2, 14
                  srl          a1, a5, s4
                  auipc        a3, 348516
                  ori          s3, t2, 18
                  xori         s5, a7, -1233
                  sub          t6, t0, s9
                  sub          s1, a2, s1
                  andi         s6, gp, 1034
                  srl          t6, a4, a5
                  slti         a1, t6, 204
                  sub          s11, ra, t4
                  sll          s6, sp, a0
                  ori          a2, s1, 1963
                  ori          a4, t2, 382
                  and          t3, zero, s2
                  srli         s11, ra, 13
                  sub          t6, t4, a2
                  slli         a3, a2, 16
                  sub          t5, t2, s7
                  or           s3, s6, zero
                  slli         gp, s1, 30
                  and          a7, a7, t2
                  or           t2, t2, ra
                  xor          s3, zero, s8
                  srai         s10, t6, 11
                  sra          t0, sp, t6
                  addi         t4, zero, 1579
                  sltu         a5, s3, t3
                  sll          gp, t2, a2
                  auipc        t5, 402938
                  addi         gp, s1, 1497
                  xor          t5, a5, tp
                  xori         t4, s11, -1183
                  andi         a3, a3, -690
                  addi         s5, a1, -878
                  addi         s3, t3, 1913
                  nop
                  srai         zero, tp, 5
                  sltiu        a0, zero, -208
                  srai         a6, s7, 21
                  srai         s11, s4, 8
                  ori          zero, t0, -501
                  sra          s0, a1, a2
                  ori          zero, s2, -1021
                  andi         a0, s0, 1090
                  ori          s3, a3, 1493
                  sub          a3, tp, s10
                  sltiu        t6, t5, -1410
                  xori         sp, a2, -1817
                  add          sp, t0, s4
                  and          a5, t5, s1
                  add          t2, s4, a3
                  sltiu        a2, t1, -429
                  nop
                  srl          t2, a3, s3
                  sltu         ra, s8, a6
                  sll          t2, s3, s3
                  srai         s2, s11, 25
                  slti         gp, s2, 740
                  andi         a1, s2, -1397
                  sra          s0, s1, a4
                  addi         a0, a6, 297
                  slti         a1, s3, 1764
                  ori          s6, t5, -1006
                  slli         s2, t6, 6
                  sra          a4, s2, a2
                  ori          s10, t4, -789
                  and          s0, a1, a6
                  slt          s3, t1, a5
                  srli         tp, t3, 26
                  add          t6, t5, t2
                  sra          ra, s7, sp
                  xor          tp, s7, s1
                  and          t4, a5, gp
                  srl          s1, s11, a0
                  slti         a6, sp, 221
                  slli         t3, s11, 6
                  slti         t0, a2, 701
                  xori         s3, s11, -441
                  xori         t0, t4, 1422
                  sub          a6, a1, s3
                  sltu         a5, a0, t6
                  slti         t6, a5, -351
                  slli         a6, s11, 18
                  srli         zero, a5, 1
                  slti         a1, s2, 1036
                  auipc        t1, 502548
                  xor          s2, ra, a7
                  xori         sp, t2, -1308
                  sra          a3, a1, t0
                  slli         s7, sp, 30
                  slli         a4, t5, 14
                  xori         t2, s5, -603
                  or           ra, t4, s6
                  auipc        s11, 868341
                  and          a7, a6, s0
                  andi         t2, a6, -715
                  sltiu        s3, a6, -1515
                  addi         a2, a1, 2009
                  nop
                  slli         a2, s6, 25
                  or           s1, s1, s3
                  srai         a7, a1, 7
                  xori         s1, s11, 839
                  or           a3, s6, t3
                  add          t1, s2, s5
                  nop
                  addi         t0, s1, -1082
                  xor          a2, s5, s10
                  sltu         a4, s9, s9
                  ori          a3, t4, 1576
                  nop
                  add          t4, ra, t1
                  srli         t2, t3, 23
                  lui          s3, 423255
                  sub          a4, t1, t0
                  and          s5, s3, s4
                  slli         s7, s10, 21
                  xor          t4, s0, t2
                  xori         a4, a4, 161
                  lui          a3, 160371
                  slti         a7, t0, -582
                  slti         s10, a2, 754
                  add          s11, t0, a1
                  srl          a5, s4, t1
                  ori          s11, sp, -1867
                  xori         t5, t4, 1733
                  xori         s7, a4, 1204
                  nop
                  srli         s10, a3, 2
                  srai         a7, a5, 21
                  slt          s11, s8, ra
                  sub          s1, ra, t3
                  sltu         a7, a5, s1
                  addi         a7, t3, 260
                  xori         t3, s5, -2002
                  slt          zero, tp, s4
                  sll          t2, a7, a4
                  nop
                  sltiu        a0, ra, -1960
                  srli         s2, a3, 5
                  slli         s1, a2, 29
                  sltiu        s5, a7, 868
                  sub          zero, t3, s11
                  or           t3, a0, t0
                  srli         s10, a6, 13
                  ori          s11, a7, -1779
                  add          t3, a0, sp
                  ori          ra, s7, -1558
                  and          a6, s1, t0
                  sltiu        s0, s4, -2025
                  lui          a2, 283457
                  srl          s2, a7, zero
                  sll          a1, s9, gp
                  sll          a3, t4, a6
                  slli         s7, a5, 3
                  xori         s1, a7, -1782
                  srli         a2, s8, 19
                  or           t0, s1, t5
                  add          a6, s10, t5
                  sra          a2, gp, s10
                  srli         s7, a5, 28
                  and          sp, t0, s4
                  ori          s1, s8, -973
                  sll          zero, s3, s10
                  and          s0, s6, a7
                  sll          a1, s1, a2
                  sltiu        a5, s8, -165
                  sll          t3, a1, s4
                  slt          s1, s0, s11
                  slli         ra, sp, 21
                  sll          sp, s3, gp
                  sra          t1, ra, s5
                  and          t2, s7, s4
                  slli         a6, a0, 31
                  sll          zero, s11, t5
                  addi         a7, s4, -1035
                  slt          t2, a7, a7
                  or           a2, ra, t5
                  nop
                  slt          s5, s6, a7
                  sra          a1, a1, s7
                  xori         sp, tp, -777
                  sltiu        zero, t4, 1023
                  lui          t1, 246814
                  slt          zero, s7, t3
                  slti         s6, a3, -824
                  xori         t4, tp, 1442
                  lui          t5, 709769
                  srai         a1, t5, 14
                  slti         t0, gp, 1757
                  slti         s0, tp, 525
                  xori         a3, s4, 78
                  lui          s1, 33423
                  sll          a5, s0, a7
                  ori          t5, t0, 846
                  lui          t6, 633781
                  auipc        t5, 854626
                  nop
                  slli         t1, t6, 11
                  add          s6, a7, sp
                  srl          zero, t0, s6
                  sra          s7, s6, s11
                  nop
                  or           a7, zero, s9
                  slti         s11, s9, -1687
                  sra          s7, gp, s4
                  srl          t4, t4, zero
                  slli         tp, s10, 11
                  srli         t4, s0, 21
                  and          a1, s2, sp
                  slt          t1, a4, a2
                  nop
                  sub          s11, s7, s1
                  srai         a0, s5, 2
                  xori         t0, s11, 1949
                  andi         a6, gp, -1655
                  sltu         a6, t3, gp
                  xori         t1, sp, 633
                  srai         s3, s1, 19
                  xor          t5, a5, a3
                  srai         zero, a3, 21
                  lui          t0, 100351
                  xori         s5, s10, 1164
                  sltu         t2, s4, a0
                  xor          ra, t1, s9
                  ori          a5, s11, 426
                  sra          a4, t3, a0
                  srai         t1, s0, 31
                  xori         ra, a0, 1751
                  sltu         a4, s9, a4
                  ori          a7, s0, -1734
                  auipc        s11, 637845
                  nop
                  slli         s7, a6, 8
                  slt          a7, t3, s8
                  sltiu        gp, t2, 46
                  sra          a3, a4, a3
                  srl          a6, s6, t2
                  slti         t5, a5, -88
                  auipc        t5, 710395
                  sll          tp, a3, s11
                  lui          tp, 149429
                  sltu         a2, a7, zero
                  lui          s7, 725486
                  and          s0, s10, tp
                  nop
                  add          t6, a0, t4
                  sub          a5, s1, zero
                  sltiu        s0, s1, -602
                  lui          s11, 39435
                  ori          sp, sp, -342
                  slli         a4, a2, 1
                  sub          s7, a5, a4
                  lui          a6, 239975
                  xori         t6, s0, -246
                  andi         s1, a7, -264
                  sll          a7, s10, s0
                  add          t3, zero, t4
                  nop
                  sll          a1, s6, s10
                  xori         a0, a1, 1682
                  addi         s10, t4, -1315
                  srli         t5, s8, 11
                  lui          s11, 523122
                  or           ra, a7, a7
                  lui          s1, 531788
                  add          zero, s9, s6
                  slt          a1, s1, s11
                  lui          a3, 155899
                  srai         a0, a2, 17
                  nop
                  srl          s10, s6, a0
                  sub          a6, s3, s11
                  srli         a3, s10, 9
                  srl          t4, t3, t1
                  sub          t1, s11, gp
                  ori          s5, t1, -1382
                  add          t6, a6, a6
                  ori          ra, a6, -954
                  srli         t6, s8, 10
                  sra          a0, s9, ra
                  slli         s2, t1, 25
                  xor          t4, a0, t6
                  slti         a6, tp, -1821
                  srl          t6, a2, s6
                  auipc        s6, 258689
                  auipc        t5, 105866
                  sltu         a6, a7, a6
                  lui          s10, 680906
                  sub          t6, t1, gp
                  or           t6, s2, a5
                  sra          t4, s7, sp
                  sltiu        s3, a5, 2043
                  xori         t6, a4, 734
                  auipc        t0, 486034
                  ori          s1, s6, 140
                  slt          s5, a1, t0
                  sub          a7, t6, s11
                  srli         a6, zero, 3
                  lui          t6, 414484
                  add          s2, t0, t1
                  sra          s2, a5, s7
                  lui          s7, 117873
                  xor          gp, a6, zero
                  xor          sp, a1, s6
                  slti         s3, t6, 1462
                  ori          a5, s11, 1623
                  auipc        a1, 667577
                  slli         gp, s2, 20
                  sll          s1, s0, s1
                  xori         gp, s4, -1274
                  xor          t0, a1, s7
                  slli         t2, ra, 4
                  slti         s10, t3, -1420
                  slli         s1, s10, 11
                  srai         a2, s9, 13
                  andi         zero, ra, 1173
                  nop
                  ori          t1, s3, 96
                  xori         sp, a0, -427
                  sll          tp, s5, a0
                  slti         s6, s3, 933
                  xor          t1, a0, s5
                  sltiu        a0, a2, -2040
                  add          t0, s5, sp
                  add          a5, s6, s2
                  and          t6, tp, zero
                  auipc        a4, 741833
                  xori         t3, a0, 1463
                  add          tp, t2, s3
                  sll          a0, s8, ra
                  add          tp, zero, zero
                  lui          gp, 138071
                  sltu         s5, a3, a6
                  srai         sp, t6, 1
                  andi         t5, s2, 872
                  auipc        a1, 597966
                  addi         t1, a5, 1665
                  ori          t5, a7, -1673
                  slti         a5, s0, 1286
                  andi         ra, s7, 952
                  slli         s10, s8, 15
                  sltiu        t4, a3, -1478
                  auipc        t1, 700796
                  andi         t2, tp, -1268
                  auipc        tp, 429678
                  sub          a7, t6, a7
                  sra          a4, a0, ra
                  srai         a5, s9, 25
                  sltu         s2, s10, s4
                  sltu         t4, s4, s1
                  slt          s7, s1, t4
                  sll          a4, a6, a6
                  or           gp, t3, t4
                  xor          ra, a7, s0
                  addi         s10, zero, -649
                  slti         t3, gp, -1802
                  slti         s5, t4, 409
                  and          a2, a3, s7
                  lui          s5, 853606
                  add          t0, s8, a5
                  auipc        a6, 869373
                  nop
                  sltiu        a5, s5, -1669
                  sll          tp, t5, gp
                  lui          t5, 968675
                  srl          s5, s6, s1
                  slt          s7, s2, t5
                  srl          t4, t1, t2
                  xor          a7, s2, s6
                  addi         s3, a0, -646
                  xor          a1, t6, t2
                  slli         t1, a4, 24
                  xori         a0, t0, -1172
                  slti         zero, s2, 1415
                  srl          a1, t3, t5
                  slti         s3, s10, 79
                  andi         a7, a1, 1447
                  addi         gp, t3, -1916
                  srai         s6, a7, 7
                  slli         sp, t3, 7
                  xori         t1, tp, -555
                  sll          zero, tp, a2
                  xori         s1, a3, -146
                  nop
                  addi         tp, t5, 859
                  sub          a6, a1, tp
                  sltu         s11, t4, a1
                  srl          t6, a5, s7
                  sra          a6, s6, s1
                  auipc        t2, 784359
                  sltu         s6, a5, a5
                  nop
                  lui          tp, 964789
                  slt          s1, a5, t0
                  slt          s0, sp, s7
                  sltu         t5, a5, a6
                  sra          t3, a6, s4
                  xor          t4, s0, a1
                  sra          s3, s0, s4
                  srl          s10, ra, s6
                  addi         tp, s0, -321
                  auipc        a4, 173566
                  sra          a6, zero, s8
                  andi         a2, a3, -568
                  sll          s11, s1, s0
                  nop
                  addi         t1, t3, 1488
                  auipc        gp, 713671
                  slti         t2, s3, 968
                  sll          s2, t5, zero
                  sub          s0, a6, ra
                  sub          t5, a3, a7
                  srai         t1, s11, 29
                  lui          s0, 316001
                  and          t5, a5, t2
                  and          a5, a4, t6
                  or           s6, s4, t2
                  or           sp, s1, s5
                  addi         s11, s6, -968
                  slli         t4, a0, 17
                  xor          s11, s10, s1
                  sltiu        t4, t5, 87
                  sltiu        a7, a2, -466
                  sll          s10, t3, s1
                  nop
                  sub          s6, a7, s9
                  slli         t2, s1, 9
                  slli         zero, a6, 19
                  nop
                  srli         a3, a5, 4
                  or           t6, t6, gp
                  sll          a2, s4, a2
                  slli         t6, t3, 19
                  ori          a3, a7, -513
                  auipc        s2, 863030
                  srai         gp, t1, 28
                  addi         s1, zero, -817
                  lui          s5, 651195
                  add          t5, t2, a1
                  slti         ra, ra, 1433
                  andi         s0, s7, -1131
                  and          t3, t5, gp
                  xori         s6, s0, -1025
                  sra          a5, s1, a6
                  xor          a6, s5, s0
                  xori         a4, t1, -1964
                  and          sp, t0, s7
                  sra          a1, s2, zero
                  slt          a2, s11, s7
                  add          sp, a6, a5
                  lui          t0, 1007236
                  xor          s0, s5, gp
                  srli         t1, a3, 7
                  sltiu        s10, t3, -394
                  sltiu        a0, s4, 1072
                  or           a2, gp, s4
                  srai         tp, t3, 0
                  slli         t5, s11, 6
                  srl          s7, s9, s6
                  sll          a4, a3, t6
                  addi         gp, s5, 1882
                  ori          s6, t1, -1499
                  sub          sp, a7, gp
                  srl          s3, a2, t6
                  or           sp, t5, gp
                  slt          sp, s2, s1
                  sltiu        a3, a5, 1738
                  auipc        s2, 795717
                  lui          s6, 658892
                  andi         t6, t3, 1493
                  sltu         t5, s11, t5
                  xori         a2, s3, 597
                  sra          ra, sp, a2
                  srli         ra, a2, 5
                  slli         ra, t5, 2
                  addi         a6, a0, 1491
                  sll          a0, sp, ra
                  sltiu        s2, t0, -641
                  srai         a5, a3, 12
                  srai         s1, sp, 16
                  slti         a6, s1, 166
                  nop
                  slli         s11, s0, 4
                  sltu         zero, tp, t0
                  addi         s3, s9, 998
                  addi         s0, a3, -1659
                  ori          t4, s0, 240
                  srli         t4, t6, 18
                  nop
                  xori         t2, s5, -1673
                  add          s5, s1, gp
                  sltiu        t2, a7, -820
                  sltu         a2, t2, s3
                  srl          s10, tp, t1
                  sra          t5, sp, s5
                  xori         t0, s11, -767
                  srai         a4, a7, 0
                  xor          a2, a4, gp
                  slt          sp, a4, s2
                  add          a3, zero, t1
                  slt          s1, s1, s1
                  add          t2, a7, t5
                  srli         gp, ra, 16
                  sub          tp, s3, s9
                  srl          a1, a2, s5
                  sub          a4, a7, a2
                  slt          a0, a0, tp
                  lui          a2, 96575
                  srl          s11, t4, a6
                  slti         s5, a1, -1628
                  addi         a1, ra, -789
                  sltiu        s10, t0, -634
                  slt          t2, s2, t1
                  srai         s11, a0, 11
                  slt          a0, a7, t0
                  ori          t5, zero, 1404
                  sll          t3, a6, t3
                  auipc        a2, 414997
                  sltu         a3, t2, gp
                  and          a7, s1, s9
                  srl          s0, a6, s10
                  srl          s2, sp, s2
                  or           t6, gp, gp
                  slti         t4, t2, 266
                  auipc        s3, 694113
                  srli         s0, t5, 4
                  sll          a6, t2, zero
                  slt          a7, t2, t1
                  sll          s0, a0, zero
                  sll          s0, a3, gp
                  sra          a7, t2, s11
                  lui          a0, 675378
                  srl          ra, a0, s5
                  sltu         t1, t1, ra
                  slti         sp, a5, 587
                  srli         t0, zero, 26
                  addi         t3, t1, -481
                  slt          s2, a3, s5
                  sra          gp, zero, s9
                  slli         a4, t3, 27
                  xor          zero, a0, a2
                  addi         t5, ra, 1064
                  sub          sp, sp, t6
                  slti         a2, gp, -276
                  sub          a4, t1, s8
                  sra          s2, s4, s10
                  sltiu        a0, s11, 1755
                  slli         ra, s9, 12
                  lui          a1, 595584
                  ori          s0, s9, -1638
                  nop
                  sltiu        tp, zero, -956
                  xori         a4, s6, -1838
                  sub          s5, a6, s4
                  la x24, test_done
                  jalr x0, x24, 0
test_done:        
                  li gp, 1
                  j write_tohost
write_tohost:     
                  sw gp, tohost, t5

_exit:            
                  j write_tohost

instr_end:        
                  nop

.section .data
.align 6; .global tohost; tohost: .dword 0;
.align 6; .global fromhost; fromhost: .dword 0;
.section .user_stack,"aw",@progbits;
.align 2
user_stack_start:
.rept 4999
.4byte 0x0
.endr
user_stack_end:
.4byte 0x0
