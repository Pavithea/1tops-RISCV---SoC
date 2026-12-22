.include "user_define.h"
.globl _start
.section .text
.option norvc;
_start:           
                  .include "user_init.s"
                  csrr x5, 0xf14
                  li x6, 0
                  beq x5, x6, 0f

0: la x28, h0_start
jalr x0, x28, 0
h0_start:
init:             
                  li x0, 0xb710eac7
                  li x1, 0x6
                  li x2, 0x0
                  li x3, 0x82138ae
                  li x4, 0xd7b55a83
                  li x5, 0xf
                  li x6, 0x4
                  li x7, 0x80000000
                  li x8, 0xb88d4f7
                  li x9, 0x60dc1d03
                  li x10, 0xd0493a57
                  li x12, 0xae824bf7
                  li x14, 0x80000000
                  li x15, 0x80000000
                  li x16, 0x80000000
                  li x17, 0x0
                  li x18, 0xfab1567c
                  li x19, 0x80000000
                  li x20, 0x80000000
                  li x21, 0x0
                  li x22, 0x3
                  li x23, 0x0
                  li x24, 0x138d20ff
                  li x25, 0x2
                  li x26, 0x0
                  li x27, 0x0
                  li x28, 0xf46bc5ae
                  li x29, 0x80000000
                  li x30, 0xc
                  li x31, 0xf39557ea
                  la x11, user_stack_end
