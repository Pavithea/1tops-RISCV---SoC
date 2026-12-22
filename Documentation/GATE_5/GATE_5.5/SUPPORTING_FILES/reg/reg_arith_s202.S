.include "user_define.h"
.globl _start
.section .text
.option norvc;
_start:           
                  .include "user_init.s"
                  csrr x5, 0xf14
                  li x6, 0
                  beq x5, x6, 0f

0: la x25, h0_start
jalr x0, x25, 0
h0_start:
init:             
                  li x0, 0x80000000
                  li x1, 0x8
                  li x2, 0xf4af2827
                  li x3, 0x80000000
                  li x4, 0x2a1b514
                  li x5, 0x0
                  li x6, 0x80000000
                  li x7, 0x2
                  li x9, 0xf392a4e4
                  li x10, 0xf7ec0556
                  li x11, 0xaa439aa1
                  li x12, 0xff1bfe80
                  li x13, 0x80000000
                  li x14, 0xfbdf8791
                  li x15, 0x0
                  li x16, 0x0
                  li x17, 0x80000000
                  li x18, 0x6157ca85
                  li x19, 0x0
                  li x20, 0x80000000
                  li x21, 0xbcaa3b8c
                  li x23, 0xf3c5706c
                  li x24, 0x4
                  li x25, 0x0
                  li x26, 0x3
                  li x27, 0x80000000
                  li x28, 0x519263ab
                  li x29, 0x80000000
                  li x30, 0x0
                  li x31, 0x2537b3a7
                  la x22, user_stack_end
