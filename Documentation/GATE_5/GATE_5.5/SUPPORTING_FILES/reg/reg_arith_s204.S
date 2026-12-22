.include "user_define.h"
.globl _start
.section .text
.option norvc;
_start:           
                  .include "user_init.s"
                  csrr x5, 0xf14
                  li x6, 0
                  beq x5, x6, 0f

0: la x23, h0_start
jalr x0, x23, 0
h0_start:
init:             
                  li x0, 0x3
                  li x1, 0xfcaca5a2
                  li x3, 0x80000000
                  li x4, 0x2
                  li x5, 0x80000000
                  li x6, 0x0
                  li x7, 0x80000000
                  li x8, 0x0
                  li x9, 0xf52fef85
                  li x10, 0x0
                  li x11, 0xf32e57aa
                  li x12, 0x610342ac
                  li x14, 0xfa53aeeb
                  li x15, 0x80000000
                  li x16, 0x39c555a4
                  li x17, 0xf7cb428a
                  li x18, 0xff3b1e7d
                  li x19, 0x80000000
                  li x20, 0x5
                  li x21, 0x80000000
                  li x22, 0x80000000
                  li x23, 0x83b4f124
                  li x24, 0x0
                  li x25, 0xf4246299
                  li x26, 0xf1b0c120
                  li x27, 0xce5a7fbb
                  li x28, 0xf67815dc
                  li x29, 0xf6f91345
                  li x30, 0xfe6f449f
                  li x31, 0x1b5cbcf4
                  la x2, user_stack_end
