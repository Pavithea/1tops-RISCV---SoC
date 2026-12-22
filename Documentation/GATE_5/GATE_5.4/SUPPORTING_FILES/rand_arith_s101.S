.include "user_define.h"
.globl _start
.section .text
.option norvc;
_start:           
                  .include "user_init.s"
                  csrr x5, 0xf14
                  li x6, 0
                  beq x5, x6, 0f

0: la x8, h0_start
jalr x0, x8, 0
h0_start:
init:             
                  li x0, 0x9
                  li x1, 0xebce354c
                  li x2, 0xdcf65108
                  li x3, 0x0
                  li x4, 0xf9e35d56
                  li x5, 0x80000000
                  li x6, 0x1ce9aed3
                  li x7, 0x9f7a499c
                  li x8, 0x0
                  li x9, 0x4151446d
                  li x10, 0xe35a6e0e
                  li x11, 0xa7db1f8c
                  li x12, 0x0
                  li x13, 0xfc3f3012
                  li x14, 0x80000000
                  li x15, 0xfeb64e07
                  li x16, 0x80000000
                  li x17, 0x0
                  li x18, 0xf10915e1
                  li x19, 0x76a9ca7b
                  li x20, 0x2c32409d
                  li x21, 0xf
                  li x23, 0x0
                  li x24, 0xf3e8ceab
                  li x26, 0x9
                  li x27, 0x80000000
                  li x28, 0x3
                  li x29, 0x80000000
                  li x30, 0xf954fb5a
                  li x31, 0xb8fa2af2
                  la x22, user_stack_end