main:             lui          t0, 433507
                  and          a3, s0, a6
                  sltiu        a5, t5, 1463
                  sltu         s1, t4, t4
                  ori          s7, a4, -1095
                  add          t3, t4, t2
                  sltiu        t2, t3, -659
                  addi         tp, s10, 1430
                  ori          ra, s9, 83
                  add          zero, s2, s9
                  slti         a5, s2, -429
                  slt          t3, t3, a1
                  nop
                  andi         gp, t3, 1250
                  xori         s4, a3, 1805
                  and          ra, t6, a7
                  or           a0, t3, t3
                  sll          s1, zero, s5
                  sub          a5, a3, t2
                  slti         s8, s0, 1505
                  sra          s10, tp, t6
                  sltiu        s1, t1, 658
                  slti         gp, s8, 1300
                  lui          a4, 941599
                  sll          t1, zero, t4
                  auipc        s5, 380328
                  andi         a3, a2, 948
                  add          s10, s9, gp
                  or           s8, s11, s3
                  or           a4, s0, s6
                  auipc        zero, 881152
                  nop
                  nop
                  slt          a3, a5, s3
                  and          ra, s7, t0
                  srai         s10, s6, 23
                  lui          s8, 1010367
                  xor          s4, tp, a4
                  andi         s4, s0, -1085
                  srai         s11, t6, 4
                  sra          t6, gp, s10
                  sltu         s2, s6, s2
                  andi         a7, s4, 704
                  andi         s10, a5, 1833
                  auipc        a4, 392306
                  lui          s2, 945197
                  sltu         s4, t1, s1
                  sll          t0, t0, s2
                  srl          s3, t2, a5
                  and          sp, s1, a3
                  srl          t0, t5, s10
                  sll          s5, t0, t1
                  addi         t2, ra, -652
                  sra          a5, t2, s6
                  sll          s7, a4, s5
                  and          a5, t3, t3
                  and          gp, s1, a6
                  slli         t5, s2, 13
                  slt          zero, ra, a5
                  sltiu        s8, s5, 389
                  lui          a1, 780274
                  slt          s3, s3, s7
                  or           a7, t4, ra
                  nop
                  nop
                  or           sp, a5, t2
                  sub          s8, sp, sp
                  sub          a6, s1, s3
                  slti         ra, s9, 741
                  srli         a1, s5, 12
                  xor          s3, s9, s6
                  and          s2, gp, s2
                  xori         s1, t0, -649
                  slti         sp, s4, 1048
                  sltu         a7, t1, a4
                  addi         s11, t3, 558
                  xor          s3, s8, t3
                  sltiu        t1, t2, 785
                  andi         s7, s7, 1185
                  srl          s5, t6, a7
                  sll          zero, ra, tp
                  srl          zero, s2, a5
                  auipc        a0, 386654
                  sltu         s3, gp, s0
                  ori          zero, a2, -702
                  xori         tp, a7, 377
                  nop
                  lui          t0, 519869
                  slt          ra, a5, tp
                  srl          s5, zero, tp
                  slti         t2, a3, 57
                  sra          s4, t6, s6
                  and          s7, s1, gp
                  auipc        t3, 890496
                  sltu         gp, a3, tp
                  srli         a1, a2, 16
                  slt          a5, a5, s0
                  add          t0, a6, s3
                  ori          s7, a5, -625
                  xor          t5, s3, t2
                  srl          s11, s8, s8
                  sltiu        t0, t1, 1641
                  add          s4, a2, tp
                  auipc        t2, 449658
                  srai         s4, a7, 9
                  nop
                  lui          gp, 154022
                  and          t2, s2, a6
                  sltiu        s8, a7, 908
                  srli         s11, a2, 28
                  srl          t4, a6, t1
                  srli         a5, a7, 6
                  sltu         t2, a3, t1
                  sll          s4, ra, t0
                  sltu         t4, tp, t5
                  or           gp, a3, s0
                  auipc        a5, 982352
                  xori         a7, s2, -1957
                  sub          s5, t2, s0
                  andi         a5, a1, -164
                  auipc        t6, 383868
                  and          a5, t5, a7
                  sub          s11, a1, s3
                  srl          s11, s1, t5
                  auipc        t1, 240021
                  slt          sp, sp, a6
                  srli         a4, tp, 9
                  sll          s2, s10, s0
                  lui          ra, 507501
                  sub          a0, s5, s6
                  and          t1, a1, a0
                  ori          a0, a6, 1851
                  slt          a0, a3, gp
                  srli         a3, a3, 25
                  slt          t0, t5, s0
                  lui          zero, 964525
                  nop
                  lui          t5, 1039928
                  sltiu        zero, s10, -262
                  srl          t3, a6, ra
                  srli         s1, ra, 27
                  srl          a3, sp, s6
                  srli         s3, sp, 20
                  srai         sp, t2, 6
                  srl          a2, a3, a2
                  xor          a1, s11, t4
                  ori          s10, tp, -210
                  addi         zero, t6, 117
                  andi         a1, tp, -1444
                  slli         zero, s4, 2
                  or           a1, sp, s10
                  xori         s10, t0, -856
                  xori         a2, s2, 990
                  sltu         tp, a6, s4
                  auipc        t3, 1012213
                  srli         t3, tp, 15
                  nop
                  srai         s3, t0, 22
                  ori          t0, s3, -1164
                  slt          a2, a1, a4
                  srli         t0, a2, 18
                  sra          t4, t2, s7
                  and          tp, s2, a2
                  andi         s7, t2, 1888
                  andi         t5, s5, 585
                  andi         s1, s7, -1182
                  addi         t2, t5, -1069
                  srli         ra, tp, 29
                  slli         a3, s2, 14
                  nop
                  add          gp, t4, s6
                  slti         a4, t6, 1240
                  sra          a3, t6, t2
                  slti         a0, a7, 521
                  add          t1, t3, s8
                  and          t1, s11, a2
                  addi         tp, a4, -2030
                  srai         t5, s1, 14
                  add          a0, t4, s3
                  slli         a3, a6, 15
                  xor          gp, s8, s6
                  slli         t1, a0, 18
                  and          sp, s2, a0
                  sltu         tp, s11, s7
                  nop
                  ori          a4, s1, 1347
                  nop
                  auipc        a4, 1045130
                  slti         s7, tp, -1945
                  sltu         a4, a1, gp
                  add          t4, s6, s9
                  andi         a7, a0, -924
                  xor          t5, s2, a5
                  xori         a7, sp, 874
                  sra          tp, tp, t6
                  nop
                  srl          t0, s5, s5
                  sltu         s8, a6, zero
                  xor          t2, t0, zero
                  srli         a5, s10, 23
                  xor          ra, a3, a3
                  slti         s11, s0, -1089
                  lui          s7, 914697
                  sltu         t1, a3, a3
                  auipc        a5, 1046645
                  sltiu        a3, t4, -1362
                  ori          s7, a0, -727
                  srl          tp, gp, s3
                  addi         s1, a3, 1078
                  sll          a2, t0, a1
                  lui          t1, 884049
                  xor          a4, s7, s6
                  add          a3, s3, a0
                  slli         s7, s11, 5
                  andi         s5, s9, -183
                  srl          zero, s0, a2
                  slt          s7, a4, s3
                  ori          s8, s4, -762
                  or           s11, a2, t2
                  addi         t5, t0, 777
                  srli         t6, t4, 0
                  andi         s3, sp, 1343
                  srli         a5, t5, 17
                  auipc        s11, 775275
                  ori          t4, s1, -959
                  slti         t1, s4, 1691
                  srl          ra, ra, t4
                  sra          a3, a5, t5
                  auipc        t0, 734029
                  sltu         gp, s6, s3
                  add          a7, s2, s11
                  sltiu        a0, ra, -572
                  lui          t2, 980982
                  sll          s1, a2, s2
                  nop
                  sltiu        t4, s5, 1590
                  add          t6, sp, s9
                  sll          s4, a6, t0
                  xor          a6, t1, a5
                  xor          s1, s9, gp
                  ori          a7, t5, -668
                  ori          a5, ra, 1188
                  sltu         a7, s1, sp
                  xor          zero, t5, s11
                  xori         gp, t4, -610
                  sltu         t3, s5, t2
                  sub          s11, s4, zero
                  xori         t0, s4, 353
                  srli         s3, a7, 8
                  sltiu        s7, tp, 1017
                  andi         s1, a5, -93
                  sra          t5, a6, t3
                  addi         t3, a0, -694
                  srli         s4, a6, 4
                  lui          s8, 1046042
                  add          s7, s10, s0
                  sltiu        s5, sp, -1313
                  slli         a5, a1, 30
                  xor          a1, tp, a2
                  auipc        s5, 486385
                  sub          a1, s7, s11
                  slti         s7, zero, 1917
                  srai         a3, s7, 2
                  srli         a2, a2, 8
                  andi         t1, a5, 929
                  andi         sp, a3, 2047
                  srli         zero, s4, 4
                  srli         zero, a2, 27
                  ori          a2, gp, -407
                  and          s2, gp, a1
                  slli         s8, t2, 3
                  auipc        a4, 651901
                  slt          gp, t1, a0
                  sra          a4, tp, a7
                  andi         s10, s5, 1408
                  ori          s8, sp, -1429
                  xori         t2, s8, -1351
                  slt          ra, zero, a2
                  srl          a1, a3, s10
                  xori         t4, ra, 131
                  lui          t0, 454791
                  xor          s3, a4, s3
                  sltiu        t1, s3, -844
                  sll          s10, gp, a1
                  sll          a4, a1, s3
                  srl          sp, s9, zero
                  or           t6, s6, s0
                  nop
                  slt          t1, s7, t0
                  sra          s2, t1, t1
                  nop
                  andi         s10, a3, -427
                  addi         t5, zero, -1139
                  slli         t0, a0, 9
                  slti         t1, a1, -511
                  xori         t3, zero, 334
                  srl          t4, a3, a6
                  slti         s4, zero, -995
                  andi         s11, a4, -1747
                  sra          sp, t0, t1
                  srli         s5, s7, 20
                  slt          s4, t3, t2
                  sltu         t1, a6, t1
                  sub          s5, s4, a2
                  srl          s1, s5, ra
                  srai         t1, a0, 5
                  srai         ra, s4, 20
                  sll          s8, a0, a4
                  slti         ra, a3, 820
                  add          t2, t3, s7
                  add          a4, a4, a0
                  andi         zero, s4, -1907
                  srl          t0, s5, ra
                  auipc        t5, 980279
                  sltiu        s8, sp, 761
                  sll          t4, s9, s3
                  add          a1, s5, s4
                  sra          a2, s2, a5
                  srli         a4, s3, 24
                  and          t4, s1, t4
                  srl          sp, s8, s7
                  andi         a1, s11, -1306
                  or           t0, a0, t3
                  sll          a2, s11, s11
                  sltu         t6, s5, s11
                  slti         t4, a7, 98
                  sub          s5, t2, t5
                  sltiu        s2, a6, 1114
                  ori          s10, a2, -270
                  srai         zero, s2, 27
                  auipc        s2, 750798
                  slti         s2, t1, 635
                  sll          s7, t3, a1
                  addi         t4, s1, -1281
                  add          t4, a2, a7
                  xor          s4, s0, ra
                  and          t1, s1, s0
                  nop
                  sra          t6, s11, a3
                  sub          s1, a6, s0
                  slti         t5, t6, 1445
                  srai         t0, s9, 2
                  nop
                  addi         t5, ra, -498
                  add          a3, a5, s0
                  auipc        t4, 769875
                  slli         s1, t4, 14
                  lui          gp, 636264
                  slli         t5, s10, 29
                  and          t6, a4, a7
                  nop
                  srl          a6, a7, s4
                  sltu         s3, s3, t4
                  sltu         s5, s7, zero
                  andi         s5, t4, 1581
                  and          s4, a1, t5
                  and          gp, s1, t2
                  ori          a1, t0, 1807
                  xor          t1, a0, s9
                  lui          s7, 1045866
                  and          t6, t0, a6
                  nop
                  slti         ra, a2, 1539
                  sra          s11, a3, t4
                  add          a5, a4, a7
                  slt          s2, ra, s7
                  slt          a3, a2, ra
                  addi         a5, zero, 1985
                  ori          s3, s8, -1681
                  srli         a5, s9, 15
                  and          a3, t2, tp
                  auipc        a6, 523878
                  add          s2, t1, s0
                  slli         t2, t1, 19
                  slt          a3, s3, s9
                  nop
                  sltiu        s1, zero, 1869
                  auipc        zero, 773724
                  add          s8, a7, s3
                  slli         s11, a7, 26
                  sll          t5, s11, s2
                  andi         a3, a2, -645
                  add          t6, t6, gp
                  sub          s3, t2, zero
                  or           t4, a1, a1
                  andi         a5, s10, 661
                  srli         s10, s7, 6
                  or           s10, t5, zero
                  xori         a2, a5, -551
                  nop
                  slti         a6, s1, 811
                  or           t4, t5, a2
                  sub          t2, s4, t0
                  xori         t3, s8, 1080
                  nop
                  slti         a5, t4, 855
                  srai         a2, zero, 9
                  sub          a4, a2, s2
                  andi         s8, t4, -1504
                  sub          t4, s1, s1
                  andi         t4, a5, -451
                  sll          zero, s7, s7
                  slti         t2, sp, 522
                  srli         a0, t2, 20
                  sltiu        s7, zero, 1525
                  sra          t5, s10, s3
                  srli         a0, s0, 23
                  auipc        a5, 1048344
                  slli         s11, t3, 5
                  nop
                  add          zero, s2, s5
                  sub          t3, s10, t2
                  sltiu        a6, t1, -1836
                  nop
                  sra          t1, t4, s9
                  sltu         t3, s7, s1
                  lui          a1, 1003142
                  addi         s11, s1, -1774
                  lui          s1, 967264
                  srli         t0, t0, 12
                  slti         t1, s0, 1327
                  sltiu        s5, t5, 1902
                  slti         s2, s9, -300
                  lui          a1, 1008808
                  and          tp, s11, t6
                  lui          a1, 1011979
                  andi         tp, s1, 432
                  andi         s7, t5, 1512
                  slti         a0, sp, 588
                  slli         a3, s9, 3
                  xori         t4, a1, 1512
                  sra          a2, gp, a0
                  sll          tp, s6, t6
                  xori         a2, a6, -117
                  nop
                  srli         tp, t2, 25
                  ori          t1, a4, -1130
                  srai         s7, zero, 24
                  add          t0, t0, t2
                  ori          t1, a4, -789
                  lui          s4, 912494
                  or           s11, s6, s6
                  sltiu        a1, a5, 1748
                  nop
                  srai         a4, a6, 17
                  andi         s3, a6, -174
                  addi         ra, t0, -206
                  xor          a5, s6, s11
                  slli         s2, t4, 26
                  and          tp, t6, s7
                  ori          zero, s5, 224
                  sub          a6, a0, tp
                  slt          s10, s4, t3
                  lui          a5, 1012366
                  slli         tp, t5, 21
                  sltiu        ra, t5, 1734
                  or           t3, s9, a7
                  nop
                  lui          s1, 776917
                  sltu         t3, s9, sp
                  slli         a4, a5, 21
                  or           s7, s7, a3
                  srai         s4, s9, 16
                  srai         t4, a6, 30
                  slti         s10, a1, 1862
                  nop
                  nop
                  auipc        zero, 771596
                  srl          t4, s7, zero
                  xor          s7, s5, a7
                  ori          s10, s10, 551
                  sub          a7, s11, gp
                  xori         t4, s4, -1924
                  ori          a7, s3, 429
                  sll          t3, gp, t0
                  sra          a6, t4, a3
                  auipc        s2, 255383
                  andi         a2, t1, 1215
                  slti         s4, t0, 1324
                  sltiu        t1, ra, -1021
                  sltiu        s11, s5, 1454
                  srl          a7, a1, t2
                  auipc        sp, 1045892
                  lui          t0, 967135
                  ori          a0, a2, -1571
                  slti         s2, s4, 20
                  sub          a5, t4, t4
                  sra          tp, t0, a6
                  slt          a4, s4, t1
                  sra          t5, a5, a6
                  sll          t5, t6, t0
                  lui          t3, 1009761
                  add          s3, s1, t5
                  slli         t6, a6, 9
                  lui          sp, 237215
                  sra          t2, t6, a3
                  srai         s7, s11, 22
                  add          a1, s8, a4
                  lui          a0, 435299
                  addi         s8, s5, 1232
                  slti         s1, s4, 1704
                  auipc        t0, 251826
                  srl          t2, s2, tp
                  sll          s11, zero, s3
                  srai         a6, s8, 13
                  sra          a7, a1, a2
                  and          s1, s7, a0
                  xor          t2, a7, t6
                  xor          a3, s6, a2
                  srl          s11, s3, a6
                  auipc        s4, 1013087
                  sll          ra, s0, s9
                  auipc        s11, 474255
                  addi         s11, t5, 67
                  sub          s4, ra, a5
                  sltu         t6, s4, s6
                  ori          a2, gp, -1258
                  ori          s2, tp, 1649
                  sub          s5, t0, zero
                  nop
                  ori          a6, s11, 1585
                  or           a2, s0, s5
                  srl          s3, s8, s3
                  xori         sp, s4, 1865
                  xor          a0, a2, a5
                  ori          s11, a7, -2038
                  srli         zero, tp, 27
                  slli         s10, t4, 28
                  add          t3, sp, a5
                  ori          s4, a2, 601
                  srai         s10, t6, 10
                  xori         a4, a1, 694
                  or           t1, a6, s11
                  xori         t2, t5, -37
                  andi         gp, t4, 991
                  xori         sp, t4, -507
                  srli         a3, t4, 10
                  sra          a4, t0, t4
                  sll          t4, t5, t0
                  sll          a6, t3, t4
                  nop
                  srai         s11, a0, 24
                  add          zero, a1, s2
                  ori          s5, s9, 360
                  sll          s1, a4, s0
                  slti         zero, a4, 896
                  and          s5, zero, tp
                  add          sp, zero, s7
                  nop
                  srai         a7, t3, 21
                  and          a7, s6, zero
                  and          s8, t5, s1
                  ori          s10, t3, -1999
                  sltu         t6, t0, s2
                  sltu         a2, t6, s6
                  sub          t0, s10, a1
                  ori          t5, a5, -1875
                  sra          gp, a6, s9
                  lui          t5, 1008909
                  sra          t0, s5, ra
                  ori          s8, s2, -1122
                  auipc        s2, 982802
                  sra          a7, a5, s4
                  slt          sp, ra, s4
                  xori         s4, s11, 1748
                  slli         ra, t0, 13
                  srai         a2, t3, 1
                  sub          tp, a2, a4
                  sra          a4, sp, a1
                  add          zero, s5, t5
                  nop
                  slli         a7, a2, 28
                  addi         a0, s5, -21
                  lui          s10, 1010523
                  addi         a4, t3, 2008
                  sltu         s1, t1, t0
                  add          gp, gp, s1
                  srli         t1, a7, 4
                  srai         s1, s2, 3
                  srli         tp, t1, 14
                  srli         t0, s10, 10
                  add          s11, s9, sp
                  andi         a6, s7, -657
                  or           s3, a0, s0
                  ori          s5, t5, -1230
                  auipc        t2, 1045091
                  nop
                  sub          a6, t3, s5
                  nop
                  lui          sp, 254962
                  xor          t3, s7, a1
                  slli         t1, ra, 11
                  srl          s8, t4, sp
                  slt          a3, s9, s9
                  slli         t3, a7, 0
                  slt          s3, s6, s9
                  ori          s5, s7, -1366
                  sll          s7, a6, a3
                  lui          a1, 1046771
                  addi         t4, t6, 1382
                  sub          t0, a7, a4
                  ori          s10, sp, 1404
                  auipc        s8, 443038
                  addi         a2, s9, -1291
                  auipc        a1, 510936
                  slt          s1, t2, a7
                  sltu         s7, a0, a7
                  addi         a3, a3, -1893
                  ori          s5, a3, 1698
                  slli         a4, s8, 25
                  srai         t3, s0, 1
                  xor          a1, t0, s9
                  srl          a4, a5, s4
                  srli         t5, a1, 10
                  lui          t6, 1037074
                  ori          zero, t5, -208
                  slli         t2, s5, 31
                  slli         s5, s6, 25
                  lui          gp, 783314
                  sll          s10, a6, a7
                  srai         t6, t0, 2
                  ori          s4, a3, -1678
                  xor          zero, s3, s9
                  or           a0, t6, s5
                  srli         t6, a2, 31
                  auipc        s10, 375510
                  xor          s11, tp, t0
                  nop
                  xor          s3, s7, s6
                  slli         s2, tp, 20
                  srai         zero, s6, 24
                  sltiu        t3, tp, 582
                  auipc        s2, 326437
                  auipc        a7, 1033754
                  slt          a1, a4, s11
                  lui          t5, 351380
                  or           a6, tp, t2
                  lui          a3, 914477
                  ori          ra, s4, -700
                  lui          t2, 375414
                  ori          t0, a5, -493
                  slt          t3, gp, s11
                  slti         a6, t4, -274
                  add          t0, s7, s5
                  xor          tp, t2, a7
                  sltu         zero, s4, t3
                  srli         a3, a0, 7
                  lui          a6, 1014871
                  sra          t6, a4, s8
                  sll          t4, s6, t3
                  andi         a5, t3, 399
                  lui          a7, 185769
                  slt          t2, a3, s10
                  xor          a1, s7, s1
                  auipc        s2, 775860
                  sub          s8, a4, a4
                  sltu         s4, s0, s4
                  sll          tp, t5, a0
                  sll          s5, t6, t0
                  slt          s11, t4, t3
                  sub          t0, a7, a6
                  nop
                  slli         s7, tp, 31
                  sltu         s4, s5, tp
                  xor          a6, s3, sp
                  auipc        zero, 1009023
                  sra          a7, t0, zero
                  addi         a4, s8, -628
                  slli         t0, a1, 27
                  sltu         s7, t6, s3
                  slt          tp, s6, t1
                  addi         s10, t0, 378
                  sra          a7, zero, ra
                  or           s7, s11, a6
                  sra          t3, a7, t6
                  sltu         s10, s11, s2
                  xor          s7, s10, s9
                  slli         t4, s0, 7
                  add          t5, t0, tp
                  or           t1, sp, t2
                  add          t0, s10, t2
                  add          t4, s10, a5
                  and          s1, a4, sp
                  sll          sp, ra, t2
                  lui          a5, 785780
                  slti         a2, t3, 1363
                  andi         s1, a4, -1397
                  sltiu        a2, s4, 1279
                  ori          s5, sp, 129
                  auipc        t3, 1045331
                  sub          s8, ra, tp
                  auipc        a0, 843015
                  or           s3, a1, s8
                  andi         a5, s1, 857
                  srli         s7, s7, 16
                  add          s2, sp, s11
                  xori         a6, s2, -563
                  xori         a1, t6, -154
                  srai         sp, t5, 23
                  or           a6, t2, s6
                  slt          s11, t6, s3
                  slt          gp, t0, t0
                  and          a2, tp, t3
                  nop
                  addi         gp, s8, -1099
                  srli         s8, t6, 19
                  sra          s10, s10, s2
                  sll          s3, ra, a1
                  srai         s3, gp, 0
                  add          a2, t6, gp
                  xori         s1, tp, 756
                  or           s1, a3, a5
                  slt          t3, ra, a3
                  slti         s5, s6, 964
                  andi         t6, t4, -504
                  srli         ra, t0, 13
                  srli         s7, s5, 23
                  sll          t0, a6, sp
                  slti         zero, s11, 1762
                  sll          a0, zero, s4
                  srl          sp, tp, s7
                  ori          gp, t0, -201
                  sub          s11, a1, t6
                  and          ra, s10, s3
                  srl          a1, a5, s3
                  sltu         s7, s10, s6
                  slti         t3, ra, -1234
                  sub          s1, a7, a0
                  lui          t5, 845299
                  sltu         sp, s2, a0
                  sra          s1, a4, t2
                  sll          t2, a3, a3
                  sltiu        gp, gp, -1245
                  lui          t5, 440309
                  slli         a5, a1, 14
                  andi         t3, a4, -48
                  sltiu        ra, s8, 1415
                  sra          gp, s4, a1
                  nop
                  srai         s8, a3, 16
                  andi         t6, s10, 1398
                  andi         s8, ra, 882
                  sra          a1, a7, s10
                  add          a3, t1, s2
                  sra          s11, a7, t3
                  srl          a5, s6, t1
                  xori         s7, t4, 1484
                  add          a4, s7, t6
                  sub          s3, t5, s3
                  slli         t0, sp, 17
                  lui          a3, 1014666
                  lui          t3, 515592
                  srai         t0, s1, 22
                  srli         t0, s8, 0
                  srl          a3, s5, t2
                  ori          a4, a2, -802
                  auipc        a5, 910002
                  addi         s2, s0, 1005
                  auipc        gp, 163800
                  sltiu        zero, a1, -529
                  and          s2, a0, s4
                  and          t6, t2, a1
                  add          a2, s8, s0
                  srai         t0, s3, 11
                  slli         s8, t0, 9
                  sra          s10, s6, s7
                  sra          a4, s5, t4
                  slt          sp, tp, ra
                  nop
                  and          a7, a4, t6
                  or           a5, zero, t0
                  andi         a6, s0, -90
                  or           t5, s11, t5
                  slli         gp, a1, 21
                  sub          t1, s11, a5
                  sra          a2, a5, a5
                  slli         s10, a2, 19
                  andi         a4, gp, -358
                  nop
                  andi         a2, t1, 1899
                  xori         s5, t3, 2003
                  lui          s10, 718861
                  add          gp, s11, t4
                  sltiu        gp, s4, 448
                  slti         tp, t4, -480
                  andi         t4, gp, -502
                  nop
                  lui          sp, 249859
                  or           a3, a5, zero
                  ori          a5, a6, 1913
                  and          a2, zero, a7
                  srl          tp, t6, s7
                  xori         s8, s3, -14
                  xori         tp, a3, 1846
                  xori         zero, t3, 894
                  sltu         s3, s4, zero
                  andi         t2, a0, 73
                  sltiu        t3, s11, 1565
                  ori          s8, sp, 1618
                  sra          t0, s2, a2
                  sltu         a3, zero, s5
                  xor          s1, s3, a7
                  slli         gp, s1, 31
                  sltu         s8, a7, s10
                  ori          a0, zero, 1752
                  srli         zero, s7, 14
                  ori          t6, a3, -22
                  sltu         s2, s9, gp
                  slli         t1, s6, 30
                  srl          a3, t6, a4
                  xori         s4, sp, -129
                  slli         t1, gp, 13
                  ori          ra, ra, 600
                  nop
                  ori          s4, s10, 117
                  sub          tp, s7, s8
                  auipc        gp, 1007235
                  andi         zero, a4, -716
                  srli         sp, t3, 26
                  slli         a2, a5, 5
                  and          t1, a5, s10
                  or           s1, tp, a0
                  slt          a2, s4, s9
                  sltiu        s8, a1, 727
                  srl          a7, t1, t0
                  srl          s1, s11, s2
                  sra          a2, gp, t6
                  srl          s4, s5, t4
                  sub          s2, s3, s8
                  slli         gp, t2, 7
                  andi         t3, s6, -629
                  andi         s3, a7, 1510
                  or           t5, s4, s7
                  srai         gp, a3, 25
                  andi         a2, t1, 1662
                  and          sp, a2, s5
                  xori         s1, t4, -106
                  auipc        t6, 1048079
                  sltiu        zero, s6, 839
                  slli         a0, a3, 22
                  auipc        t5, 1037018
                  addi         zero, gp, 23
                  addi         zero, zero, -1019
                  and          a1, t5, t6
                  xor          tp, s2, t3
                  ori          s1, s11, -128
                  andi         a7, s10, 1319
                  lui          a0, 878482
                  srl          s3, s9, t3
                  andi         t2, a7, -209
                  add          s2, a6, a7
                  slt          t3, zero, a0
                  sra          a3, t3, a5
                  sra          t4, t1, zero
                  srai         ra, zero, 30
                  xori         s1, s5, 916
                  srli         a2, s4, 0
                  sub          t6, a0, s8
                  addi         t1, zero, -1293
                  and          a1, a0, s9
                  sll          sp, a3, t4
                  or           s8, a1, a1
                  sltiu        t1, t2, -293
                  xori         gp, sp, -662
                  auipc        s5, 700642
                  slli         t6, s8, 27
                  slti         ra, t6, -659
                  slti         tp, gp, 1521
                  xor          s8, s3, tp
                  sll          tp, t5, t2
                  xori         a3, a4, -366
                  xori         s1, s8, -1438
                  lui          s2, 916361
                  sub          t2, s11, t3
                  slti         t1, a2, -1034
                  ori          zero, s10, -1383
                  and          t2, a2, zero
                  lui          a0, 914944
                  srli         gp, tp, 27
                  sub          a4, t4, s1
                  ori          t2, a5, -1866
                  nop
                  nop
                  and          t2, a0, s3
                  lui          tp, 523491
                  sll          a4, a1, s3
                  srli         gp, s6, 27
                  xori         ra, s9, -1010
                  slli         t0, gp, 28
                  sltu         t6, a3, t6
                  sltiu        s5, a7, 1438
                  slti         s1, a2, -47
                  add          a6, s0, t3
                  lui          t2, 883444
                  ori          t3, s0, 221
                  sub          a1, s0, t0
                  sltiu        a2, s2, -1870
                  ori          a5, t6, -1255
                  or           s8, zero, a1
                  srli         sp, s8, 10
                  andi         s8, s5, 1214
                  srai         sp, s2, 17
                  slt          a4, a3, t0
                  xori         a0, a6, -991
                  nop
                  andi         s3, s11, 800
                  sltiu        s1, s0, 455
                  srl          s10, s3, t0
                  xori         s1, gp, 1401
                  addi         s11, a7, 135
                  sra          s5, a0, t1
                  add          a4, a3, a1
                  or           a5, t2, a2
                  sltiu        t6, s11, 1542
                  ori          a1, t4, -1163
                  nop
                  sub          sp, ra, s4
                  srai         ra, s9, 23
                  sltiu        s7, a7, -1685
                  or           a1, a6, t6
                  sub          a0, a3, t2
                  andi         a1, t4, 1486
                  sltu         t1, t5, a6
                  sra          ra, s7, a7
                  sra          t6, a0, s0
                  addi         s10, s1, 56
                  addi         t6, s6, 1561
                  sltu         s1, s10, a7
                  sra          s2, s10, a5
                  add          sp, t3, s3
                  andi         s7, s9, -1969
                  slti         zero, zero, 283
                  ori          a7, a0, 983
                  xori         s5, a7, -503
                  ori          sp, t4, 1890
                  or           a7, gp, s7
                  sltiu        a2, a1, -473
                  sltiu        ra, s9, -629
                  xor          a5, s3, t5
                  srl          a1, t1, a2
                  sltu         t6, t3, s2
                  sltu         a6, a4, s11
                  add          t3, a6, s0
                  lui          s11, 946594
                  auipc        s11, 1045949
                  sra          t6, ra, s3
                  sll          zero, t6, t3
                  or           s10, s8, tp
                  sra          s2, s5, a1
                  slt          t6, s9, s11
                  xor          s11, s8, t6
                  srl          t4, a7, a0
                  slt          s3, sp, a7
                  slt          t4, s0, a6
                  xor          s1, a6, gp
                  srai         t3, tp, 28
                  auipc        s11, 851062
                  srai         a2, gp, 14
                  or           tp, a5, s2
                  xori         sp, gp, 107
                  auipc        a7, 507504
                  nop
                  addi         a0, s11, -1721
                  nop
                  addi         t5, s8, -158
                  andi         t2, a7, -784
                  srl          ra, s2, s4
                  sltiu        s1, a0, 277
                  addi         s11, sp, -1782
                  slt          s7, t2, gp
                  srli         s2, s11, 4
                  nop
                  andi         s5, zero, 783
                  srl          t5, t0, s1
                  and          t3, s2, s3
                  slti         s2, t2, -744
                  add          a4, s8, tp
                  sra          t3, t5, zero
                  sub          s11, gp, t2
                  xor          s8, t4, s5
                  sll          s4, a7, t6
                  sub          s3, s9, t1
                  slti         s5, s10, -979
                  nop
                  sra          tp, a2, t4
                  slt          t4, gp, t1
                  sub          s4, tp, s8
                  slt          t0, s0, zero
                  srli         gp, a5, 9
                  auipc        t1, 1007332
                  sltu         a2, s5, a0
                  xori         s2, a0, 1235
                  sub          s11, ra, s11
                  slli         t3, s5, 11
                  auipc        sp, 1040096
                  sll          s5, s5, tp
                  and          t5, sp, t4
                  srai         t4, a6, 2
                  slli         a5, t6, 29
                  srai         tp, ra, 16
                  la x25, test_done
                  jalr x0, x25, 0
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