main:             sra          t4, a7, t6
                  slti         s5, s4, -66
                  add          s7, t0, t0
                  nop
                  nop
                  lui          a2, 194863
                  auipc        s5, 691953
                  srai         a2, s7, 29
                  nop
                  srai         s8, t6, 27
                  and          t2, s4, a4
                  xor          sp, s5, s7
                  nop
                  nop
                  slli         a0, s6, 17
                  andi         t4, s0, -301
                  srli         s10, s7, 17
                  sra          zero, s4, t3
                  slt          s2, a6, a2
                  slli         a7, t1, 29
                  andi         s0, s8, 431
                  xor          a2, a0, s2
                  addi         a2, a5, -997
                  sltu         a7, s0, s4
                  srli         tp, s9, 18
                  and          t2, s5, s6
                  auipc        t1, 240229
                  add          s4, t1, t0
                  addi         a4, s1, -1210
                  sra          zero, s9, s6
                  srli         a6, s11, 31
                  srai         a5, sp, 16
                  or           a6, a7, t6
                  ori          t2, t6, 779
                  auipc        s10, 289986
                  or           a0, s7, s10
                  srai         t5, s11, 16
                  srli         s9, a0, 26
                  lui          a7, 836895
                  sub          s0, a5, s4
                  or           t0, a4, gp
                  slt          t1, t3, s6
                  add          ra, s8, s11
                  sub          s7, a2, a3
                  slli         zero, ra, 6
                  lui          a5, 751002
                  sra          t6, t2, a7
                  add          t4, zero, s7
                  ori          t2, zero, 857
                  sltiu        ra, t1, -1081
                  sltu         sp, s8, s5
                  sltu         s0, a0, zero
                  sltu         s10, zero, ra
                  and          a7, zero, s8
                  srai         s2, s1, 26
                  auipc        t0, 737958
                  auipc        a7, 59051
                  srai         s2, ra, 22
                  lui          a7, 1009386
                  xori         a4, a2, -29
                  xori         a2, s8, 20
                  lui          a5, 341176
                  or           gp, s5, a6
                  srli         a0, a6, 23
                  srli         t6, a0, 18
                  srl          t1, s6, a7
                  slli         t2, t6, 12
                  slt          t4, a2, t5
                  srl          tp, s7, zero
                  sra          ra, a3, s2
                  slt          a2, a1, t5
                  sra          s10, a6, s9
                  srli         a4, t0, 16
                  slli         s11, s11, 21
                  xori         s3, a1, -1134
                  andi         t1, sp, -369
                  srl          t6, s7, a0
                  sub          t6, t1, s5
                  sltu         zero, a7, gp
                  srl          s7, t4, s9
                  nop
                  sll          t4, tp, tp
                  slli         a7, t3, 28
                  lui          t0, 604465
                  slti         a5, s11, -2047
                  addi         a7, gp, -374
                  add          t0, s8, t5
                  xor          a2, s5, t6
                  sra          a2, a2, s6
                  sub          s9, t5, t1
                  srl          s0, s0, s1
                  srai         s11, s10, 2
                  add          s1, s6, a7
                  slti         a7, a4, 1065
                  or           s0, s0, s1
                  slt          s9, s11, ra
                  srli         s9, a6, 10
                  sltu         ra, tp, s7
                  srai         a0, t5, 31
                  sra          s3, a2, a7
                  sra          t4, t2, s10
                  srli         s1, zero, 11
                  xor          t0, sp, s7
                  add          s6, s5, s2
                  addi         s8, t5, 1472
                  sltiu        s10, t6, 989
                  slt          a6, s10, ra
                  srli         t4, t5, 11
                  srai         s8, s8, 10
                  srli         s3, sp, 18
                  srli         s3, s9, 27
                  slt          t2, s11, tp
                  slt          t1, t4, sp
                  ori          s8, t2, -590
                  sll          s7, a6, a4
                  xor          ra, t4, s6
                  auipc        s6, 911101
                  ori          gp, a0, -1259
                  ori          sp, t1, -88
                  srl          s4, a0, sp
                  slli         s1, s3, 31
                  nop
                  srli         s0, a2, 4
                  auipc        a4, 274326
                  sltiu        a2, s6, 1335
                  slt          sp, a4, gp
                  andi         s4, s7, 59
                  sra          s4, a1, t5
                  xori         s11, ra, 675
                  lui          s3, 169924
                  ori          s3, a1, -663
                  sltiu        s1, tp, -1268
                  sltu         a4, t2, ra
                  ori          s5, s9, -130
                  srli         s0, s2, 22
                  slti         s8, t6, -1712
                  slli         t5, ra, 17
                  sltu         s7, s5, t2
                  add          a5, s8, s4
                  or           sp, gp, s8
                  xor          tp, a3, tp
                  sll          a5, a2, s5
                  sltu         s9, tp, s11
                  srl          s9, t3, a1
                  sltiu        a5, t4, -986
                  sll          s7, t1, t3
                  add          t0, s11, s2
                  xor          a5, t0, s3
                  sra          s7, s8, s10
                  lui          zero, 722628
                  slti         t2, s0, 525
                  sub          t5, t2, s1
                  nop
                  andi         gp, t3, -1030
                  andi         zero, s11, 348
                  sra          t1, gp, s2
                  srl          a0, a1, a6
                  ori          s7, s3, 1225
                  xori         s4, a4, 400
                  slt          a0, tp, t2
                  add          a6, sp, a4
                  slti         sp, s8, -889
                  sll          s5, t5, t5
                  xori         t2, a5, 283
                  nop
                  ori          a4, a0, -1355
                  auipc        t6, 177604
                  slt          s4, t5, a6
                  ori          a4, t5, -711
                  sub          s3, s6, tp
                  sltiu        s7, a0, 1813
                  sll          s0, a1, tp
                  add          a4, s2, zero
                  sll          s11, s7, s6
                  sltiu        zero, s9, 656
                  nop
                  sltiu        zero, a4, -1016
                  slli         t1, a0, 24
                  andi         s0, s5, -24
                  add          s2, t2, s3
                  sll          s6, a4, a0
                  sra          a2, s11, a5
                  nop
                  andi         a5, s1, -1315
                  slli         gp, t4, 15
                  sra          s4, s7, t1
                  slti         s1, a5, -215
                  add          t0, sp, t5
                  slt          t0, s5, s7
                  sra          s3, a1, s11
                  srai         t0, t0, 23
                  or           s4, s10, a5
                  and          zero, zero, tp
                  sra          s10, t3, gp
                  xor          s9, tp, sp
                  sltiu        s1, t2, 598
                  xor          s2, a0, s2
                  sltu         t6, gp, a1
                  xori         s2, s8, 1728
                  xori         t5, s6, -877
                  and          a7, s1, s10
                  slli         a4, a7, 1
                  sltiu        s2, t4, 110
                  ori          s2, t5, 496
                  slt          a0, zero, t5
                  slli         s8, a6, 2
                  sltu         sp, s6, s10
                  sub          a7, tp, a2
                  slti         s9, t6, -121
                  auipc        s3, 18112
                  sra          sp, s6, a1
                  slli         s8, s4, 28
                  srl          a2, a0, a5
                  nop
                  srai         a2, s1, 31
                  srl          t2, a5, t0
                  add          s2, s5, s3
                  lui          a7, 65322
                  add          t6, s8, tp
                  slli         ra, a6, 4
                  xori         s10, t6, 956
                  srli         s1, s2, 21
                  sltiu        s9, t6, -542
                  add          ra, s3, a0
                  srai         ra, t4, 13
                  addi         sp, s0, -1784
                  srli         t2, s11, 31
                  srl          t5, a6, s9
                  ori          s8, s4, -630
                  lui          t0, 1016998
                  srl          s11, t1, a5
                  sra          s9, t4, tp
                  or           a0, s8, s8
                  slt          ra, s2, s3
                  andi         s11, s6, 493
                  slli         tp, s4, 20
                  ori          s11, s0, 1901
                  slti         t2, t4, -1509
                  sra          s1, t2, ra
                  srli         a5, s10, 30
                  and          s9, s11, a4
                  or           s0, t0, s0
                  or           a0, a7, a1
                  add          a7, t4, s7
                  sltu         s5, a0, t0
                  addi         s6, s1, 1825
                  nop
                  srai         t1, s6, 22
                  srli         s3, s9, 16
                  addi         a6, zero, -1794
                  slt          a2, s11, s10
                  slti         t6, s1, 1448
                  add          t1, s1, s4
                  or           gp, t1, s7
                  srl          s4, s0, a2
                  andi         a7, a2, -753
                  sltiu        t2, t4, -197
                  srai         a0, s6, 16
                  add          s1, a3, s8
                  ori          s7, t4, 1541
                  srli         a0, t6, 3
                  slti         a0, t6, -1678
                  addi         s3, a3, -933
                  lui          sp, 447186
                  srai         a7, s11, 1
                  add          tp, a7, tp
                  sltu         a4, t3, a1
                  srai         s11, a4, 27
                  sll          s7, a5, s0
                  slti         a7, a5, -1823
                  auipc        a4, 341121
                  slti         t4, a5, 1582
                  andi         t2, t2, -530
                  slli         s6, s7, 27
                  slti         a0, gp, -326
                  and          t4, a2, gp
                  auipc        s6, 897098
                  and          a6, a4, s5
                  srai         a6, zero, 11
                  sltiu        sp, s9, 215
                  srl          s6, s10, t6
                  andi         s11, s5, -951
                  xor          s10, s4, zero
                  xor          s9, a3, s7
                  xori         a6, t3, -452
                  auipc        sp, 354434
                  sub          s4, a7, zero
                  srai         t6, sp, 5
                  and          s2, s4, t2
                  srli         a2, t2, 25
                  auipc        sp, 1019191
                  and          a4, s2, a3
                  nop
                  sltu         a4, s2, t5
                  andi         s4, t2, -1156
                  or           s11, sp, zero
                  andi         t6, t4, -471
                  sub          t0, a4, s9
                  add          s10, s5, t5
                  auipc        a7, 858305
                  andi         t2, tp, -555
                  slti         a5, a3, 1999
                  xor          s7, a2, s5
                  slt          a2, t0, s7
                  sra          tp, s1, s11
                  and          s1, a3, t4
                  addi         t5, zero, 844
                  srai         s10, s3, 6
                  sltu         s7, t2, tp
                  slti         s11, s9, -198
                  srl          tp, s7, t5
                  sltu         t4, ra, s7
                  xor          s11, s8, s5
                  sll          s6, s0, a1
                  sll          gp, a4, t6
                  slt          t1, gp, t0
                  lui          a5, 334899
                  slt          s5, gp, a2
                  srai         a4, a3, 11
                  and          t4, sp, t0
                  sltiu        t6, s3, -1697
                  ori          tp, s3, -1142
                  xori         s1, t2, -492
                  lui          gp, 503984
                  and          ra, t4, t6
                  xor          s11, s3, s8
                  and          a6, s0, s8
                  sll          gp, a0, gp
                  lui          s7, 736157
                  sltiu        s9, a5, 214
                  slt          tp, gp, t5
                  xori         s7, s2, 387
                  add          a6, t2, t4
                  and          t1, s11, ra
                  slt          s1, a0, gp
                  lui          t6, 821482
                  xor          s4, t1, t1
                  sub          t2, s7, a0
                  slli         s5, a2, 24
                  xor          t5, s8, s3
                  auipc        a0, 128580
                  add          ra, t0, a6
                  slli         s2, s0, 8
                  srli         a7, a5, 8
                  nop
                  sub          t0, s10, t5
                  or           sp, t1, gp
                  slt          a4, t3, t6
                  sra          s10, a1, ra
                  sra          a6, s4, s0
                  or           ra, s2, s8
                  lui          a2, 178443
                  add          a7, sp, s1
                  slt          s11, sp, s10
                  sll          t5, zero, s1
                  slli         s10, s8, 17
                  slli         s5, s6, 17
                  slti         s1, a1, -1767
                  xor          s10, s6, zero
                  nop
                  lui          a7, 387498
                  sltiu        t0, a3, -1102
                  ori          s4, s0, -873
                  addi         zero, t4, 51
                  addi         t5, s7, -1087
                  slli         t2, a3, 20
                  nop
                  sll          t1, a0, s1
                  slti         s9, t0, 938
                  auipc        s9, 304382
                  ori          s7, ra, 821
                  xor          t2, t0, ra
                  xori         a7, t4, 779
                  xori         s2, s3, -1323
                  add          t2, t1, s1
                  sub          ra, s9, s10
                  slti         s4, t6, -556
                  or           t5, s11, s1
                  slli         s2, t3, 0
                  xori         tp, a4, -1753
                  andi         s1, a6, 545
                  nop
                  andi         t1, s4, -1302
                  sltu         t0, t4, ra
                  slli         t6, s1, 17
                  auipc        a2, 311566
                  slti         s10, t5, 1114
                  xori         s3, s5, 301
                  sub          s7, a2, s0
                  sltiu        t0, t4, -658
                  nop
                  ori          s10, gp, -1897
                  slli         t0, t4, 26
                  lui          ra, 410219
                  sll          tp, a2, tp
                  sub          tp, s9, a7
                  or           ra, gp, s10
                  slli         sp, s4, 7
                  sra          t1, zero, t4
                  srai         a2, sp, 23
                  add          s0, s11, tp
                  srl          s0, gp, s1
                  nop
                  xori         t0, a3, -84
                  xor          a4, t0, s7
                  andi         a2, t2, -113
                  addi         a6, t2, 229
                  xor          s2, a0, t0
                  lui          s1, 1017966
                  nop
                  addi         zero, s8, 566
                  andi         a7, t3, 1397
                  nop
                  nop
                  ori          a2, s1, -675
                  auipc        s10, 151525
                  sra          t1, s0, s1
                  sll          zero, s10, s3
                  slti         t2, s7, 1908
                  srli         s7, ra, 30
                  addi         tp, gp, 83
                  and          s11, t2, a0
                  and          s6, s2, a6
                  sll          s7, s1, s8
                  slli         s0, s2, 27
                  xori         sp, s11, 369
                  auipc        s6, 299011
                  srai         ra, sp, 7
                  auipc        a7, 984956
                  xori         t0, a3, -931
                  xori         s5, a0, 608
                  sltu         zero, zero, sp
                  auipc        a5, 965880
                  auipc        sp, 423749
                  slli         s5, s4, 1
                  slli         a4, ra, 17
                  and          t1, s2, s4
                  srai         t4, s0, 26
                  nop
                  slti         s2, t3, 1911
                  xor          s4, gp, ra
                  slti         t5, a4, 1704
                  xori         sp, s2, -1508
                  auipc        t4, 882592
                  andi         a2, s5, 171
                  srli         a5, a1, 14
                  add          t5, s3, tp
                  srli         a5, a1, 24
                  sra          s0, t5, t3
                  sub          tp, s1, t4
                  nop
                  sub          ra, t4, s5
                  sltu         s4, s7, a1
                  sll          s8, s1, tp
                  slli         a0, t0, 11
                  nop
                  or           t1, sp, s3
                  addi         s2, t3, 1410
                  slt          ra, s2, a7
                  or           sp, s0, s8
                  xori         t2, a0, 684
                  srai         sp, s0, 31
                  sra          s5, a5, s6
                  addi         tp, s6, -48
                  or           t2, s1, s8
                  andi         a4, s3, -748
                  sltiu        t2, a3, -345
                  nop
                  slli         ra, ra, 30
                  slli         s2, a4, 19
                  ori          zero, s11, 1401
                  or           s10, s7, t6
                  sub          s2, a5, t2
                  nop
                  and          s10, s8, gp
                  sltiu        s5, a3, -1497
                  sltiu        a5, s5, 123
                  ori          t4, sp, 966
                  ori          gp, s11, -1037
                  auipc        zero, 334781
                  or           s2, a1, s4
                  add          a5, s2, s2
                  srl          s10, a6, t1
                  xori         s1, a7, -1738
                  sub          a6, s7, t5
                  and          s1, s8, s11
                  sltu         s5, t3, zero
                  lui          sp, 616904
                  auipc        s5, 210824
                  xori         t2, s2, 543
                  add          t2, t0, s2
                  srai         a5, s0, 29
                  lui          tp, 1048290
                  srli         s6, s10, 30
                  slli         s0, s4, 22
                  slt          t6, a6, a0
                  nop
                  sub          ra, s5, a6
                  sltiu        t6, a7, -1206
                  xori         sp, a7, -1671
                  xor          t1, t0, a3
                  xori         a2, s5, -948
                  sltu         s3, a7, a5
                  sltiu        t1, s7, 224
                  sub          t0, s3, sp
                  srli         s1, a1, 11
                  srli         a2, s9, 21
                  nop
                  sltu         t2, t2, a4
                  sltu         t2, s10, s11
                  sltu         a2, s10, a1
                  add          s5, ra, a1
                  nop
                  sub          a6, t2, a2
                  sll          zero, a3, s2
                  slt          t1, t1, t0
                  lui          gp, 809588
                  xori         s9, s6, -187
                  sltu         t2, t5, t0
                  nop
                  xor          a6, gp, tp
                  xor          s6, s7, s5
                  addi         s1, s2, -1897
                  sra          a2, s8, s11
                  addi         s3, s6, -113
                  slli         ra, a7, 13
                  nop
                  sll          s6, s7, t3
                  ori          s3, a6, -504
                  sltiu        s9, a4, -1346
                  xori         sp, a0, 243
                  slti         a0, s11, 545
                  srai         s1, tp, 29
                  nop
                  srai         t0, s4, 20
                  sll          s5, a0, a7
                  slti         a5, zero, 102
                  slt          t5, sp, s1
                  sltiu        s6, zero, -1192
                  nop
                  xori         s4, s1, 302
                  andi         a7, t3, 1943
                  sra          s2, s11, s10
                  sub          s7, a2, s3
                  andi         s9, s9, 1445
                  or           s9, t4, a7
                  xori         gp, t2, -1213
                  addi         s4, t3, -1331
                  srli         a0, gp, 6
                  or           t4, a5, t2
                  slt          sp, s0, t6
                  addi         s7, s1, -1617
                  slt          s6, a5, tp
                  sll          a7, s2, t2
                  slli         sp, s5, 11
                  ori          s1, gp, 1992
                  auipc        a6, 1036394
                  slt          t5, a4, s6
                  sltiu        a2, s3, -1443
                  srl          s2, a1, a0
                  add          tp, s4, t4
                  xori         t1, t2, 522
                  auipc        s5, 212739
                  xor          tp, s8, a4
                  sltu         t0, s9, s9
                  or           ra, s7, a7
                  srli         s3, s7, 7
                  srl          ra, a0, s5
                  slli         t2, tp, 6
                  auipc        t2, 955005
                  auipc        a5, 411542
                  lui          gp, 998256
                  nop
                  add          s1, a0, zero
                  addi         s5, ra, -282
                  sub          sp, t0, tp
                  addi         s6, s2, -816
                  lui          a2, 398559
                  xor          s7, s9, t2
                  sra          s8, t1, a5
                  slt          t4, s1, a0
                  and          sp, s1, t5
                  andi         s11, a3, 617
                  sub          s8, s6, t0
                  andi         t5, a6, -1334
                  and          s9, tp, t4
                  sltiu        ra, sp, -1445
                  add          s4, a0, ra
                  srli         zero, s2, 29
                  or           sp, s3, s9
                  addi         a2, a3, 413
                  xori         s9, t0, 591
                  or           s2, tp, gp
                  sltu         a5, a2, tp
                  slt          t2, s8, gp
                  lui          zero, 996343
                  xori         a4, t6, -1719
                  slti         a2, s5, -650
                  lui          s7, 500481
                  sltiu        tp, t3, 1210
                  lui          tp, 540078
                  andi         a5, ra, 1082
                  auipc        sp, 434731
                  ori          gp, a0, -1053
                  xori         t1, s5, 1915
                  sltu         a5, t1, a2
                  slti         s5, gp, 1747
                  add          a6, s10, ra
                  slli         t1, s3, 18
                  ori          s8, a4, 1397
                  auipc        a2, 1020189
                  addi         s10, s3, -676
                  slt          t4, t6, a0
                  xor          s0, a0, s5
                  sll          ra, sp, a5
                  auipc        s5, 418565
                  sll          t5, a4, s4
                  add          s1, zero, a3
                  andi         gp, t5, 1729
                  sll          s4, t5, gp
                  xori         a4, a7, 112
                  addi         t5, t4, -683
                  lui          t5, 357990
                  auipc        a2, 51063
                  slt          s3, a1, t0
                  slt          s1, s10, gp
                  ori          s1, sp, 557
                  slt          a2, a5, s7
                  or           a4, t5, t4
                  slt          a0, t4, a6
                  sub          s9, ra, t4
                  srli         t4, s2, 25
                  addi         s3, a6, -327
                  nop
                  sra          zero, a3, t1
                  srai         s2, t0, 9
                  xor          t1, a5, s4
                  auipc        s0, 729872
                  slti         s2, s7, -1781
                  and          a2, sp, s0
                  or           s1, t6, s8
                  slt          t0, t1, zero
                  nop
                  auipc        s1, 743771
                  srl          s2, s9, a4
                  or           sp, a2, t4
                  slli         s11, tp, 8
                  xori         s1, s8, -1551
                  srl          s5, s7, a1
                  slli         s8, s1, 29
                  addi         s8, s7, 1917
                  slti         s2, t5, 554
                  sll          s5, gp, t0
                  xor          sp, s4, t4
                  slli         ra, s0, 25
                  auipc        t0, 96284
                  auipc        ra, 96444
                  ori          s7, a7, -1855
                  xor          s7, s2, a5
                  sub          ra, s4, sp
                  srli         a0, s0, 28
                  auipc        gp, 778596
                  ori          a4, a4, 434
                  ori          tp, s4, -1507
                  sub          s0, tp, s0
                  sra          s4, s9, s6
                  or           t4, gp, a7
                  slt          s3, t0, t3
                  sra          s7, a5, gp
                  sltu         tp, s1, s2
                  sltiu        s11, t6, -1791
                  ori          s11, s0, 1819
                  sub          s0, s10, zero
                  slt          s8, s11, ra
                  lui          s5, 1007744
                  andi         s10, a0, -1069
                  addi         t5, a7, 2034
                  auipc        tp, 264947
                  ori          s0, a0, 1409
                  or           s1, t2, s9
                  andi         a0, a3, -1782
                  lui          sp, 330852
                  xor          s9, s4, ra
                  sltiu        s2, a7, -1871
                  addi         t0, s7, 1621
                  sub          s4, s11, a6
                  ori          s4, sp, -1370
                  srli         s9, a5, 10
                  addi         a4, a6, -1093
                  sub          zero, s2, a6
                  slt          s9, sp, t4
                  sll          s3, a6, t3
                  sltiu        a7, s1, -749
                  srai         gp, tp, 11
                  sra          s8, s11, s6
                  add          a2, s11, t6
                  andi         t5, ra, 1392
                  srl          t2, s0, zero
                  nop
                  ori          t2, a7, 1292
                  add          t6, sp, s4
                  sltu         s4, s1, tp
                  addi         s7, s7, 747
                  srl          t1, gp, gp
                  sltu         s5, t1, ra
                  add          a5, t1, t4
                  srli         t0, s4, 26
                  srli         s7, s7, 19
                  slli         s3, ra, 7
                  or           a0, ra, t2
                  or           t4, s7, zero
                  lui          a0, 892534
                  auipc        s3, 573089
                  sltu         s6, s1, a1
                  addi         s0, s2, -1563
                  and          t1, t3, s10
                  xor          a7, sp, t5
                  xor          t1, t2, s6
                  srai         s1, a1, 22
                  sra          a5, a5, t3
                  lui          s6, 736714
                  ori          sp, s6, -53
                  slli         zero, s7, 23
                  ori          t0, t0, 1147
                  srai         a4, t5, 12
                  sra          a0, s9, a5
                  slli         t0, a7, 28
                  or           s2, s11, a7
                  slt          s8, a0, t0
                  and          t6, tp, a2
                  slli         tp, t1, 2
                  or           t4, a0, s1
                  slt          s4, t2, a0
                  xori         t0, sp, -1854
                  or           s3, s10, t1
                  or           t2, s0, a1
                  lui          s4, 935707
                  slti         gp, t4, 1310
                  slti         s10, gp, -1899
                  sub          s6, gp, t6
                  or           t4, s11, t2
                  srli         a7, s3, 15
                  sra          s6, t2, t4
                  or           s1, t0, s11
                  srli         t5, s8, 31
                  sltiu        t4, s5, 606
                  nop
                  slti         s8, t6, -1326
                  slt          t1, zero, a4
                  or           t1, s8, zero
                  sub          gp, ra, s1
                  and          t4, a6, t6
                  sltiu        t2, gp, 1290
                  xor          s10, s8, a5
                  slti         t0, s8, 1601
                  add          sp, t3, a6
                  sll          s4, t0, s8
                  ori          t4, a7, 1038
                  andi         s8, sp, -839
                  ori          s8, t5, -1873
                  ori          s0, zero, 890
                  srai         zero, a1, 17
                  and          a4, s11, t6
                  xori         t2, a0, 1151
                  andi         t0, gp, -1760
                  and          s4, a6, ra
                  sub          s4, t5, t0
                  addi         a2, t4, -1670
                  ori          s6, s6, -1503
                  srai         s8, s0, 17
                  sll          zero, a4, s8
                  srl          a7, tp, t1
                  slti         a2, t6, -812
                  slli         s10, t1, 2
                  slt          s5, s0, t2
                  slt          s3, s10, t5
                  xor          gp, t4, t0
                  sltu         tp, tp, s7
                  slt          s7, a1, t5
                  andi         s8, t4, -1629
                  slli         t4, s10, 5
                  slli         t1, s6, 4
                  sll          s0, sp, a0
                  slli         a6, s4, 13
                  slli         zero, s1, 27
                  sll          s11, a0, s6
                  xori         a4, t3, 1614
                  lui          s1, 888438
                  slli         a6, s3, 25
                  sltiu        a5, s3, -1938
                  srl          s0, s1, s8
                  srli         t4, s11, 29
                  srl          a6, s9, a4
                  srl          a7, s8, a3
                  add          ra, t0, t4
                  sub          s0, a3, a0
                  slt          a7, s1, s5
                  sltiu        a4, a3, 1880
                  nop
                  or           t4, t0, a7
                  and          t0, t6, s6
                  sltu         zero, tp, a3
                  slti         s3, s11, 2033
                  sltu         a6, a0, s9
                  sub          a4, a2, t1
                  addi         a2, s9, -823
                  sra          tp, tp, sp
                  slt          s6, s3, a2
                  xori         s5, s7, -1927
                  nop
                  sll          s0, t2, a4
                  sltu         t4, s0, s0
                  sll          s9, s11, a6
                  srai         a7, t2, 20
                  or           t4, s2, sp
                  sub          s4, a7, a5
                  slt          t0, t0, s2
                  srl          ra, t2, s0
                  sltu         a4, s3, a4
                  addi         sp, t6, -1167
                  slti         gp, s8, -146
                  srai         s5, s10, 0
                  srai         a2, s6, 22
                  srl          a2, t0, gp
                  addi         t4, zero, 1639
                  andi         a2, s0, 1181
                  lui          s4, 548077
                  sll          t5, s7, t1
                  xor          tp, t4, tp
                  or           t4, a4, s2
                  addi         a4, zero, 672
                  sltiu        gp, a0, 1220
                  or           t0, t1, zero
                  sltu         a5, a4, t0
                  srai         t2, s0, 28
                  auipc        s9, 283152
                  srli         a6, s3, 16
                  sltiu        t5, t2, -1264
                  srai         t5, t4, 23
                  slti         a5, gp, 1707
                  sub          t6, t0, gp
                  slt          s10, t1, t1
                  sub          s9, t2, s3
                  add          a7, s2, s3
                  slti         s1, s3, -1590
                  slti         t6, a1, -1876
                  slti         a6, zero, 282
                  and          sp, s4, a0
                  srli         ra, s8, 13
                  sll          t1, s8, a6
                  sll          a2, ra, s3
                  srl          s5, s3, s4
                  srli         s4, s9, 2
                  sltu         tp, s9, a4
                  nop
                  lui          s6, 475793
                  sltu         t2, s2, sp
                  add          s8, a7, a6
                  or           t0, s9, zero
                  or           t2, ra, a4
                  xori         t4, a4, -2011
                  andi         tp, t1, 671
                  sltiu        gp, t2, 1352
                  auipc        s8, 736136
                  andi         s2, a7, -880
                  xori         a4, a3, -1291
                  nop
                  slli         t0, tp, 17
                  lui          s7, 329077
                  slt          s0, a2, a4
                  slli         s10, a5, 13
                  and          s7, s9, s9
                  xor          a7, a2, a0
                  sra          tp, s5, a3
                  and          s9, s0, a1
                  sub          gp, a6, sp
                  slli         s8, s9, 20
                  slti         s8, gp, -1553
                  xori         zero, a2, 1309
                  xor          s10, a0, s6
                  sltiu        zero, t1, 1532
                  or           t0, t6, t6
                  or           a6, s9, s11
                  slti         a7, a2, 1321
                  srl          s1, sp, s10
                  xor          s11, s7, s1
                  slt          ra, a1, sp
                  sltu         zero, t5, a3
                  ori          a7, a4, -1193
                  srl          s7, a1, s2
                  lui          s4, 598758
                  srli         s1, sp, 28
                  slli         s2, t1, 1
                  slli         s2, t5, 3
                  lui          a7, 615357
                  xori         a6, a7, -786
                  sltu         a0, a5, sp
                  addi         t4, a5, 1080
                  ori          a5, s11, 1987
                  nop
                  andi         a0, s3, 1706
                  sll          a2, a2, s0
                  slti         s5, s8, -794
                  sub          s5, t1, a4
                  slt          sp, t3, t6
                  xor          t4, a3, s5
                  xor          s9, t2, t6
                  sltu         s0, ra, s6
                  srli         s0, zero, 22
                  andi         t4, sp, -1341
                  sltiu        a7, t6, -1024
                  auipc        a0, 1026651
                  lui          s2, 536868
                  sub          t4, t4, s10
                  srli         s8, tp, 8
                  xor          a5, t5, s1
                  sra          s10, s10, s3
                  srli         t2, sp, 1
                  slti         s6, s5, -1647
                  and          t6, s2, a1
                  andi         a0, s3, 563
                  xori         t5, t2, 333
                  xor          t2, a0, gp
                  auipc        s9, 1031932
                  srl          t6, a3, a2
                  sltiu        gp, t5, 243
                  ori          a4, s4, 28
                  sltu         a6, s7, sp
                  lui          s7, 913463
                  xor          a6, gp, a5
                  ori          a5, t5, -391
                  and          s5, a2, s7
                  srli         s9, a0, 1
                  lui          s0, 663961
                  slti         gp, a4, -1272
                  lui          s6, 361248
                  sltiu        s3, t2, 1813
                  slti         t2, s11, 82
                  lui          a6, 491736
                  srai         s2, sp, 28
                  xori         s3, a6, -1044
                  ori          s3, s6, 906
                  sra          t6, s5, sp
                  slli         t2, s11, 15
                  ori          s0, a0, 339
                  xori         ra, a2, 153
                  slt          s0, s1, gp
                  nop
                  sltu         ra, s11, zero
                  slli         a4, a0, 19
                  auipc        a6, 877736
                  auipc        zero, 941794
                  sub          s4, a7, s8
                  sltu         a4, t2, gp
                  xor          a4, a7, a3
                  auipc        s7, 141726
                  sltiu        a0, a6, 1748
                  ori          s4, t6, 657
                  slti         s10, a2, 2
                  auipc        t0, 7775
                  srli         t6, s11, 29
                  lui          a2, 182048
                  xori         s10, s5, 989
                  auipc        zero, 709659
                  addi         s6, a4, 2043
                  andi         s7, a1, 703
                  nop
                  lui          s10, 15598
                  xori         a7, ra, -1433
                  slli         sp, s0, 19
                  sub          a2, s3, gp
                  lui          t0, 648709
                  xori         gp, s10, 1528
                  nop
                  xori         a5, gp, 120
                  and          s9, a0, s11
                  addi         s1, s11, 352
                  slli         a4, t2, 28
                  or           s1, s4, a1
                  sltu         s0, s9, sp
                  sltiu        a7, s7, 1844
                  slti         t0, a6, 6
                  slt          a0, a4, s5
                  sltu         s0, ra, s4
                  xori         gp, s5, -1202
                  nop
                  srai         t0, t3, 6
                  sltu         gp, a6, t3
                  slt          sp, s1, s4
                  sltiu        s5, s4, -1025
                  add          t4, s7, sp
                  slt          s4, s11, t0
                  sltiu        t5, a2, 375
                  sub          s1, s11, s3
                  srl          t4, t6, s9
                  or           t1, a7, t5
                  auipc        s9, 230949
                  xor          a0, s9, s6
                  lui          s8, 453774
                  srl          zero, s11, a0
                  la x28, test_done
                  jalr x0, x28, 0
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