main:             and          t0, t1, zero
                  lui          s8, 147951
                  sltu         a1, s5, a5
                  sltu         s6, a7, a5
                  auipc        a5, 499862
                  sub          tp, a1, t3
                  srai         t5, sp, 12
                  sltu         a5, s4, t4
                  slti         t0, s9, -1714
                  add          t4, a2, a3
                  and          zero, s10, zero
                  sltu         a2, a4, s4
                  or           s1, gp, a2
                  slti         t5, a0, 391
                  srai         a0, a1, 10
                  slli         s0, t0, 4
                  sll          t3, a2, ra
                  srai         s5, a0, 23
                  srli         a7, s4, 0
                  slt          s8, s8, s0
                  and          t3, s7, s2
                  slti         s0, s8, -1918
                  ori          t3, s6, 1240
                  sub          a7, s3, gp
                  ori          zero, sp, -1297
                  slti         s2, a6, 1926
                  srl          s1, t1, t3
                  ori          a4, zero, -1468
                  or           s6, t3, t4
                  andi         a6, sp, 1063
                  sltiu        t3, a5, 773
                  sra          t1, t2, s10
                  srli         zero, s1, 18
                  sub          s0, s0, s9
                  sll          t3, s2, s3
                  and          t6, s0, sp
                  slli         ra, a6, 22
                  andi         a4, ra, -448
                  srai         a2, s7, 29
                  lui          s2, 665808
                  ori          a2, s4, -1312
                  ori          s3, sp, -1052
                  andi         s11, ra, 1526
                  sub          s10, t4, t1
                  srai         s2, s9, 13
                  lui          t1, 61991
                  ori          a4, a3, -1113
                  sra          t1, ra, s7
                  srl          s10, t2, a1
                  srli         s3, s9, 27
                  andi         zero, a3, 1968
                  add          t5, a2, t5
                  slli         a2, s1, 13
                  sltiu        s0, s0, 1534
                  ori          a1, s8, 1388
                  sltu         s10, s10, a3
                  add          a4, a0, a1
                  srl          s9, a4, s5
                  xori         s4, t4, 1292
                  xori         ra, t2, 737
                  sub          s3, s7, t6
                  addi         t5, s5, 459
                  xor          a4, t6, a7
                  addi         s6, zero, -2025
                  srai         gp, gp, 7
                  sub          t6, zero, t1
                  add          s2, s4, t1
                  srli         t0, a7, 13
                  sltu         t6, a1, t5
                  slt          s6, t6, a1
                  andi         a4, s0, 1439
                  addi         s11, a3, 1627
                  addi         s4, a3, -331
                  ori          t2, t2, -228
                  sll          s2, gp, t4
                  slli         gp, s2, 23
                  slti         a5, t0, -1592
                  addi         t2, tp, -996
                  andi         t5, s10, -162
                  slt          s9, t0, s8
                  addi         gp, s1, 116
                  and          s4, t4, a6
                  addi         s0, a4, -1009
                  lui          a4, 495726
                  xori         gp, t6, 917
                  sub          a0, t0, s3
                  and          s9, a1, s0
                  sll          a6, t4, zero
                  andi         t1, a5, -131
                  and          a6, tp, s3
                  slt          s9, s10, a4
                  slti         s3, tp, -1580
                  srli         a7, a0, 10
                  sltu         t3, ra, s11
                  nop
                  nop
                  slti         s10, s1, 652
                  slti         s0, s10, -8
                  srli         s3, s6, 29
                  ori          a5, a1, 700
                  and          a1, s4, t4
                  and          zero, a1, t1
                  sltiu        t4, sp, -1670
                  slt          a0, ra, s3
                  nop
                  slti         s3, a7, -178
                  sub          s5, s9, s8
                  sub          s4, a1, t1
                  ori          t2, t0, 356
                  nop
                  srli         s1, a5, 2
                  srli         s0, a1, 13
                  nop
                  slti         t5, a7, 1556
                  sra          s8, s7, t5
                  sltu         s4, s0, s4
                  andi         a5, a0, 1789
                  sltu         s1, s11, t3
                  auipc        t0, 986403
                  srai         s4, s1, 22
                  or           ra, s6, t6
                  or           a6, gp, zero
                  nop
                  ori          t5, a3, 1674
                  xor          zero, gp, t4
                  and          a2, s0, ra
                  srai         zero, t5, 11
                  andi         s2, a0, 212
                  lui          s5, 278423
                  sltiu        t6, a0, 1997
                  slt          s2, s7, a0
                  sltiu        a7, s10, 866
                  sub          a7, a7, s4
                  sll          a7, s8, tp
                  sltiu        a4, t3, 1417
                  sll          t1, t3, a6
                  addi         zero, s9, 942
                  add          t0, tp, s11
                  sll          s1, t1, tp
                  xori         a1, s11, -659
                  slt          tp, s3, a4
                  xori         s5, s2, 1274
                  addi         a2, s4, 414
                  auipc        s2, 104272
                  srl          s5, a7, a7
                  srli         t2, a4, 28
                  slti         s0, t2, 1680
                  slli         a4, s11, 26
                  srl          t4, t4, t1
                  nop
                  add          a2, a6, s5
                  or           s4, s10, t2
                  xor          a7, s1, a6
                  addi         t2, s2, -975
                  lui          a1, 238161
                  lui          gp, 379154
                  nop
                  xor          a1, tp, a0
                  lui          a1, 824357
                  sltiu        t5, a0, 1100
                  add          s10, a6, t3
                  slt          s4, a4, s2
                  sra          t6, t6, t2
                  sltiu        s9, s6, -1776
                  and          gp, s6, t5
                  sltu         gp, a7, s2
                  ori          s0, tp, 813
                  sltiu        ra, s11, -1740
                  sll          s4, a3, s2
                  xori         s4, a2, -1857
                  sra          t1, s7, zero
                  srli         gp, a0, 1
                  add          a6, zero, tp
                  srli         t2, s3, 5
                  and          s1, a6, t3
                  slti         t3, t4, -589
                  slti         s6, a2, 1178
                  slt          s9, s5, s8
                  andi         t1, s11, -1690
                  xor          gp, t3, t6
                  srai         ra, s7, 28
                  auipc        zero, 802824
                  xori         s2, t2, 1199
                  xor          s9, t6, a3
                  srai         s11, s9, 23
                  or           s1, s0, s3
                  slt          s8, a3, a1
                  sltiu        s0, a3, -1728
                  add          s3, a4, a3
                  slt          s8, gp, s5
                  xori         s3, gp, -872
                  srli         a7, s0, 4
                  addi         a4, t0, 62
                  sll          a5, s0, t1
                  xori         tp, t1, 1609
                  xori         a2, s11, -1574
                  srai         t4, t3, 19
                  sll          t3, a1, ra
                  add          s6, a7, sp
                  sltiu        t5, s7, 115
                  or           s2, s8, s2
                  sub          a5, ra, s10
                  xor          s1, s6, s9
                  slli         s2, s7, 31
                  srai         t4, a6, 29
                  andi         t4, s6, -368
                  slli         a7, t6, 4
                  srai         tp, t6, 13
                  addi         s2, s0, 1031
                  xori         s3, tp, 1828
                  xor          a4, zero, t1
                  sltu         s6, t1, zero
                  ori          t0, t2, 1256
                  add          a2, s9, s3
                  sltu         a7, s2, a3
                  add          t5, s0, a6
                  sltu         s11, a0, a5
                  sltiu        s4, t3, 1021
                  sub          a0, s5, t6
                  srl          a0, s9, s7
                  nop
                  srli         s9, tp, 31
                  sll          s5, s0, t1
                  slti         s9, s8, -683
                  sltiu        tp, a3, 600
                  sltiu        t5, a3, -1684
                  xori         a7, s10, -1
                  sltiu        s9, gp, 660
                  sltiu        a5, tp, 1470
                  add          tp, s3, a4
                  addi         zero, t2, 705
                  and          a4, a5, t6
                  auipc        a0, 1018285
                  or           s6, a6, s9
                  andi         s10, t0, 1653
                  srl          a0, a1, t3
                  slti         a2, t3, -1871
                  srli         ra, s7, 18
                  or           a6, s2, t5
                  sub          a5, a1, a1
                  auipc        s10, 223783
                  add          zero, s11, s11
                  or           s3, t4, s10
                  xor          t0, t1, tp
                  nop
                  xori         t0, t4, -1076
                  and          a1, s4, t6
                  srai         t3, gp, 0
                  add          a7, ra, a0
                  sra          s2, tp, s7
                  xor          s5, a1, t3
                  srai         t0, ra, 13
                  sll          t2, gp, s3
                  slt          s3, s8, t0
                  srli         t3, t5, 5
                  ori          t4, t5, -476
                  slli         s11, t4, 27
                  or           s4, s3, t3
                  slti         t1, tp, -749
                  addi         s10, gp, -436
                  addi         s4, zero, 1722
                  add          a0, a6, s0
                  lui          s4, 596254
                  slli         s10, s8, 2
                  slli         t6, a2, 25
                  srai         t4, t4, 20
                  ori          t4, tp, 1676
                  xor          t5, t4, s4
                  andi         s4, s9, -1187
                  ori          s9, t6, 199
                  lui          t6, 684770
                  srli         a0, t3, 13
                  ori          s0, a7, 1492
                  srai         s9, a5, 23
                  xori         t3, a4, 1340
                  sub          s10, a2, s9
                  srl          gp, t1, s5
                  xor          s11, a1, zero
                  andi         gp, tp, -1148
                  xori         a6, zero, 377
                  sltiu        s6, s8, -1833
                  xori         s2, t0, -899
                  xori         a2, a1, 1503
                  addi         t4, t6, -1616
                  auipc        a4, 575762
                  auipc        t2, 879862
                  sub          a1, a5, s11
                  srl          a7, a2, a7
                  lui          s1, 865937
                  sra          s9, a1, s2
                  or           s9, a4, s0
                  add          s4, s1, s0
                  ori          s6, s4, 1061
                  lui          a0, 192550
                  or           a6, a0, s8
                  nop
                  xori         t4, s11, -826
                  auipc        s1, 698359
                  add          a1, gp, a2
                  srai         s11, s4, 3
                  xor          a0, a6, a1
                  slti         a4, a0, 1796
                  srai         tp, gp, 25
                  or           s2, s1, t4
                  andi         tp, s0, 690
                  sra          t0, a3, s2
                  sra          t0, s0, zero
                  ori          t1, a3, 375
                  addi         a4, s10, 1100
                  auipc        s0, 550273
                  lui          s4, 770274
                  and          s0, t0, s6
                  sll          t1, a3, a6
                  srli         s3, tp, 3
                  xori         t0, a3, 163
                  ori          s9, s11, -490
                  lui          gp, 740562
                  lui          a6, 415997
                  and          a1, s1, s1
                  andi         s1, tp, 214
                  addi         t0, s5, 1270
                  add          t4, t6, a0
                  or           s2, s0, s7
                  lui          a1, 133354
                  nop
                  slt          s9, zero, s6
                  nop
                  xori         zero, s1, 431
                  sll          zero, a0, ra
                  slt          t6, t5, t1
                  add          t2, a5, ra
                  slli         t5, a2, 29
                  srl          s8, s4, t1
                  sub          a4, s1, t0
                  sltu         s1, t4, s3
                  and          a2, s4, a5
                  xor          s8, s5, a5
                  sltiu        s3, a5, -732
                  sltiu        a5, a1, -784
                  addi         a1, t5, 1546
                  xor          a5, a6, a0
                  slti         t2, t0, -1301
                  or           a0, a4, a3
                  xor          s3, a0, a1
                  xor          tp, s0, s5
                  add          a7, ra, t5
                  slti         s9, s8, 598
                  slli         a6, s0, 1
                  add          s2, s11, t6
                  addi         zero, sp, 553
                  sltu         s3, a1, a5
                  srli         s1, s10, 9
                  or           s11, s9, a2
                  sra          s0, t2, a1
                  srl          s6, t6, s0
                  xor          a0, a2, tp
                  sltiu        t0, s9, 691
                  slli         s0, t1, 1
                  auipc        a1, 983
                  sltiu        t2, a3, 253
                  srai         t2, a6, 2
                  sltiu        t0, a5, 1474
                  auipc        t0, 11518
                  sltu         a4, a7, t1
                  slt          a0, s6, t5
                  slt          a5, a3, s1
                  nop
                  or           ra, zero, sp
                  nop
                  srai         a5, t3, 24
                  slli         s10, s8, 2
                  srli         gp, a3, 21
                  srai         a1, a5, 1
                  srai         gp, s5, 27
                  add          s6, s7, s3
                  sub          a4, gp, a0
                  srl          zero, t3, gp
                  slti         s3, s0, 475
                  addi         gp, t4, 1395
                  ori          gp, t3, 1728
                  add          s11, s4, a6
                  sub          t5, t4, s4
                  or           s10, s10, a7
                  auipc        a6, 150868
                  srli         a6, s3, 10
                  andi         s4, s1, -992
                  nop
                  slti         s3, s7, -1747
                  nop
                  sub          a6, t1, s6
                  addi         s10, s11, 1747
                  sll          tp, a0, t0
                  lui          s2, 326838
                  xori         s1, ra, -1144
                  or           a1, a4, s10
                  xori         s8, s8, 731
                  add          a1, a4, sp
                  andi         a2, s4, 752
                  sub          gp, t5, gp
                  sltu         s0, a1, s5
                  auipc        zero, 196979
                  srli         s0, t4, 4
                  xor          s0, s7, sp
                  srli         a0, s7, 19
                  xori         a2, sp, -369
                  sll          s4, sp, t3
                  sltiu        t4, t4, -442
                  or           s5, a3, sp
                  sub          s1, s1, s4
                  slti         t3, t3, 2038
                  sll          s3, s1, ra
                  srai         t1, s2, 0
                  and          zero, t5, gp
                  or           t3, s0, t0
                  sltu         t6, tp, s5
                  srai         s3, a0, 0
                  sra          t5, s8, s0
                  sltiu        s6, a5, -1601
                  sltiu        tp, t5, 1403
                  auipc        a2, 540841
                  andi         s4, s1, 1901
                  addi         s0, a2, 1603
                  srli         s9, s9, 5
                  lui          a7, 642714
                  slli         zero, s11, 18
                  or           zero, a7, zero
                  xori         t1, s5, 1617
                  lui          t1, 160943
                  srai         s11, a0, 31
                  andi         gp, t0, -438
                  add          a6, s2, s2
                  srl          t6, s3, a4
                  or           s3, t0, s10
                  auipc        s0, 101294
                  add          a0, a4, a4
                  auipc        t1, 202344
                  srli         s9, a6, 31
                  sra          s8, a4, a6
                  or           s6, a2, s7
                  xori         tp, a5, -87
                  srli         tp, t4, 15
                  sltu         s9, s7, s1
                  sra          s3, s8, t5
                  srai         t1, a4, 12
                  sra          t5, s4, s0
                  slt          s3, t1, ra
                  sltu         s11, t3, sp
                  srai         a4, gp, 26
                  ori          s5, t6, 955
                  sra          t6, s7, a2
                  slt          s4, t1, s3
                  xor          a2, a0, s6
                  srl          s11, a6, t2
                  srl          a5, s2, s6
                  nop
                  sub          a4, sp, s1
                  auipc        a1, 741008
                  and          s9, s8, tp
                  add          a0, s5, a7
                  ori          s11, s6, 1879
                  auipc        a2, 122128
                  xor          s4, s8, a6
                  srai         a5, s6, 16
                  sra          t0, a5, t6
                  and          t3, t6, t6
                  add          s8, t5, s8
                  sltu         t1, a4, a1
                  addi         t4, tp, -1440
                  nop
                  slti         zero, a5, 87
                  slti         a6, a1, 2021
                  sltiu        tp, s10, 1426
                  sll          s6, s3, s1
                  or           ra, t6, t3
                  andi         s3, a6, -1864
                  sll          t3, tp, a5
                  addi         t5, a0, 883
                  slti         s6, t0, -1990
                  add          t1, s1, s5
                  sltu         t1, s6, s6
                  srli         t6, a6, 12
                  slt          s3, a2, t3
                  xor          a4, t5, a7
                  sub          a5, s0, s6
                  and          s8, a4, s2
                  srl          s4, t1, a6
                  slt          a0, ra, t0
                  addi         t1, a4, -512
                  sltu         t0, s4, s5
                  slt          a6, tp, a4
                  and          s11, t4, t6
                  srli         a1, zero, 12
                  srai         s0, t3, 8
                  nop
                  srl          a2, a6, s0
                  sll          a5, a3, s9
                  sltiu        ra, a5, -1793
                  slti         s6, a1, 289
                  lui          zero, 988432
                  auipc        s9, 91811
                  auipc        a4, 177348
                  ori          s9, a4, 1098
                  nop
                  nop
                  or           a4, s6, t3
                  auipc        t6, 696975
                  sltu         s1, s9, s7
                  lui          a4, 155529
                  srai         s8, s2, 5
                  lui          s5, 984236
                  xori         s6, s8, -1756
                  and          a0, a1, t2
                  sltiu        a5, s5, 1739
                  sub          a6, a4, a0
                  xor          s8, t0, sp
                  srli         gp, s6, 10
                  sll          t6, sp, t0
                  slli         s1, t4, 2
                  nop
                  xori         s11, t3, 625
                  slti         s5, s4, 102
                  auipc        t5, 166984
                  srl          a4, a2, zero
                  add          t4, t6, t1
                  auipc        a0, 844743
                  srli         s10, s11, 16
                  slt          a7, s7, s3
                  auipc        s8, 160428
                  xor          t5, a0, t4
                  ori          s8, s10, -641
                  srl          t6, t1, t3
                  sltu         s2, s11, zero
                  and          s3, a4, s8
                  slli         tp, s2, 3
                  sll          t0, s9, s7
                  add          s8, s10, s10
                  srl          t6, a0, a7
                  srl          a0, zero, s8
                  srl          t0, s7, a3
                  auipc        a1, 613845
                  or           a5, t3, a3
                  and          a4, sp, s11
                  srl          s1, t5, a2
                  or           a0, t3, t0
                  sltu         a6, a7, s9
                  slt          tp, t2, s10
                  and          a5, t6, a4
                  sltiu        a5, s1, 716
                  addi         s8, s6, 327
                  slt          s2, s5, s2
                  xor          s4, t2, t1
                  addi         t5, t2, 1964
                  add          s2, t3, s10
                  srl          a1, a4, t6
                  auipc        t3, 581350
                  sub          gp, t3, a3
                  srai         s10, a2, 29
                  add          t1, ra, zero
                  lui          a4, 443638
                  andi         s10, a0, 1699
                  srl          t1, sp, s2
                  andi         gp, sp, -1343
                  sltu         s6, s7, sp
                  xor          s11, s8, a6
                  xor          a6, s7, sp
                  or           a0, t4, s11
                  sub          s1, s4, t6
                  srli         a7, t2, 26
                  srl          gp, s4, a2
                  sltu         zero, s2, gp
                  sltiu        s0, s6, -72
                  andi         t3, a6, 1492
                  sub          ra, s11, s10
                  sltu         zero, s6, t4
                  sub          t0, a6, zero
                  sll          t0, s5, gp
                  xor          a4, s7, s4
                  srl          t0, s2, s3
                  addi         a7, a4, 545
                  sltu         zero, s6, s2
                  sra          t5, s3, s10
                  lui          ra, 830835
                  xori         s11, s4, 87
                  srl          s8, t2, a1
                  slli         a1, s2, 10
                  slli         t4, s2, 23
                  auipc        t5, 589083
                  andi         s0, s0, -1484
                  addi         t4, a3, -758
                  slli         s11, t3, 22
                  sub          a5, a4, s9
                  andi         s3, a3, 1928
                  srli         s10, t6, 12
                  nop
                  auipc        t6, 756441
                  andi         t5, s3, -644
                  and          t2, a7, s2
                  sll          t6, t4, a7
                  srai         a1, t5, 21
                  and          t4, s5, s0
                  xori         t2, t6, 1987
                  ori          t6, a6, -1085
                  srai         a5, a6, 11
                  sub          t0, s8, s5
                  xor          s9, zero, s3
                  sub          a1, s2, s2
                  or           a1, s0, t5
                  srli         gp, s4, 10
                  addi         s10, s7, 279
                  xori         a2, sp, -918
                  sra          s4, s9, t0
                  srl          s4, s4, t0
                  srli         s0, gp, 7
                  sll          a2, s4, t4
                  slt          t5, t6, t4
                  xori         s0, t6, -1694
                  sra          ra, a6, tp
                  sll          s6, a6, s1
                  xori         zero, a3, 1618
                  sll          s1, zero, s5
                  slti         t4, t3, 1734
                  nop
                  srai         a7, t6, 0
                  auipc        gp, 692433
                  lui          s8, 638931
                  srli         a2, zero, 31
                  lui          s4, 418861
                  sltiu        s6, t4, 574
                  srl          s11, a1, ra
                  or           a4, s6, t2
                  sra          s6, a3, a2
                  ori          t6, s1, -473
                  slti         s5, gp, -1561
                  auipc        a4, 728658
                  srli         a5, ra, 16
                  nop
                  auipc        s5, 181131
                  ori          a7, s2, 1321
                  srai         gp, t0, 20
                  or           a7, ra, a4
                  addi         s2, a4, -1749
                  xor          t6, s0, a7
                  srai         t4, s8, 7
                  ori          s1, s4, -1099
                  and          s6, t1, s8
                  addi         gp, a4, -230
                  srai         s5, s9, 30
                  xori         s5, t5, -1508
                  srli         s3, a3, 16
                  xor          s1, s10, s3
                  xor          t1, a0, sp
                  xor          s1, t4, a7
                  srai         s9, s11, 4
                  slli         t6, t1, 13
                  xori         a0, a3, -604
                  srl          s10, t5, s1
                  sltiu        s10, tp, 176
                  sra          s3, s9, tp
                  xori         a1, sp, 1735
                  addi         s6, s10, -591
                  slti         a5, s9, 21
                  add          s0, t2, a1
                  nop
                  xori         a1, gp, -1723
                  slt          a4, t3, t5
                  sub          t2, t6, s7
                  add          t4, s11, t4
                  sra          tp, s7, s5
                  sltiu        s6, s0, -1996
                  srai         t1, s11, 7
                  slli         t6, t5, 23
                  addi         s5, s11, 879
                  nop
                  slt          t5, a5, s9
                  sltu         t3, t0, s6
                  ori          s10, t6, -90
                  xor          a2, a1, tp
                  add          a6, t3, sp
                  sra          t4, t1, s3
                  auipc        s6, 861866
                  sub          t1, s5, zero
                  srl          s10, s2, t0
                  xor          s11, sp, t2
                  xori         t3, t5, -23
                  slt          a1, sp, s10
                  and          a1, s5, t3
                  slli         zero, tp, 3
                  sltu         t0, t1, a3
                  add          t5, a6, zero
                  slt          t4, t3, t1
                  nop
                  sll          s1, a1, t0
                  andi         ra, a7, 736
                  andi         zero, t0, 1512
                  srai         s1, t3, 31
                  srli         a5, zero, 26
                  sltiu        t0, s5, -858
                  ori          a0, sp, -329
                  sltu         a2, a6, t2
                  lui          a1, 1035689
                  ori          s1, gp, 676
                  slt          t3, t4, a7
                  srl          t5, t4, a5
                  sltu         t3, gp, s2
                  srli         t3, tp, 6
                  srl          a6, a2, t5
                  xor          s2, t2, a3
                  sltiu        tp, tp, 1505
                  and          gp, s4, a4
                  lui          s4, 42452
                  sra          tp, s4, a7
                  ori          s1, t0, 18
                  ori          s3, t6, 138
                  and          s5, zero, t4
                  slt          t4, gp, s6
                  slti         t2, a4, 346
                  sll          a6, t1, t1
                  or           a7, s10, s4
                  srl          s0, zero, t6
                  srai         s1, a2, 13
                  add          zero, s7, sp
                  sltu         s3, s1, t5
                  sltu         s4, gp, gp
                  sltu         a7, t5, t6
                  add          zero, t5, s6
                  slli         zero, s8, 24
                  auipc        s0, 247881
                  xor          a4, s0, s7
                  ori          t3, s9, -208
                  sll          ra, s10, tp
                  add          a4, a2, s0
                  srl          s5, s2, a3
                  slt          a4, t3, gp
                  andi         s4, a2, -1705
                  srl          s4, a6, t5
                  nop
                  nop
                  sltu         a0, s7, a6
                  sltiu        s1, t1, -735
                  sub          a5, s7, s10
                  lui          t5, 380546
                  add          t3, s10, s2
                  slt          s5, s5, s5
                  lui          t6, 17172
                  nop
                  xori         s11, t5, 1332
                  xori         t6, s9, 20
                  srli         s0, s4, 12
                  sltiu        s4, t4, 982
                  or           t0, t2, s6
                  srl          t5, ra, ra
                  or           t0, s5, s6
                  xor          s9, a7, tp
                  srl          tp, sp, t6
                  srai         t6, a7, 30
                  srai         t6, ra, 25
                  srai         s1, t4, 11
                  slt          s6, s5, s5
                  xori         tp, t3, 1159
                  nop
                  srl          t5, s4, s10
                  add          a6, t2, s4
                  sra          s9, s11, t1
                  auipc        s8, 75109
                  xori         s5, t3, -1662
                  srai         s9, s5, 10
                  xor          a5, a6, s11
                  sltu         s5, s2, ra
                  nop
                  sltiu        t1, s3, 488
                  add          a5, t3, s0
                  srl          a2, sp, s4
                  xori         s5, t4, -1108
                  srai         s6, gp, 13
                  sra          s1, a4, s0
                  sll          s0, s7, s5
                  addi         a1, t6, 1494
                  slt          a2, a5, ra
                  or           zero, s4, s9
                  sll          s1, s0, s2
                  or           s6, s1, gp
                  sltu         t6, t4, t0
                  ori          a7, a0, 132
                  slti         a0, s10, -945
                  auipc        a6, 213858
                  auipc        a7, 258944
                  sub          s1, s9, s9
                  sltiu        gp, a4, 759
                  sra          s9, s5, s4
                  ori          s9, s2, -428
                  sub          a7, t0, s7
                  auipc        s2, 411905
                  addi         ra, gp, -30
                  slti         s4, a4, -151
                  add          s4, t1, t4
                  srai         s2, s1, 14
                  nop
                  nop
                  xor          t5, s11, zero
                  add          a6, s0, tp
                  srli         a6, t2, 1
                  slti         s5, tp, -1145
                  addi         a2, a4, 261
                  sll          a6, s9, zero
                  andi         s1, zero, -222
                  addi         s4, t4, 1265
                  ori          zero, t4, -77
                  sll          t2, t4, ra
                  sltiu        s1, s4, -64
                  srli         t5, s0, 12
                  slt          s1, s3, a2
                  xori         s1, s1, -1328
                  sra          s11, t1, s1
                  andi         t3, a3, 1945
                  srl          s6, s3, s8
                  srl          s5, tp, a0
                  srli         zero, a4, 23
                  slti         ra, s7, 759
                  xori         a5, ra, -194
                  slti         s0, s2, 211
                  srl          a0, sp, a4
                  xor          s10, a0, a2
                  slt          s3, s10, t6
                  srli         a7, t2, 12
                  or           a2, s9, t5
                  nop
                  xori         t5, zero, 1590
                  add          s0, a4, s9
                  or           gp, a3, sp
                  sra          gp, t1, s8
                  auipc        s1, 9645
                  sub          s5, s5, s3
                  sra          s8, s10, s2
                  sra          s0, t6, t1
                  nop
                  slli         a0, t4, 12
                  addi         ra, t3, -706
                  addi         t5, s9, 1901
                  addi         t4, s5, -1392
                  slti         s11, s6, 1901
                  add          a1, s1, a3
                  lui          t1, 731893
                  srai         s8, t3, 0
                  xor          zero, s7, a0
                  srai         ra, zero, 9
                  sub          t3, a5, a7
                  sll          s5, t5, s9
                  or           s0, t0, s10
                  sll          zero, s9, s7
                  nop
                  slli         s10, tp, 14
                  sub          a6, sp, sp
                  lui          s11, 49569
                  and          s3, a0, s3
                  xori         a2, a4, 1370
                  sltiu        t1, gp, -1198
                  slli         t3, s7, 21
                  and          a5, s2, t2
                  sltiu        gp, gp, -158
                  sra          s1, a0, s10
                  sra          s1, a2, s5
                  addi         s3, zero, -347
                  andi         a2, s11, -579
                  sltu         s2, t5, zero
                  srl          s8, s6, t2
                  srli         t2, a3, 7
                  nop
                  srl          a1, s3, s5
                  add          s5, t3, a7
                  ori          ra, t2, 1645
                  sltiu        t0, t1, 1316
                  lui          s11, 746499
                  auipc        a4, 556768
                  sub          zero, a4, s10
                  auipc        s10, 710380
                  andi         t6, ra, 978
                  add          s9, t4, t5
                  and          gp, s3, s0
                  srl          s1, t4, t1
                  addi         s5, s7, -224
                  sltu         t4, t2, t4
                  srai         s1, a3, 21
                  and          s2, s2, a4
                  auipc        t3, 874740
                  srli         s5, t0, 31
                  srl          a7, s4, a2
                  slti         a0, t2, -1098
                  slti         s8, gp, -2045
                  slt          t3, a5, a4
                  slli         a2, a2, 7
                  xor          s6, t1, s4
                  srli         a0, s0, 8
                  auipc        s10, 1004071
                  sub          zero, s5, tp
                  srl          a1, zero, t0
                  slt          s6, s9, a4
                  slli         s0, s0, 11
                  xori         s0, a3, 925
                  auipc        t3, 704747
                  lui          t6, 273668
                  srli         ra, t5, 10
                  or           s1, s9, s0
                  srl          s4, s8, s1
                  xor          t5, s10, t5
                  srli         tp, a0, 8
                  slli         zero, t2, 11
                  srai         s2, a0, 24
                  sra          a2, t5, a2
                  auipc        ra, 1034858
                  ori          s3, a4, -1625
                  andi         s0, zero, -1706
                  or           s1, a4, t6
                  srl          gp, s11, a1
                  sltu         a2, s4, s4
                  add          s4, s8, t3
                  add          zero, ra, s10
                  add          t2, s1, a1
                  sll          gp, s3, ra
                  andi         t3, zero, -1246
                  slt          t1, s3, gp
                  srai         t1, t6, 19
                  slti         s2, s11, 1703
                  and          t0, s9, sp
                  sra          a1, sp, t2
                  xori         t1, s9, -1351
                  sll          a2, s9, t2
                  sll          t1, t1, a1
                  addi         s5, a3, 545
                  slli         tp, a5, 9
                  slt          s8, t1, gp
                  slt          t5, s0, ra
                  nop
                  srai         a2, t2, 7
                  xor          t5, s11, a5
                  addi         zero, tp, -623
                  sra          t2, ra, t4
                  ori          a5, a6, 1285
                  slt          a1, a1, s2
                  addi         s11, s11, 905
                  slti         ra, a0, 1503
                  auipc        s2, 730911
                  sub          t2, a0, s10
                  auipc        s11, 818926
                  and          s6, t2, a4
                  nop
                  andi         s9, a7, -1442
                  srai         a2, s8, 12
                  xori         a7, a3, 1479
                  sltu         s8, gp, a5
                  slt          a4, s10, gp
                  sltiu        s11, sp, 1959
                  sll          s2, a3, s3
                  andi         a2, t3, 1684
                  and          s5, t5, s7
                  slli         s11, a5, 15
                  slli         t4, gp, 3
                  srl          s0, tp, s10
                  slt          s5, a5, zero
                  ori          a5, a3, 911
                  sll          t3, a6, a3
                  ori          s4, s5, -468
                  srl          t6, a7, t6
                  slt          tp, s8, a3
                  xori         tp, tp, 276
                  sll          s2, ra, t4
                  srai         s10, a0, 20
                  andi         s6, s7, -405
                  add          t2, a6, s2
                  lui          s1, 164621
                  sub          a7, tp, a2
                  sub          t0, t5, s2
                  slli         s6, s0, 2
                  srli         t0, s8, 28
                  and          t2, s8, s8
                  sltu         a1, a3, s10
                  nop
                  srl          s9, t3, t4
                  srli         s9, a7, 14
                  nop
                  slt          t5, s7, s9
                  nop
                  nop
                  sub          s1, a2, a5
                  sll          a6, t2, t5
                  sltu         s6, t4, s11
                  xori         t4, s10, 459
                  or           t6, s3, s3
                  sub          s9, a0, s4
                  addi         a0, s8, -1456
                  srl          a6, t5, s11
                  slli         tp, s11, 22
                  srai         s5, sp, 12
                  sltiu        tp, a1, 1546
                  xor          s9, s6, a2
                  srai         s8, t5, 3
                  sub          a5, s9, s2
                  sltu         a7, a7, a3
                  add          s8, s9, t0
                  and          t1, tp, t6
                  srl          a4, s5, a4
                  la x23, test_done
                  jalr x0, x23, 0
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