main:             srli         t1, a4, 9
                  sub          s8, s10, s6
                  sltiu        a6, s1, 1951
                  andi         a6, t1, 1065
                  sra          s1, t0, a3
                  andi         s2, a6, 2028
                  add          zero, zero, s7
                  or           a1, s10, t4
                  nop
                  slt          tp, a5, a5
                  addi         gp, s1, -538
                  srai         t2, s0, 11
                  srli         a2, t1, 28
                  srli         t0, a3, 22
                  sltiu        t6, s8, -53
                  slt          sp, t6, tp
                  lui          a5, 982966
                  andi         s11, zero, -2048
                  sra          tp, t0, gp
                  sll          t5, tp, s5
                  sltu         s4, a3, s5
                  sub          t1, a0, a1
                  slt          a6, gp, s2
                  sub          a2, a4, t5
                  or           a4, sp, t1
                  add          t4, t2, t4
                  sltiu        gp, s4, -212
                  add          t3, a5, t3
                  auipc        gp, 652093
                  srai         s2, ra, 10
                  srl          t6, s5, s8
                  sltiu        ra, s9, -1606
                  sra          t6, a0, a4
                  and          t2, s1, a1
                  srai         a6, t1, 6
                  ori          a7, s11, -798
                  ori          s5, sp, -1864
                  slti         s4, s2, 1974
                  sra          s1, zero, a7
                  sltu         sp, ra, a4
                  xor          s4, t1, a5
                  slti         gp, a5, -1382
                  xori         s10, s6, 1183
                  slli         zero, s9, 3
                  or           t2, a7, s11
                  and          a6, s4, s7
                  auipc        t0, 989433
                  and          t4, gp, ra
                  sub          a2, a4, s4
                  xori         t5, sp, -935
                  sub          t2, t5, a7
                  nop
                  srli         t0, ra, 26
                  xori         s2, sp, 590
                  slti         a6, s11, 2017
                  xori         s2, s7, -1274
                  or           s7, a2, a3
                  add          a3, s2, gp
                  lui          s1, 709221
                  srai         a3, t4, 18
                  srai         gp, a6, 19
                  andi         t0, a1, -1864
                  auipc        s3, 388658
                  nop
                  addi         sp, a1, -1655
                  slt          s11, tp, t4
                  ori          s11, a2, 327
                  slt          s10, a7, a7
                  sltu         a2, s7, s11
                  addi         t3, sp, -129
                  or           a5, zero, s5
                  sll          s3, a7, ra
                  sra          t1, zero, a7
                  ori          t6, tp, 187
                  lui          s1, 1038739
                  add          s7, t1, zero
                  add          tp, a0, t5
                  auipc        s3, 1045482
                  lui          a7, 1041190
                  nop
                  nop
                  slt          a5, a5, a1
                  or           t4, s6, t0
                  andi         s1, s5, -353
                  auipc        tp, 758397
                  add          a5, s8, a2
                  slti         s10, s3, 1424
                  sra          t3, s2, t0
                  sltiu        a5, t2, 233
                  andi         s1, s2, 204
                  lui          gp, 196299
                  addi         t6, a6, -907
                  slt          t0, s7, a1
                  sra          a3, s0, t4
                  sub          gp, sp, ra
                  and          a0, a1, s3
                  slt          a5, s2, s2
                  or           t5, s10, s6
                  srai         t3, gp, 18
                  ori          s4, s6, -565
                  andi         a3, t1, 151
                  srli         a5, t5, 0
                  xor          a4, t0, t2
                  or           a6, s3, a5
                  srli         s7, gp, 22
                  add          s3, a5, a6
                  sub          t3, s8, s11
                  srl          sp, t4, s1
                  ori          t3, tp, -1164
                  lui          s11, 455728
                  xor          s4, a5, ra
                  andi         s10, t6, -1693
                  auipc        a5, 1028601
                  srl          t1, t1, a3
                  add          s4, zero, s5
                  auipc        s3, 980761
                  and          sp, t5, tp
                  slt          s10, zero, t0
                  srli         tp, t5, 31
                  addi         a7, gp, 1822
                  sltu         t3, s11, t0
                  or           s1, s9, t3
                  or           a5, s5, s6
                  nop
                  srai         t5, t4, 8
                  auipc        s7, 512257
                  srl          s10, t0, a2
                  srl          t1, a4, a5
                  nop
                  slt          gp, a3, s3
                  slti         sp, s7, 154
                  slti         a5, s5, -1581
                  and          a1, t4, s2
                  sra          s2, s6, a2
                  ori          zero, a1, 727
                  sltu         s10, a7, a0
                  add          a1, t2, s11
                  or           a1, t6, t0
                  sub          t2, ra, t0
                  sltiu        tp, t6, 1448
                  srli         a5, a0, 14
                  andi         sp, s9, 976
                  nop
                  slli         t3, zero, 18
                  nop
                  srai         a5, a2, 12
                  sra          t3, s5, s10
                  slti         tp, s1, 1980
                  nop
                  auipc        t1, 1002699
                  sltu         s3, s1, s3
                  sub          tp, s5, s5
                  slt          s1, s3, s3
                  srl          zero, a1, s3
                  add          a7, a3, s0
                  addi         tp, a6, 1742
                  xor          s1, zero, sp
                  addi         a7, s10, -989
                  add          t4, s6, t5
                  xori         s11, sp, -651
                  addi         a1, s0, 1925
                  and          a2, s3, s0
                  sltu         tp, a5, s9
                  xori         s3, a2, 1530
                  srl          s7, s3, a4
                  srai         a6, a0, 18
                  addi         a5, a0, -1672
                  srli         ra, s8, 12
                  srli         zero, s11, 17
                  ori          s3, s11, -317
                  sll          ra, a6, t4
                  sub          s5, t4, t2
                  sltiu        s3, t0, 1235
                  slti         s3, a7, 1589
                  andi         s7, gp, 1802
                  ori          t6, s6, -464
                  xor          s4, s9, t2
                  sll          t0, s10, s6
                  sub          t4, a6, s3
                  addi         sp, sp, -884
                  and          t0, s2, zero
                  nop
                  auipc        a4, 1038472
                  srai         t0, s1, 13
                  sra          s2, a4, a7
                  sll          a3, a6, s1
                  and          a2, sp, a6
                  lui          t3, 1044518
                  ori          t2, t3, -1055
                  and          s3, t1, a3
                  slli         s11, sp, 24
                  add          t1, zero, s3
                  and          s10, t5, ra
                  auipc        s3, 488313
                  add          a7, t4, t3
                  slli         t5, s1, 21
                  and          s7, s4, a7
                  ori          sp, tp, 663
                  srl          s4, t3, s0
                  xori         s11, t6, -537
                  srai         a6, t2, 1
                  or           a4, sp, t2
                  or           a7, s5, s2
                  and          s11, tp, s5
                  add          s4, s0, a5
                  slli         ra, s6, 26
                  srai         a1, s3, 15
                  sltiu        a4, ra, -27
                  sltiu        a3, s7, -419
                  srl          a5, t4, s0
                  slt          t3, t4, a2
                  slti         t2, a5, -88
                  xor          s8, a2, a1
                  slli         s7, t3, 24
                  sra          s4, t4, zero
                  srli         ra, tp, 30
                  nop
                  srli         a1, s0, 9
                  nop
                  andi         s3, gp, 168
                  srai         ra, s2, 16
                  and          s4, s5, sp
                  ori          t3, a3, 1034
                  sltiu        t6, s1, 1457
                  slti         a3, s5, -1732
                  srl          a0, s1, tp
                  nop
                  sub          a1, s2, s3
                  ori          t4, s10, 1230
                  auipc        gp, 766035
                  or           t3, s4, a4
                  slti         t5, s1, 1013
                  srli         a5, gp, 15
                  slti         zero, t6, -727
                  srli         a7, s11, 28
                  sll          a0, a2, s9
                  xori         s5, a7, -171
                  slt          zero, s10, s9
                  slli         a6, s2, 21
                  auipc        a2, 769411
                  and          a7, zero, t2
                  srli         ra, s2, 28
                  auipc        tp, 389674
                  sltu         zero, tp, t6
                  slti         t3, sp, -1422
                  sll          s4, s10, a1
                  addi         s8, s5, 5
                  sra          s8, s5, s4
                  add          sp, s7, s5
                  srai         s7, s6, 30
                  slli         s7, a0, 3
                  and          zero, t1, a0
                  addi         a0, a5, 1597
                  srli         a5, t2, 11
                  sltiu        gp, t3, 346
                  srli         gp, t0, 14
                  srai         t4, zero, 1
                  slti         s11, a7, 2020
                  or           a1, t5, ra
                  ori          s8, t2, -612
                  sra          s1, tp, t5
                  add          t2, s0, t0
                  srai         t2, ra, 20
                  sra          t5, sp, ra
                  ori          s2, t3, 1575
                  lui          t3, 423771
                  sra          s11, a1, t0
                  slt          s11, t3, gp
                  srai         a4, s8, 19
                  addi         t5, ra, 0
                  or           s10, a0, t2
                  slt          s11, s8, t4
                  or           s1, gp, a6
                  slt          s4, s2, zero
                  and          a0, s10, s11
                  slt          t5, t3, a4
                  addi         s3, a6, 1941
                  slti         s11, gp, 354
                  srli         s1, t6, 15
                  slti         a4, a4, 1868
                  slti         s5, s9, 388
                  lui          t2, 1041689
                  sll          t6, a5, ra
                  sltu         t2, t3, a0
                  nop
                  slti         t3, gp, 825
                  slti         s3, t3, 961
                  sltu         s10, t1, t3
                  xori         s2, t3, 1289
                  sltu         s10, gp, zero
                  sub          zero, s0, a3
                  lui          a2, 981484
                  slti         a2, s9, -1262
                  andi         tp, t4, 657
                  and          a6, sp, gp
                  sltiu        a7, a6, 1144
                  slli         a4, s2, 18
                  add          t2, s5, t1
                  xor          a4, t0, zero
                  srli         s5, s9, 23
                  andi         sp, t2, 1377
                  sll          s4, sp, t5
                  addi         t0, a7, -1674
                  lui          s2, 1045399
                  sub          a3, s4, s8
                  lui          a0, 945850
                  sra          a2, t3, a1
                  sub          gp, s11, a7
                  and          t4, s0, a6
                  or           s11, t4, t6
                  xori         gp, s4, -1450
                  add          ra, zero, t4
                  addi         t5, a7, 599
                  slli         a7, s8, 22
                  sll          t2, a0, s1
                  sltu         tp, a0, ra
                  slli         t1, gp, 18
                  andi         a7, s7, 86
                  sra          s5, a3, s2
                  srl          a7, a0, s0
                  and          s3, ra, t1
                  srai         s10, a3, 13
                  srli         a7, s5, 31
                  lui          ra, 1013790
                  lui          s4, 784653
                  srai         a3, s1, 3
                  slli         s11, s3, 28
                  sll          ra, t5, a7
                  slt          a4, t0, t0
                  or           t2, s4, t5
                  sub          s10, a0, t6
                  sub          a5, s7, t5
                  sll          s4, t4, a0
                  sra          a3, s3, a3
                  lui          s7, 1047581
                  sra          a1, s7, a6
                  sub          t4, s11, a2
                  addi         sp, a2, 1198
                  srl          s1, a5, tp
                  slli         a1, s0, 31
                  srli         a5, t3, 3
                  addi         a2, t2, -237
                  ori          a6, sp, -1195
                  slli         a6, tp, 5
                  addi         tp, s7, 1625
                  srli         t6, a1, 2
                  srai         s3, zero, 24
                  sub          a0, s5, s10
                  ori          a4, a1, 1198
                  andi         gp, gp, -804
                  slt          t3, ra, s5
                  slt          a3, a5, a5
                  srl          t3, s9, s11
                  lui          a3, 1047415
                  slli         s3, s0, 6
                  sltiu        t4, s11, 110
                  slti         t0, tp, -761
                  srli         s3, t0, 8
                  slti         a1, s4, -1689
                  or           a7, a7, t0
                  xori         s8, t0, 189
                  lui          s4, 964421
                  ori          a7, s6, 367
                  and          t4, s1, zero
                  srli         s1, ra, 29
                  nop
                  sub          s10, s0, t2
                  slli         tp, a5, 7
                  sltiu        s1, t6, 1619
                  nop
                  add          a3, a0, s10
                  lui          t1, 881617
                  srli         ra, tp, 27
                  xori         s11, a1, 1786
                  add          t0, sp, t4
                  sltu         a3, s2, s6
                  sub          a5, s1, t2
                  xori         s4, s7, 783
                  slt          s5, s4, a6
                  sra          s11, s8, zero
                  nop
                  and          sp, t0, tp
                  srl          t4, a5, t4
                  lui          s2, 521198
                  sra          a3, s5, s3
                  sltiu        t3, a2, 488
                  slli         s8, s11, 25
                  sll          s5, a1, t0
                  or           a7, s8, a4
                  slt          s11, t6, s11
                  xori         a6, tp, 1205
                  srl          s3, t4, zero
                  add          t1, s2, a3
                  xor          s1, s0, tp
                  xori         t0, a6, 1211
                  sll          s2, s2, t3
                  slli         s10, ra, 10
                  srli         t0, s7, 17
                  and          s7, t0, s11
                  lui          t6, 588183
                  sub          a7, a2, t5
                  ori          t3, s2, -141
                  ori          a2, s4, 815
                  sltu         s11, s8, s1
                  slti         s10, a0, -1150
                  slt          t5, a3, s5
                  nop
                  sltu         a6, s9, s2
                  add          t2, s0, tp
                  sll          tp, a0, s2
                  lui          a5, 718086
                  andi         a2, a4, -1375
                  sub          gp, s3, s8
                  add          t2, s0, s9
                  or           a6, s9, a4
                  lui          s3, 522620
                  and          t1, a6, zero
                  add          tp, zero, s4
                  xor          a1, a3, a6
                  srai         t6, t1, 14
                  sltiu        s2, a6, 1439
                  sltu         s1, a7, t1
                  sltu         s1, s4, a5
                  ori          s11, s1, -122
                  sub          a6, s10, s7
                  or           s8, s7, s0
                  srai         a6, s1, 3
                  or           s4, a2, gp
                  auipc        ra, 1014309
                  slti         a4, a3, -1199
                  nop
                  addi         t2, t4, 147
                  andi         t4, t6, 1140
                  lui          t5, 719455
                  or           s10, s6, zero
                  sll          t5, t2, s6
                  slt          a6, s2, s9
                  and          a0, a3, zero
                  or           a1, s0, sp
                  auipc        s10, 1047434
                  sll          t4, a3, a0
                  andi         ra, s9, -1213
                  sub          t3, s9, ra
                  slt          a4, s10, a7
                  sll          ra, t0, s4
                  nop
                  nop
                  slli         t6, s11, 29
                  slt          t2, t2, s0
                  slt          a6, s10, zero
                  slt          a6, t2, t4
                  and          s1, s9, sp
                  add          s2, a2, s3
                  srl          s3, a5, t0
                  add          a5, s11, a7
                  sltiu        s7, s8, 1536
                  xori         zero, s10, 535
                  xori         gp, t2, -204
                  xori         s1, t0, 1350
                  xor          t3, ra, a4
                  slti         s3, s4, 1374
                  srli         a1, s4, 11
                  lui          s3, 454904
                  auipc        s7, 1044611
                  xori         t6, t3, 1517
                  add          t2, s9, s8
                  nop
                  sltu         s1, a1, t0
                  ori          a5, sp, -1033
                  or           s7, t2, a0
                  slt          a0, ra, t1
                  and          t2, gp, t6
                  sub          a6, a0, t5
                  sll          a3, s11, t3
                  slli         s5, s4, 10
                  add          a4, a5, s3
                  addi         s11, t5, -1453
                  sltiu        zero, s10, -1779
                  srli         sp, s4, 4
                  auipc        a2, 1015559
                  srli         s5, t4, 13
                  sltiu        t5, s1, 9
                  slt          s10, s2, ra
                  addi         s8, t5, -952
                  or           a3, a0, s6
                  slt          a2, t4, t2
                  sll          s10, s1, a2
                  srl          sp, ra, tp
                  srl          t2, t3, s2
                  srai         a0, t4, 27
                  sltiu        a1, a1, 2013
                  sll          s1, a6, s0
                  auipc        s8, 1045050
                  slt          t5, t2, gp
                  slli         gp, t0, 13
                  sltu         a4, a2, sp
                  and          t5, s4, a5
                  andi         sp, t5, 455
                  srl          gp, zero, sp
                  sltu         t5, s9, s6
                  xor          ra, a4, a0
                  sll          a7, t4, t6
                  slli         a2, s8, 11
                  srl          s5, s6, tp
                  nop
                  slt          t3, a4, s9
                  add          a2, a1, t6
                  or           zero, t6, s8
                  add          s11, s3, s10
                  addi         sp, s0, -835
                  add          t1, a1, s2
                  xor          a7, ra, s0
                  add          t2, s9, a3
                  sltiu        a4, t3, -1494
                  lui          gp, 767801
                  xor          a7, s6, sp
                  srli         a0, s1, 14
                  sub          s2, s0, a7
                  andi         gp, s10, 1246
                  addi         ra, a4, 967
                  sltu         sp, t0, t4
                  lui          t0, 1031669
                  sltu         a1, s9, gp
                  sltu         t4, a0, s11
                  add          s10, t3, a3
                  addi         s11, a3, 1308
                  lui          zero, 864282
                  sll          t1, a2, a2
                  sll          a2, t6, ra
                  xori         a3, a7, -302
                  sltu         s5, t4, s6
                  slli         t4, t2, 19
                  ori          t3, a7, 355
                  srli         t1, a1, 22
                  xor          t5, t6, t0
                  srai         s2, s0, 1
                  sltiu        t1, a5, -1140
                  xori         a0, s3, -417
                  addi         ra, tp, 748
                  sub          tp, s6, s10
                  srl          s3, s10, s6
                  and          t4, a7, a2
                  add          a7, a2, s10
                  andi         s2, a6, -1961
                  lui          s2, 749019
                  auipc        s3, 766009
                  and          s11, ra, s4
                  srl          s11, s8, a5
                  slli         t0, t0, 9
                  lui          a5, 1047341
                  sltiu        tp, t6, 339
                  srai         a3, ra, 30
                  add          a7, t0, a6
                  slli         gp, t0, 26
                  and          a0, t2, t0
                  slli         s5, zero, 20
                  auipc        t3, 452288
                  sltiu        a0, s4, 1825
                  srl          t5, a0, gp
                  slti         a6, s1, -677
                  sll          ra, t3, t0
                  andi         zero, t1, -880
                  ori          t3, a5, -453
                  sltiu        zero, t4, -1471
                  or           a0, t3, a4
                  slti         zero, s9, -1088
                  lui          a1, 959085
                  srli         s11, s11, 26
                  slt          t2, a5, a3
                  sltu         a6, gp, s11
                  andi         s5, s3, 594
                  sltu         ra, a6, s3
                  xori         a2, s8, -60
                  sub          t4, s1, s7
                  ori          s7, a6, 1816
                  sltiu        t0, s11, -713
                  srli         a6, a4, 13
                  xori         s5, s6, -1658
                  srli         s5, s1, 13
                  nop
                  auipc        a6, 488413
                  and          a7, s7, zero
                  sub          a1, a5, t4
                  sll          s1, a7, gp
                  slt          s4, s6, s11
                  addi         t5, s2, 450
                  srai         t1, t0, 29
                  sll          t3, s7, s6
                  slli         t5, a3, 10
                  xor          s7, tp, s8
                  sub          s4, t5, sp
                  add          s2, a2, t5
                  sltu         ra, t3, zero
                  srai         s5, a7, 9
                  ori          ra, s4, 286
                  xor          s7, ra, t1
                  ori          zero, s3, 565
                  srli         s1, s4, 9
                  ori          t2, zero, -708
                  sub          sp, s6, a0
                  auipc        t4, 278367
                  xor          t4, t1, s5
                  andi         a6, t5, -624
                  slli         zero, s3, 28
                  srl          s8, s9, t4
                  sltu         t1, a1, ra
                  add          s2, t3, s3
                  lui          s4, 1047834
                  or           a7, s0, tp
                  sll          tp, sp, s1
                  add          s1, s2, t3
                  sll          t4, s5, t2
                  addi         t5, sp, 1474
                  slt          s4, s0, t6
                  ori          a2, s1, 558
                  or           s2, t6, t0
                  and          t4, t4, tp
                  sltiu        s5, ra, -489
                  and          s7, s6, t3
                  or           a0, a2, a5
                  sltu         t6, s11, a2
                  or           t0, s11, a4
                  or           s3, ra, gp
                  slt          t1, s0, s0
                  sltiu        s10, sp, -1832
                  slti         t2, gp, 1961
                  add          a7, s9, sp
                  slti         a6, a0, -1962
                  sltiu        s10, s6, 1153
                  lui          s8, 522028
                  and          t5, a6, t6
                  xori         ra, s1, -420
                  addi         a7, a6, -630
                  slti         zero, s2, 1574
                  srli         s3, a3, 24
                  xori         s11, a0, -1048
                  sltiu        s7, s6, -536
                  slli         s5, t5, 11
                  auipc        t2, 865195
                  slti         sp, s11, 1248
                  add          t0, s2, t3
                  slt          a6, a3, a0
                  slli         s10, t5, 27
                  lui          a5, 1039293
                  sll          s3, s0, tp
                  nop
                  sll          s2, a3, a6
                  slti         ra, a7, -640
                  srai         s10, tp, 1
                  lui          a4, 442895
                  addi         t2, s5, -1468
                  xori         a0, s8, 1477
                  srai         s3, ra, 13
                  add          gp, a3, a6
                  srai         t2, a3, 22
                  auipc        a2, 893511
                  srl          ra, s9, tp
                  xori         s2, s10, -848
                  andi         a0, sp, 1038
                  srl          s8, t3, sp
                  srli         t0, s0, 8
                  slli         a6, s0, 26
                  nop
                  sll          s8, s2, s3
                  addi         a2, a3, -1741
                  addi         s2, a3, -1640
                  xor          gp, s6, a4
                  slti         a1, sp, -559
                  slli         t1, s8, 13
                  sra          t2, s0, s1
                  andi         a6, s0, 808
                  lui          a7, 1032148
                  sltiu        s1, t6, 669
                  andi         t1, s11, 1286
                  xori         zero, t5, -1335
                  slli         t5, s8, 28
                  slt          a6, a7, a3
                  lui          t1, 1043671
                  addi         a5, zero, 1598
                  ori          a4, s6, 1110
                  andi         a1, a5, 871
                  andi         t6, s0, 83
                  srai         s11, s9, 7
                  sltu         a3, s8, a5
                  lui          s3, 239730
                  lui          zero, 930961
                  sltiu        s8, s9, -877
                  nop
                  auipc        s11, 749613
                  add          s7, sp, t2
                  xori         a3, a0, 1060
                  xori         s5, s8, -1467
                  sra          a2, a5, t4
                  sltu         t4, t3, s10
                  add          s10, tp, t3
                  lui          s1, 996462
                  ori          a7, a2, 503
                  srai         t5, s4, 21
                  add          a5, t4, s8
                  slti         gp, sp, 930
                  xor          gp, s7, s2
                  ori          t0, a5, -581
                  sltu         s3, s10, a6
                  sub          t1, t1, a7
                  ori          s7, t5, -666
                  andi         t1, a2, 145
                  xor          sp, s1, sp
                  slli         s4, s10, 29
                  xori         sp, a1, -610
                  sll          s10, s6, ra
                  lui          s10, 966222
                  sra          a4, s6, s10
                  sub          t3, a5, t2
                  sub          s1, t4, s10
                  andi         a4, a6, -81
                  slli         gp, s9, 17
                  sltu         s1, s3, a2
                  nop
                  auipc        t0, 452344
                  xor          s3, a4, a1
                  slt          tp, gp, s6
                  srai         t1, a4, 5
                  sltu         t2, ra, gp
                  addi         sp, zero, -1953
                  and          a2, a0, s5
                  lui          s11, 767252
                  slt          s1, s9, a4
                  slli         tp, t4, 8
                  add          a4, a1, s6
                  addi         s3, sp, -377
                  auipc        a7, 1030058
                  slti         s10, s3, -1146
                  or           s7, s7, s1
                  lui          a4, 1040922
                  add          zero, t0, t3
                  or           a2, t2, s11
                  and          t4, a1, s6
                  slti         a7, a2, -301
                  srli         sp, s9, 23
                  sub          sp, a4, tp
                  lui          s8, 779847
                  auipc        a0, 1045423
                  sltu         t6, s7, sp
                  sub          a2, tp, s6
                  auipc        a4, 1044900
                  xori         sp, t1, -921
                  lui          t2, 1047973
                  andi         t4, s10, 1247
                  andi         s2, a3, 943
                  slt          t4, s0, s5
                  add          zero, s7, t4
                  slt          s3, t2, s9
                  andi         a5, a2, 1665
                  add          a6, a6, s1
                  srai         t5, t0, 31
                  and          t2, a6, t2
                  xori         s1, s11, -810
                  slt          sp, s11, gp
                  slt          gp, gp, tp
                  auipc        s5, 1039406
                  sub          s8, s5, a1
                  sub          s10, zero, t5
                  sltiu        s1, t5, 1979
                  addi         a5, zero, 293
                  slt          s10, t2, s5
                  lui          zero, 1045355
                  slti         s8, s4, 40
                  andi         gp, t5, -1743
                  lui          s7, 456184
                  sltiu        a0, a7, 1626
                  lui          zero, 507786
                  sub          a7, a1, a7
                  slli         a1, tp, 25
                  auipc        gp, 1047482
                  xori         a2, s0, -1012
                  xor          a1, t4, t2
                  slt          s8, tp, t0
                  srai         t2, t5, 2
                  lui          s7, 653884
                  srli         t6, a1, 28
                  add          s4, t0, s1
                  xor          t4, s6, s1
                  lui          a1, 518135
                  nop
                  add          a1, a4, t1
                  sltu         t0, gp, s8
                  lui          a4, 1030933
                  srli         t0, a0, 17
                  sub          t0, t5, s11
                  sra          a3, s10, t6
                  auipc        a5, 1047909
                  ori          a7, s10, 1999
                  nop
                  slli         a7, s5, 6
                  addi         a4, t5, 1130
                  srl          s8, t3, s2
                  srai         s10, a1, 31
                  slt          sp, gp, gp
                  xori         sp, a5, 1404
                  ori          t3, a1, -406
                  srli         s7, t6, 23
                  sub          a3, a3, t2
                  xor          a7, s10, a4
                  srai         s1, zero, 22
                  and          t0, t0, t6
                  andi         tp, ra, 992
                  nop
                  auipc        ra, 979631
                  addi         s2, t6, -1698
                  sltu         a5, s7, s9
                  srli         a4, a7, 7
                  slt          s2, a6, t6
                  sra          t6, t2, s0
                  addi         t3, s6, 1399
                  xor          a4, zero, s3
                  and          a1, t3, s10
                  srli         ra, sp, 30
                  nop
                  sra          a3, a4, s0
                  sub          t3, t4, a6
                  addi         a1, s0, -692
                  sltiu        s7, s8, -2013
                  and          a1, t3, s8
                  xori         t3, a5, -435
                  sra          ra, t6, a4
                  sub          s10, s11, a0
                  addi         s10, s7, -132
                  auipc        s7, 474720
                  srai         a3, zero, 13
                  slli         a1, t4, 13
                  nop
                  srl          t3, s6, s10
                  nop
                  srai         a5, s7, 24
                  add          s11, a2, a5
                  srli         t3, s1, 2
                  slli         tp, a1, 7
                  srl          tp, s10, tp
                  lui          sp, 338436
                  addi         t4, a4, 1982
                  sub          t5, s3, s2
                  srai         a0, t1, 16
                  andi         a7, t3, -640
                  srl          s2, s10, s1
                  slli         s8, s9, 0
                  add          tp, s6, s4
                  nop
                  xori         s5, a2, 822
                  xori         gp, a4, -767
                  srai         t1, t6, 28
                  slti         t0, gp, -330
                  slti         a5, s2, -98
                  nop
                  sltiu        s5, a5, 1604
                  slt          t6, s2, a0
                  sll          s1, a0, t6
                  slt          t5, t4, zero
                  and          s3, s4, s7
                  or           sp, a7, s11
                  slti         t1, a4, 210
                  sll          tp, s8, a3
                  sra          s1, zero, a1
                  sra          tp, tp, a1
                  srai         s4, ra, 13
                  sltu         tp, a1, s8
                  and          a1, a0, t6
                  srli         s10, s0, 6
                  slt          s11, a0, s4
                  andi         s2, s1, 346
                  sltiu        t0, a6, 990
                  xor          a4, t5, t2
                  add          s8, a0, t0
                  srli         s7, t6, 12
                  or           gp, s0, ra
                  auipc        zero, 679600
                  srl          a0, t1, gp
                  srl          a4, t5, t5
                  slli         a0, s10, 9
                  slti         a1, s0, -1422
                  slli         t6, a2, 22
                  srli         a5, t5, 17
                  ori          s4, gp, -304
                  sra          a4, t0, t4
                  lui          zero, 1048436
                  andi         t3, t1, 1570
                  auipc        s4, 742780
                  andi         ra, s11, -18
                  srli         a7, s10, 13
                  sltiu        s3, t1, -911
                  andi         t0, a4, -1643
                  sub          s8, sp, s6
                  or           t6, t1, gp
                  sll          a3, s0, s9
                  andi         ra, sp, 396
                  srli         t0, t4, 13
                  or           s3, tp, s10
                  or           t4, t1, s11
                  slti         zero, t0, -106
                  sltiu        a6, s8, -1128
                  andi         s3, gp, -396
                  add          s2, a7, s9
                  ori          t3, ra, -1656
                  slt          gp, gp, s7
                  addi         zero, a2, -1719
                  lui          gp, 997951
                  lui          a6, 1042448
                  slli         a0, ra, 30
                  srli         s2, t5, 26
                  auipc        t3, 1001599
                  sub          s11, tp, s0
                  sltiu        s11, t3, -647
                  and          gp, a5, s0
                  xori         a1, s7, 1238
                  and          s1, t6, s5
                  sra          a7, a3, a7
                  or           t3, a0, t6
                  ori          s1, s8, 1867
                  sub          t0, a4, a4
                  slt          tp, t5, a7
                  xori         a2, t2, 1922
                  xor          s5, t4, s2
                  sub          t4, a7, zero
                  srl          t2, s0, sp
                  sltiu        s5, a3, 1173
                  sll          s2, a7, a2
                  and          s3, a1, t3
                  andi         t1, s2, 449
                  auipc        t0, 898679
                  ori          s4, s2, -710
                  ori          s4, a4, 214
                  srl          tp, s6, s6
                  auipc        a1, 1037701
                  xori         a0, s9, -1383
                  nop
                  slti         t0, a0, 1146
                  sltu         zero, t4, t6
                  addi         s5, s1, -259
                  sltiu        t0, t2, -1281
                  or           s1, a0, a3
                  and          s7, sp, s6
                  addi         t1, s6, 884
                  sra          sp, t6, s10
                  lui          s7, 982633
                  andi         s4, s3, 1612
                  xori         s2, a6, -617
                  sll          s7, s4, t6
                  andi         zero, s3, -198
                  srai         s7, s11, 4
                  sll          t5, a1, s8
                  srli         s2, s10, 6
                  addi         s5, s1, 615
                  add          a0, a6, ra
                  xor          s1, s10, s1
                  xor          s5, t2, zero
                  and          t4, s10, s5
                  auipc        t2, 1044529
                  slt          s11, s10, a3
                  sltiu        gp, s11, -1106
                  sll          a7, s5, s9
                  slli         a1, gp, 3
                  srai         a1, t1, 26
                  sltiu        a6, a3, -754
                  slt          t0, a3, t3
                  sub          a2, t2, tp
                  nop
                  lui          t0, 1039162
                  and          s5, t6, s10
                  or           t3, ra, s9
                  sub          t3, s8, s10
                  sltu         s3, s3, a0
                  xor          sp, a4, a4
                  sra          ra, a3, t4
                  slti         s10, zero, 1007
                  slli         s4, gp, 16
                  srai         a3, s4, 26
                  srai         ra, s7, 2
                  addi         gp, s1, -859
                  andi         s10, s3, 1140
                  slt          t4, a6, t6
                  sub          a2, s8, a3
                  and          s2, s9, s7
                  sltiu        s4, t6, 1722
                  xori         t4, gp, 1718
                  xori         s7, t5, 221
                  srai         a6, a4, 21
                  srl          a2, zero, s10
                  and          s5, s3, t2
                  srl          t0, sp, s6
                  slti         a2, gp, -135
                  sra          t5, s3, t3
                  xori         a7, s6, -1941
                  add          a4, a5, s1
                  sra          a7, a0, a6
                  xori         t0, a2, -2013
                  slt          tp, t4, s2
                  addi         a1, t6, -795
                  sra          a2, s4, s3
                  auipc        a2, 1045336
                  srli         a4, s11, 30
                  sltiu        a5, a1, -584
                  xor          t2, s2, t0
                  nop
                  or           t2, a0, gp
                  or           a7, sp, tp
                  sltiu        a6, a0, 2044
                  slli         a4, a6, 16
                  sub          s7, t3, t4
                  xori         t4, a5, 521
                  sll          s11, t2, t2
                  add          s8, t3, zero
                  auipc        a2, 1046876
                  nop
                  xor          s2, t2, t0
                  sra          a5, a0, s11
                  srli         ra, s1, 26
                  ori          a2, ra, 1530
                  andi         s8, s7, -213
                  sub          a1, s0, zero
                  ori          t2, s4, -1421
                  lui          s1, 390107
                  slli         s4, gp, 29
                  xor          s1, t0, t1
                  srl          s2, a3, s5
                  srai         t3, tp, 12
                  sub          s11, t4, t1
                  or           a3, t1, s6
                  xor          t3, t4, gp
                  and          ra, ra, t0
                  xori         tp, s7, 1142
                  slli         a1, a2, 31
                  sltu         t5, a1, s2
                  ori          s2, ra, 746
                  srai         s1, gp, 30
                  sltiu        s3, a0, 351
                  auipc        t4, 463595
                  slli         s1, t0, 1
                  slti         t6, s8, -523
                  add          s1, a5, a3
                  sub          s10, s2, s6
                  addi         t5, s5, -283
                  slti         a1, s3, -1227
                  sll          tp, s4, sp
                  or           ra, a7, s7
                  srli         s7, s10, 28
                  sltu         s1, t1, s3
                  addi         t5, t2, -225
                  and          a0, s11, t1
                  slli         a7, a3, 16
                  srl          s7, a2, s10
                  or           tp, t0, a2
                  auipc        s10, 912333
                  nop
                  xori         a3, s2, -1934
                  andi         a5, a2, -360
                  sll          a7, s3, a1
                  or           a3, s4, ra
                  auipc        tp, 1031902
                  sra          t3, s5, a5
                  nop
                  add          t6, a1, zero
                  lui          ra, 1026106
                  xori         t3, a3, -434
                  sltiu        t4, s11, -192
                  sltiu        t2, t6, -143
                  srai         s8, s4, 2
                  sltu         s8, t0, s2
                  sub          t4, s5, sp
                  sltiu        s7, s3, 2001
                  or           a4, t1, a6
                  lui          s1, 816596
                  slli         a4, s1, 31
                  slt          a4, t3, s1
                  slli         t6, a3, 4
                  sltu         t3, t4, t3
                  auipc        tp, 489003
                  sltu         a7, gp, a3
                  sltu         t5, a6, ra
                  srl          a5, s0, s9
                  slti         a1, t6, -498
                  or           s2, a0, a0
                  auipc        sp, 523048
                  sltiu        s4, ra, 1824
                  and          s3, zero, t1
                  sra          s1, s3, s0
                  slli         t5, t2, 26
                  auipc        s3, 1040237
                  and          t1, s11, s9
                  srl          a3, s9, s5
                  addi         a6, s6, 1470
                  srl          s4, a1, s9
                  or           s1, s1, a5
                  or           t2, a0, gp
                  addi         tp, a0, -300
                  ori          a1, t3, 1710
                  ori          a1, s8, 1495
                  sra          a3, s2, a3
                  addi         a6, a3, -1061
                  slti         s7, s0, -677
                  srl          a7, a4, s7
                  sltu         t1, t1, sp
                  slt          sp, t6, t4
                  slli         t6, a0, 22
                  sub          zero, s3, s11
                  addi         t6, sp, -1393
                  srai         tp, s5, 8
                  nop
                  slt          t1, sp, gp
                  ori          a2, s3, 201
                  auipc        gp, 1046287
                  nop
                  sra          t1, a1, a1
                  auipc        t3, 503657
                  srli         tp, a3, 10
                  addi         sp, s5, -876
                  sltu         s11, gp, a7
                  addi         s4, a1, 1950
                  sltu         t6, s3, tp
                  add          ra, s5, s0
                  sub          a5, a2, s8
                  slt          a0, a6, s1
                  sltiu        a6, s4, 751
                  addi         a4, s8, -1084
                  xor          s7, s4, s10
                  sltu         zero, tp, s2
                  srai         s2, s2, 19
                  xori         sp, a6, -293
                  addi         t1, a4, -1729
                  sub          t6, s2, s2
                  srai         s5, t5, 18
                  sll          s7, s11, tp
                  slti         t3, s10, 1895
                  srl          s5, s4, s3
                  addi         gp, a4, 1165
                  srli         s2, a7, 29
                  slt          sp, s7, s4
                  and          s5, s4, a0
                  xor          s7, s0, s9
                  and          t2, a0, s8
                  nop
                  or           a3, a3, s3
                  slt          a5, a7, s3
                  sltiu        t5, s10, 707
                  addi         t1, s6, 380
                  slli         t4, sp, 2
                  slt          s4, s6, ra
                  or           a2, t0, s0
                  slt          tp, s9, a0
                  or           s2, s10, s4
                  srai         t6, gp, 25
                  addi         s5, t2, -1882
                  nop
                  srai         s11, gp, 6
                  slli         sp, s10, 22
                  auipc        gp, 686335
                  nop
                  slti         a7, t4, -734
                  srai         s8, a7, 22
                  or           s5, tp, a2
                  or           zero, t0, ra
                  ori          s7, s8, 1236
                  sll          s5, t6, t4
                  srli         ra, a3, 20
                  sltu         a0, t3, s3
                  auipc        sp, 978626
                  xori         s1, zero, -1846
                  ori          a7, a4, 836
                  or           t4, a7, t2
                  slt          s2, s0, t3
                  add          a4, s8, zero
                  slti         s3, zero, -1101
                  srli         t1, ra, 9
                  srai         sp, tp, 23
                  srai         s11, a5, 25
                  slt          a3, a6, a3
                  andi         gp, s11, 127
                  auipc        s8, 259561
                  addi         sp, s9, -69
                  xori         zero, s7, -31
                  sltu         a6, a2, a5
                  and          s8, a2, s8
                  andi         a5, a5, 170
                  sltiu        s4, s3, 1935
                  andi         tp, s8, -268
                  sll          a3, s4, a3
                  slt          a0, s6, s3
                  srli         a4, gp, 15
                  sub          t4, ra, t1
                  and          ra, s7, t1
                  sltu         s3, a0, t1
                  srai         a7, a3, 14
                  slt          tp, s6, tp
                  addi         t6, s4, -643
                  srl          s3, t0, s4
                  sra          tp, sp, s2
                  slti         sp, tp, -212
                  slti         a6, t2, 327
                  lui          a1, 685745
                  xor          s4, t5, t0
                  auipc        s10, 1048127
                  sll          a4, a3, s10
                  auipc        a7, 944702
                  and          a0, s10, a6
                  sra          s4, s7, t2
                  or           a4, a3, tp
                  auipc        t3, 374003
                  sra          tp, s1, t2
                  sra          t0, a7, a0
                  or           t2, t6, t2
                  xor          a2, a7, s4
                  addi         s2, gp, -1750
                  srli         t4, t0, 31
                  sll          a0, t2, a5
                  srl          t3, s9, gp
                  and          t4, s0, t2
                  srai         t0, t3, 14
                  add          t3, s2, s7
                  slli         s11, a0, 6
                  sltiu        s2, gp, -302
                  or           a1, a6, gp
                  slt          s10, s2, t0
                  sltu         s10, s1, t5
                  sltiu        s8, a4, 1580
                  slli         s1, a0, 4
                  sltiu        tp, a6, -1547
                  sub          a3, t1, s0
                  xori         a3, s5, 1815
                  slli         a0, a1, 5
                  sub          s10, a2, t4
                  addi         s4, s11, -1588
                  or           a5, a3, a1
                  slti         t4, gp, 902
                  srli         a4, a0, 5
                  srli         s7, t3, 28
                  srl          t5, s0, t0
                  sll          a5, s3, t2
                  or           t3, a7, sp
                  srai         t4, s5, 17
                  ori          s5, sp, 359
                  sub          a7, s0, t5
                  sltu         tp, s2, a6
                  slti         gp, s8, 1863
                  sltiu        a1, zero, 1296
                  sll          s7, sp, s4
                  xor          a5, s0, zero
                  srli         gp, a0, 31
                  sltiu        s11, t0, 1547
                  and          ra, s10, t0
                  sltu         t0, s1, t4
                  addi         a1, t0, -1013
                  and          t5, s9, tp
                  xor          a3, t5, s4
                  andi         s3, tp, 1634
                  srl          s5, a6, s6
                  sub          a1, t4, s8
                  sll          t0, s6, t2
                  addi         t4, t5, 1525
                  sltu         t3, a4, t6
                  srl          tp, a0, s11
                  nop
                  ori          gp, s8, -1091
                  or           t1, t6, s10
                  slti         zero, s8, -1607
                  ori          t0, t1, 1057
                  sll          t5, s10, a0
                  lui          s8, 1026234
                  nop
                  add          s4, s4, a1
                  add          t5, a1, a5
                  sltiu        t1, a5, 1866
                  and          t1, a5, s3
                  add          t4, s8, zero
                  ori          s3, s2, -1410
                  or           a7, a3, t4
                  xor          a3, s3, a2
                  nop
                  slli         s2, a2, 17
                  addi         s10, a0, -70
                  lui          a0, 679417
                  andi         gp, s4, -1032
                  andi         t3, a6, -775
                  sub          a6, s3, gp
                  ori          t5, a2, -915
                  sub          s1, s0, a1
                  srai         t2, t6, 27
                  sltu         s4, s3, a2
                  srl          t2, s8, t6
                  sltiu        a2, s11, -91
                  sub          a3, t2, s1
                  slt          s10, a5, s8
                  slli         a5, t5, 11
                  and          a1, a3, zero
                  lui          t6, 938742
                  srl          gp, s10, ra
                  xor          t3, a2, zero
                  andi         tp, t1, 4
                  add          s2, s0, gp
                  xori         t1, a7, -1902
                  auipc        s1, 185660
                  add          a1, a0, s5
                  srl          t6, s9, s9
                  sltu         t0, s3, a7
                  and          s7, t1, t0
                  lui          t4, 776131
                  ori          t1, s11, 1675
                  sll          s2, tp, sp
                  auipc        s2, 974122
                  sltu         a0, a6, s11
                  sltu         s7, tp, a6
                  srli         s11, a6, 20
                  addi         gp, t6, 1866
                  andi         s4, sp, -962
                  srl          s5, sp, s11
                  xor          a2, t0, t4
                  sra          a7, s7, a6
                  ori          s4, a5, -1129
                  srl          a2, s0, a5
                  xor          tp, sp, s6
                  srai         a6, s3, 20
                  sra          s4, a3, a1
                  sra          sp, s4, a4
                  or           s1, s0, a0
                  ori          a6, s11, -663
                  andi         s2, s1, -1233
                  ori          a3, t6, 1899
                  ori          t5, a0, 1326
                  xori         s8, sp, 1304
                  slti         tp, tp, -942
                  xor          t1, s8, a2
                  nop
                  sub          s1, s8, a5
                  xori         gp, zero, -340
                  nop
                  xori         a0, s6, -1474
                  sltiu        t3, s8, -490
                  andi         zero, t4, 1078
                  sltu         s11, s1, ra
                  srai         ra, t1, 18
                  sltu         t0, gp, zero
                  or           tp, s7, a6
                  sltu         a6, s8, s9
                  and          ra, s1, s0
                  ori          s2, t4, 1345
                  xor          zero, s8, tp
                  and          tp, s7, a7
                  auipc        a3, 768056
                  srli         gp, t3, 9
                  andi         s7, s1, -1765
                  slt          a1, s11, gp
                  addi         t0, ra, -399
                  sra          s8, ra, t4
                  slt          gp, a2, s6
                  srli         a6, s2, 1
                  lui          a6, 915542
                  auipc        ra, 523567
                  sub          s5, zero, s2
                  sll          s4, s10, a6
                  srli         a2, s4, 28
                  sltiu        a2, s3, 1120
                  sub          s7, t5, s3
                  srli         s10, s0, 29
                  srl          t1, t5, s8
                  slt          s1, s2, a0
                  srl          t2, s4, a5
                  sll          tp, s4, s5
                  addi         s10, t5, -1343
                  auipc        a0, 913653
                  nop
                  srai         s1, t1, 21
                  ori          a5, s11, 38
                  slti         s3, zero, -1048
                  slti         s2, a5, -364
                  andi         t4, s5, 842
                  or           s3, s0, a6
                  addi         a2, a3, -1314
                  or           a3, s9, s3
                  sub          t3, s2, tp
                  xori         a1, a6, -1168
                  srl          s8, s10, s9
                  slti         t6, s6, 1636
                  auipc        a6, 1005242
                  add          s4, a4, t5
                  slli         t2, t3, 9
                  srli         a7, s4, 22
                  nop
                  lui          s11, 849937
                  slt          s11, s4, a4
                  xor          sp, sp, a3
                  sub          a7, s0, a1
                  sra          t0, s9, a4
                  ori          a3, t4, -1368
                  ori          a5, t2, -1915
                  xori         a1, t3, 753
                  or           sp, t5, s2
                  srli         gp, s1, 19
                  srli         tp, t0, 22
                  xor          a5, s11, s0
                  slti         s1, t2, -1379
                  or           sp, a2, a2
                  srl          s1, s4, a2
                  add          zero, ra, zero
                  andi         a1, s8, 1657
                  slt          a7, t0, a4
                  nop
                  andi         ra, a5, 412
                  xor          a0, t2, s6
                  sltiu        s11, t4, 1484
                  ori          t2, a7, -2024
                  andi         tp, gp, 1804
                  sltu         a3, s6, a7
                  and          t5, s9, a5
                  slt          s5, s1, a5
                  andi         s2, s1, -786
                  xori         s1, s10, -462
                  sltiu        sp, s3, 1106
                  slti         a3, t1, 876
                  srli         a0, a2, 10
                  ori          tp, a5, 567
                  slt          ra, zero, s0
                  ori          gp, s10, 2007
                  sub          t6, t2, s5
                  ori          sp, gp, 1914
                  srli         s5, gp, 29
                  xor          gp, s2, t3
                  srl          t1, a0, a7
                  sll          t5, a6, s11
                  andi         t0, a4, -1248
                  xori         t1, a5, -1968
                  add          sp, t5, t0
                  srl          zero, s1, a6
                  xori         t2, s10, -1190
                  ori          s7, a7, -528
                  nop
                  srl          s7, a1, t1
                  sub          zero, a2, s0
                  xor          a1, s2, t2
                  sra          gp, t2, a7
                  add          zero, s5, t5
                  sub          t2, s0, a0
                  addi         t1, t0, -1612
                  addi         s5, a3, -919
                  srli         t2, s8, 12
                  sltu         a6, sp, ra
                  ori          ra, s3, 162
                  sltu         s3, s6, a2
                  andi         s11, t1, 1762
                  ori          zero, zero, -1590
                  slt          s7, s1, gp
                  nop
                  srl          s8, tp, a5
                  slti         t2, s11, 1058
                  srl          t6, a4, ra
                  xori         a2, ra, 240
                  srai         t2, s1, 20
                  sub          a3, a7, ra
                  sltu         gp, s8, a6
                  auipc        a5, 971836
                  or           s1, a4, s5
                  sub          a7, s5, a2
                  xor          s4, tp, a7
                  srai         a1, tp, 27
                  slti         t6, t0, -1179
                  srl          sp, s3, s6
                  auipc        s5, 1042025
                  xor          a6, gp, a7
                  sra          zero, t1, s3
                  sra          zero, a5, s1
                  sub          a6, a6, s1
                  or           gp, s0, t1
                  slti         s3, s7, -432
                  sra          s2, tp, s1
                  sra          a2, tp, t0
                  srl          s2, zero, t3
                  slli         s3, t4, 12
                  or           t2, s5, s1
                  add          a7, tp, a7
                  slti         s10, sp, -88
                  xori         s10, a7, 679
                  nop
                  srai         t5, s8, 0
                  xori         s1, s4, 437
                  srai         a3, t1, 1
                  sltu         a1, t4, t3
                  srai         a6, s11, 2
                  nop
                  addi         a4, s5, 1632
                  auipc        sp, 1045469
                  slt          t2, s9, s2
                  andi         ra, s2, -1423
                  andi         s2, t4, 597
                  add          t3, t4, sp
                  ori          a2, s0, 180
                  addi         t1, a4, 257
                  or           t6, a5, s5
                  slt          a1, s0, zero
                  andi         sp, a4, -1336
                  slti         t6, s7, -1846
                  add          s8, sp, s3
                  slt          ra, gp, gp
                  andi         s10, a1, 963
                  sltu         s3, a2, s8
                  xor          s10, a1, sp
                  srl          a5, a1, s0
                  andi         t6, a3, -1455
                  and          s2, a2, t6
                  srai         t0, zero, 2
                  sltiu        s11, a0, 257
                  addi         sp, s10, -1899
                  sltu         a4, a6, t4
                  sra          t3, a2, s9
                  sra          a5, t1, ra
                  srai         sp, a1, 25
                  srai         t6, t5, 25
                  sltu         a5, tp, s0
                  sltu         t6, a0, a7
                  xori         gp, t4, 274
                  addi         a4, sp, -1065
                  slt          a5, s3, s2
                  srli         s2, s9, 11
                  sra          gp, s5, s2
                  andi         t3, s0, 744
                  and          s11, a3, s11
                  srl          a3, t1, a5
                  xori         s8, ra, 1327
                  srli         s4, t2, 22
                  xor          gp, s7, t5
                  xor          s4, s9, tp
                  srai         t2, s5, 24
                  xor          a0, a3, t0
                  add          s7, a1, s2
                  auipc        zero, 1043929
                  slti         s2, t1, -102
                  sll          t3, s1, s8
                  sltiu        s10, a0, -274
                  srli         a0, s9, 29
                  slli         s11, a2, 5
                  sltiu        s8, s10, -1956
                  sll          s5, s10, t0
                  lui          t5, 1011810
                  sub          a7, s10, sp
                  srli         a7, t3, 3
                  slli         s4, s7, 15
                  sub          s5, zero, ra
                  xor          a2, zero, t5
                  ori          s4, t6, 926
                  add          sp, a3, s10
                  lui          ra, 521508
                  sltu         zero, t0, a2
                  slt          a1, tp, a1
                  xor          t0, s6, t2
                  andi         s10, a7, -924
                  nop
                  sub          t6, a3, t1
                  and          s11, a4, s3
                  xor          a4, a7, s7
                  srli         s3, s6, 21
                  add          s3, t3, a6
                  sltu         s7, s9, s3
                  addi         t5, a4, -1562
                  xori         gp, s6, 444
                  or           sp, t6, sp
                  nop
                  and          ra, s3, a1
                  andi         s4, a6, -1905
                  sll          a0, sp, s11
                  slti         t2, s3, -1225
                  srl          a0, s9, a5
                  andi         a4, t2, -1445
                  sltu         gp, sp, s1
                  sub          t3, a6, t6
                  slt          s2, sp, t0
                  sra          zero, a5, s8
                  sltu         gp, sp, s2
                  xor          tp, a4, gp
                  srli         a3, a7, 20
                  srai         t6, a2, 5
                  sll          ra, s2, a3
                  srl          a6, gp, s1
                  auipc        t6, 1045604
                  addi         t1, tp, -1070
                  sltu         a6, t1, a4
                  sra          t3, t0, sp
                  lui          s8, 653446
                  sltiu        tp, a2, -287
                  slli         t1, a0, 19
                  ori          a7, s1, 671
                  andi         a1, sp, -1257
                  slt          t0, s4, a4
                  xori         a7, s7, 845
                  srli         t6, s9, 19
                  slt          s7, a7, a5
                  sltu         zero, s11, s1
                  add          s4, t2, zero
                  xori         s7, s7, -244
                  sltiu        a4, a6, 921
                  slli         t2, t4, 27
                  and          t1, a3, t0
                  srai         zero, t6, 31
                  slli         a6, a6, 22
                  sltu         s5, a3, sp
                  srli         a4, gp, 5
                  srai         t1, a1, 23
                  sltiu        t5, t6, 157
                  slli         t5, t3, 4
                  slli         t0, tp, 15
                  lui          ra, 807368
                  sll          s10, a7, ra
                  nop
                  add          sp, a4, t2
                  auipc        t0, 982003
                  andi         a5, s4, 1426
                  nop
                  sra          t0, a7, s9
                  ori          t3, t1, -534
                  sra          t5, a1, s0
                  slti         zero, t1, 1258
                  srli         a5, sp, 24
                  lui          a4, 911439
                  xori         s1, a1, 2036
                  or           a7, s7, gp
                  nop
                  sra          ra, a2, t6
                  srli         t0, s3, 6
                  sltiu        s5, t4, -1339
                  and          a4, a0, s7
                  and          a3, s5, a7
                  add          a5, a3, a6
                  ori          sp, t1, 2026
                  sltiu        a1, t3, -1543
                  addi         s4, t0, 1570
                  sltiu        a4, s4, 1628
                  slli         s4, a5, 1
                  ori          t3, t4, -1537
                  sltiu        t0, s10, -577
                  sll          t6, a0, a7
                  sll          t6, gp, s3
                  and          t4, t3, a7
                  slti         a1, s6, -1284
                  sll          t3, s4, t4
                  or           a4, s5, s11
                  slli         a1, s11, 31
                  slli         t1, s0, 23
                  or           a4, s9, t3
                  lui          t1, 911409
                  nop
                  srl          tp, s8, s7
                  srai         t3, sp, 11
                  xori         zero, gp, 1903
                  ori          s2, s10, 1642
                  addi         t4, sp, 1408
                  nop
                  xor          a0, tp, s0
                  add          t0, s9, t6
                  add          s1, sp, s11
                  srai         s5, s7, 5
                  slli         t2, a5, 10
                  slli         a2, s10, 2
                  xori         a3, a5, 920
                  sub          s5, a6, a1
                  andi         s2, zero, -193
                  sll          ra, s7, t5
                  lui          t6, 523612
                  addi         a4, s11, -1894
                  srai         s10, sp, 17
                  slti         tp, s6, 1899
                  and          t4, gp, s10
                  sra          ra, a6, s1
                  add          s7, s4, t2
                  slli         a1, a2, 11
                  slti         tp, a6, -2039
                  add          a7, s3, t6
                  xori         s3, s7, -1382
                  srli         t5, s8, 27
                  nop
                  ori          ra, a6, 1694
                  lui          t5, 803854
                  srli         a3, s11, 1
                  addi         s1, a1, -510
                  sub          zero, s3, s0
                  ori          t5, gp, -1943
                  auipc        a6, 774425
                  srli         s11, ra, 26
                  lui          s8, 1035363
                  sll          t5, t0, s10
                  sltu         s10, s4, a3
                  sltu         t3, zero, s2
                  sll          a3, t2, sp
                  srli         s10, t3, 26
                  addi         t1, t4, -949
                  auipc        t5, 866953
                  srl          s10, t3, s10
                  lui          a5, 521674
                  slti         s11, s10, -633
                  or           a4, s7, s6
                  auipc        gp, 1029810
                  slt          a6, a4, a2
                  or           s3, s6, t2
                  sltu         s7, t5, zero
                  or           a5, s3, t6
                  srl          s1, s0, a0
                  lui          ra, 883167
                  srli         t5, s5, 28
                  nop
                  slti         a2, s5, 221
                  srl          t0, t6, zero
                  srli         s1, t3, 16
                  addi         gp, sp, -1153
                  or           s8, a2, tp
                  sll          s7, a0, t1
                  sra          s11, ra, a4
                  xor          a2, s0, s4
                  and          sp, s7, s4
                  srl          t6, s3, sp
                  lui          a6, 1047067
                  add          zero, a5, t4
                  ori          a5, a3, -49
                  sub          tp, s3, zero
                  sltiu        a3, zero, -410
                  addi         t5, sp, 297
                  and          s10, s2, a7
                  and          s11, a2, t4
                  xor          gp, s8, s3
                  sltu         a7, t4, s8
                  lui          tp, 1036165
                  srai         tp, s11, 31
                  nop
                  slti         s5, s10, 1758
                  nop
                  srl          s7, tp, ra
                  srli         a3, a5, 29
                  or           gp, a4, t4
                  and          tp, a3, t4
                  addi         s11, a4, -282
                  sltu         gp, s6, t0
                  or           s3, t5, a4
                  slt          s7, t3, a1
                  sra          s8, a3, a5
                  and          t2, a2, a3
                  add          zero, s7, s9
                  srli         t0, a5, 13
                  andi         a2, t2, -1777
                  lui          gp, 915135
                  add          a6, s5, s3
                  or           a0, zero, s10
                  addi         s5, a2, -821
                  srli         t6, t0, 21
                  sltu         s3, s2, a4
                  add          a1, sp, t4
                  srl          s2, s4, t0
                  nop
                  sltu         t2, a7, s1
                  sra          s1, zero, s5
                  srli         s7, s0, 6
                  sltu         t0, sp, s6
                  slti         s7, s6, 791
                  srai         t6, t2, 24
                  xori         t2, s9, 1147
                  nop
                  addi         t5, a1, -729
                  slli         gp, a4, 14
                  ori          a3, s5, 296
                  sltu         t1, s5, a5
                  srli         s11, gp, 30
                  auipc        t4, 446754
                  nop
                  addi         t3, t4, 1182
                  xor          s11, t0, s8
                  srl          s10, tp, s0
                  andi         t3, t0, -1192
                  slti         zero, t3, 959
                  srl          s1, a4, a3
                  slti         s8, a5, 50
                  sra          t3, t3, a2
                  xor          a3, t1, a5
                  srl          s3, t1, zero
                  addi         a3, t6, 1209
                  sra          a6, s8, a6
                  add          t4, s9, a6
                  auipc        s1, 1046209
                  srai         ra, ra, 0
                  srl          t2, a3, s6
                  xori         a1, a5, 156
                  sll          t6, s6, s8
                  srl          a7, zero, a5
                  auipc        t4, 782795
                  ori          s5, ra, 647
                  sltu         tp, ra, t6
                  and          s7, ra, s1
                  auipc        s4, 747933
                  sll          tp, s5, a4
                  add          s4, zero, t3
                  sra          t0, s5, s6
                  slli         tp, s7, 25
                  and          t1, s3, a4
                  slt          a7, s0, t2
                  ori          tp, s7, 1197
                  slli         zero, t6, 0
                  xor          s3, zero, a6
                  andi         a1, s8, -1298
                  nop
                  or           s2, s0, a7
                  sub          s7, s3, zero
                  andi         t0, a2, -1697
                  lui          t5, 720467
                  srl          ra, tp, s11
                  slti         t6, tp, -746
                  srai         t1, s6, 20
                  xor          a7, ra, ra
                  nop
                  sub          a4, s9, a3
                  sll          zero, a6, t0
                  sltiu        t3, a0, 1358
                  sltu         t5, a2, t2
                  add          sp, s8, t1
                  slti         s11, s5, -1224
                  auipc        s1, 784148
                  add          t4, s5, a7
                  slti         t1, gp, 1602
                  sub          s11, a3, a0
                  sltu         t5, s9, gp
                  srai         s2, t4, 11
                  slti         s10, a3, 1159
                  srai         t1, a6, 21
                  sub          t1, s5, a2
                  sra          sp, a1, a3
                  lui          t1, 867274
                  xor          ra, s3, s0
                  slti         t3, s7, -1686
                  srai         s7, s8, 11
                  add          tp, tp, s9
                  srai         zero, a3, 28
                  addi         sp, s7, 1534
                  sltiu        t1, s1, -1735
                  ori          t2, s10, 1453
                  nop
                  srai         a4, a2, 9
                  sltiu        s2, s11, 1970
                  slti         s3, t5, 1519
                  sra          s3, t2, s8
                  srai         t6, a4, 5
                  and          s10, s8, t4
                  srl          t2, a5, gp
                  slt          s1, a7, s1
                  srai         t6, t0, 8
                  lui          t4, 916797
                  sll          s5, a1, s1
                  sltu         tp, gp, sp
                  sltiu        s10, t4, -1989
                  srli         s3, tp, 30
                  xori         s5, t5, 1150
                  srl          t5, s1, t2
                  sltiu        s3, t6, -2037
                  sltu         t1, s7, s4
                  or           s2, s3, a6
                  srai         s7, gp, 25
                  and          a7, s7, a2
                  and          a6, a2, t1
                  sub          t0, s8, a2
                  auipc        a4, 898367
                  lui          ra, 251205
                  lui          a6, 784372
                  xor          a7, a1, t2
                  sll          ra, s2, t2
                  srl          s11, a4, s3
                  slt          s5, t5, t0
                  auipc        t0, 843644
                  ori          t1, sp, 906
                  slti         a7, gp, 742
                  slli         s11, s9, 8
                  sltu         s5, s4, sp
                  sll          s3, t1, s3
                  ori          t0, a3, -942
                  srli         t0, s1, 14
                  andi         s2, t0, -154
                  andi         s10, s0, 1075
                  sra          ra, gp, s1
                  srl          t2, zero, s5
                  add          t3, s4, a4
                  slli         t3, t2, 22
                  ori          t3, t1, -377
                  srli         t0, t2, 20
                  srl          s5, s3, t5
                  sltiu        s10, a1, -1221
                  or           s11, t6, s1
                  srai         s5, s2, 1
                  addi         s2, s2, 1599
                  xor          a6, s8, t0
                  slt          s3, s8, s2
                  ori          a5, s2, -745
                  nop
                  srl          tp, t3, s1
                  srl          s11, s7, s10
                  addi         t6, s11, -1995
                  nop
                  sll          ra, t3, a6
                  srl          t1, s1, zero
                  lui          a6, 1040781
                  srl          t2, t4, s10
                  nop
                  sltu         a0, s2, t6
                  sll          t4, s9, t6
                  xor          t2, a5, ra
                  andi         s3, a7, -284
                  slti         s3, s10, 1500
                  ori          t5, a5, 374
                  sra          a6, gp, s11
                  andi         a2, s2, 433
                  xor          s2, gp, s11
                  srli         sp, s3, 22
                  slt          a2, s0, s5
                  sll          t1, s2, s7
                  addi         t6, s8, 282
                  nop
                  ori          s4, s0, 428
                  lui          zero, 1047624
                  andi         a1, a0, 1013
                  srl          t1, a5, s2
                  sltiu        t1, t4, 153
                  andi         s8, a3, -1785
                  add          a2, t0, s10
                  slti         tp, a3, -413
                  slt          a7, gp, s8
                  addi         a7, s10, -2044
                  nop
                  add          a0, t4, sp
                  sltiu        a4, s4, 209
                  slt          a1, s0, s1
                  xor          t5, tp, a3
                  sra          t0, a6, t3
                  sra          t3, s5, a2
                  or           t5, tp, a4
                  slt          s7, a4, s9
                  slli         tp, a6, 21
                  ori          s11, a5, -167
                  srl          a3, t6, t1
                  and          gp, zero, s0
                  xori         s8, s4, 895
                  andi         a0, s5, 249
                  addi         ra, s2, 365
                  addi         a0, s2, 1135
                  nop
                  lui          t1, 894876
                  addi         s7, t3, -151
                  xor          s8, a0, s7
                  auipc        t6, 473151
                  nop
                  addi         t2, t2, 974
                  srai         t2, s4, 12
                  xor          t3, t0, a1
                  slli         t0, s11, 24
                  andi         a6, s0, 533
                  add          a6, a5, s4
                  ori          s5, t5, 358
                  slti         a7, a4, 860
                  xor          s7, s1, s1
                  lui          sp, 768082
                  or           s8, t2, s0
                  nop
                  andi         a7, s7, 237
                  srl          s7, s8, s6
                  and          a6, s1, a3
                  ori          t0, sp, 1491
                  srl          t3, s2, a5
                  slti         t0, ra, 1064
                  sltu         s2, s7, s8
                  andi         t1, a3, -1143
                  and          tp, ra, s10
                  nop
                  sll          t2, s4, a1
                  srl          a3, t0, s7
                  or           a5, t6, t3
                  nop
                  add          s11, a3, ra
                  lui          a4, 1047781
                  andi         s7, a7, 583
                  and          s3, s5, s4
                  sltu         s10, s2, s1
                  slli         a4, s0, 24
                  srli         a0, a6, 25
                  slt          t1, s0, s9
                  sltiu        s4, zero, -673
                  ori          a6, zero, 1683
                  addi         a6, s4, 1282
                  slti         zero, a7, 1492
                  sra          t6, s6, a2
                  slli         s11, t3, 9
                  sra          a2, s3, s3
                  sltu         s10, t1, s0
                  auipc        tp, 998093
                  andi         t0, t2, 513
                  slti         zero, s5, -710
                  auipc        a6, 779969
                  xori         a3, s5, -1509
                  srai         s11, s10, 30
                  or           s2, s2, s3
                  xor          a5, a1, s6
                  sltu         a5, t2, a0
                  ori          s4, t5, -254
                  sltiu        t3, s6, -1542
                  addi         s8, a5, -1103
                  ori          a0, sp, -1757
                  la x8, test_done
                  jalr x0, x8, 0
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
