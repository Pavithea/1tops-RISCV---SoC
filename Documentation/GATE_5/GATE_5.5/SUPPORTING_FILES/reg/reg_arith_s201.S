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
                  li x0, 0x8a47580c
                  li x1, 0xd93cde48
                  li x2, 0x0
                  li x3, 0xe23a9399
                  li x4, 0x0
                  li x5, 0x0
                  li x6, 0x0
                  li x8, 0xe162f4a5
                  li x9, 0xe
                  li x10, 0x1
                  li x11, 0x0
                  li x12, 0x21f51f85
                  li x13, 0x80000000
                  li x14, 0x3dd5514c
                  li x15, 0x8563427c
                  li x16, 0xc1ae7fb3
                  li x17, 0xfa2bc027
                  li x18, 0x5364c19a
                  li x19, 0x80000000
                  li x20, 0xbe0ca447
                  li x21, 0xf7f0e175
                  li x23, 0xa
                  li x24, 0x0
                  li x25, 0x6
                  li x26, 0xf4307c9d
                  li x27, 0xf
                  li x28, 0xa48038be
                  li x29, 0x80000000
                  li x30, 0x80000000
                  li x31, 0xf834d30e
                  la x22, user_stack_end
main:             xor          sp, a5, s2
                  nop
                  nop
                  srli         t4, t2, 13
                  slt          t0, tp, s8
                  srli         t1, s1, 25
                  xori         t6, t4, 409
                  slli         t0, s9, 7
                  srai         a4, t2, 20
                  slli         a7, s2, 29
                  ori          s3, t1, -318
                  add          a1, a4, t4
                  sra          a5, t0, s2
                  or           s10, a0, s3
                  nop
                  nop
                  and          a1, sp, a3
                  nop
                  or           s2, a7, s2
                  sltu         t0, a3, s0
                  slt          t1, a3, t1
                  slli         a0, s11, 14
                  sltiu        t4, s5, 1696
                  or           a7, s5, s1
                  or           a4, t2, t0
                  sra          a6, s7, tp
                  add          tp, a7, t6
                  nop
                  slt          s7, a7, t6
                  addi         t0, a7, -449
                  sll          t5, a1, t6
                  xori         s8, gp, -939
                  nop
                  sub          tp, s6, a3
                  auipc        t0, 725260
                  add          s10, s5, zero
                  sltu         s7, s7, s8
                  slti         t3, t5, 1604
                  lui          a0, 647401
                  sll          a2, s4, a5
                  xori         t3, s10, -1650
                  andi         s0, t3, -370
                  lui          a1, 714301
                  sltiu        s3, s2, -629
                  srli         tp, s10, 20
                  and          a3, ra, s4
                  lui          sp, 154325
                  andi         ra, s0, 361
                  xor          a6, ra, gp
                  ori          s4, s5, -1132
                  lui          gp, 174608
                  add          a1, t3, t3
                  xori         a2, gp, -225
                  xori         t4, a1, 1607
                  or           t4, t2, s2
                  add          a6, s0, t2
                  ori          a6, t2, 368
                  xor          a4, a3, a3
                  nop
                  add          t0, s6, s2
                  ori          a4, sp, 1739
                  xori         s0, t4, -370
                  and          t5, t5, t6
                  ori          t1, s9, -1631
                  auipc        s0, 733662
                  slt          s3, a4, gp
                  andi         a4, s2, 896
                  slli         zero, s3, 1
                  srl          t3, a3, gp
                  or           s7, s9, s0
                  or           t0, gp, a6
                  xor          s3, s10, s7
                  srl          t3, s1, zero
                  sll          s8, s6, s1
                  sll          sp, t4, s4
                  slt          t4, ra, s3
                  and          a2, a6, a2
                  xor          t0, s2, a1
                  andi         s5, s5, -1104
                  addi         a4, s1, 1137
                  xori         s1, s8, 1003
                  srl          ra, s2, sp
                  sub          t0, a3, t1
                  or           s5, a4, s10
                  andi         s4, a5, 1196
                  add          zero, tp, s4
                  addi         t6, a7, 112
                  or           a1, a0, t3
                  sra          sp, gp, t3
                  sltiu        t4, t1, 1052
                  ori          ra, s1, -644
                  nop
                  nop
                  nop
                  sll          zero, ra, a4
                  or           s5, sp, s10
                  or           gp, t0, a0
                  slli         gp, a0, 16
                  slt          s1, t5, s5
                  sll          s0, s3, t4
                  addi         s1, s3, -679
                  and          s2, s3, s0
                  andi         t5, s1, 1975
                  ori          a0, a5, 26
                  slli         t6, ra, 1
                  ori          a6, a4, 957
                  sltu         t0, t6, s11
                  sra          a6, s5, a4
                  srl          s3, s7, t0
                  or           a6, a6, t4
                  srl          a5, a2, a2
                  nop
                  sltiu        s7, s5, 1149
                  andi         s10, s6, -1752
                  and          t1, a3, t1
                  xori         a2, a5, 1041
                  sll          zero, s4, zero
                  addi         zero, t5, 1716
                  ori          s2, t1, 1614
                  and          s11, a7, t3
                  slli         a1, s7, 10
                  sll          s0, s3, s2
                  sra          gp, a2, s6
                  slt          t4, s2, t0
                  srai         t5, zero, 19
                  nop
                  sll          tp, t3, s11
                  add          t1, zero, s10
                  or           tp, a6, gp
                  slti         t6, s8, 1081
                  auipc        s4, 581661
                  ori          s7, gp, -819
                  sll          a5, zero, a6
                  sll          s1, a0, t2
                  sltiu        gp, s0, 1626
                  or           s11, a7, a1
                  and          s10, a3, a2
                  or           s8, s10, s2
                  add          tp, gp, ra
                  xori         s10, a0, 383
                  srli         t0, a0, 7
                  and          a0, s8, s7
                  slt          t0, s8, t3
                  xori         t3, t4, 465
                  add          s4, tp, s1
                  slli         t3, t4, 10
                  slt          a2, tp, s2
                  and          s2, gp, a5
                  and          t5, a2, s8
                  xori         s7, s3, -1336
                  sra          a4, t4, s6
                  addi         s3, s11, 263
                  ori          s10, a3, 1412
                  and          t6, s1, t5
                  xor          t3, s11, a0
                  add          zero, a6, s5
                  ori          a7, a2, 1299
                  add          s4, t5, a6
                  auipc        a2, 458553
                  or           s7, t0, s10
                  ori          zero, s8, -1335
                  xori         s10, a3, -1086
                  addi         gp, tp, 2001
                  or           s3, s11, tp
                  slti         s5, t6, -1369
                  lui          ra, 566106
                  nop
                  nop
                  auipc        s0, 119839
                  andi         a7, s6, -1023
                  lui          a6, 210108
                  sltiu        t4, zero, 707
                  or           a5, s11, sp
                  addi         gp, t4, 286
                  srl          ra, t0, gp
                  andi         a0, sp, 69
                  sltu         s10, a5, t1
                  sub          s7, a5, sp
                  andi         s5, sp, -202
                  srl          s3, s10, zero
                  lui          s7, 997047
                  sll          tp, zero, ra
                  srli         s1, ra, 30
                  addi         s7, t3, -75
                  srli         s8, s2, 29
                  lui          t5, 949049
                  or           t5, a4, a1
                  nop
                  slt          t6, s3, a4
                  nop
                  lui          s1, 127650
                  xor          s11, s0, ra
                  nop
                  sltu         t5, a0, a5
                  sll          s10, s7, s7
                  sll          t5, a6, a7
                  slti         s5, s11, 1073
                  sub          tp, t6, s1
                  and          s2, sp, s2
                  lui          a6, 577901
                  xori         s2, s11, 170
                  srl          a5, sp, a3
                  sltiu        tp, tp, 704
                  xor          tp, t6, a3
                  add          zero, s11, a5
                  sub          t4, t4, s6
                  sll          s1, tp, s6
                  or           a2, t6, s11
                  slti         t3, a2, 555
                  xori         t6, tp, 208
                  addi         t1, a4, 38
                  srai         a6, a5, 13
                  xori         a5, s3, -465
                  xori         s10, t3, 1796
                  lui          s7, 416601
                  add          t6, s5, a0
                  ori          t6, s0, -969
                  or           a3, a4, s6
                  xori         zero, a7, -726
                  lui          zero, 93424
                  slli         a3, a1, 7
                  srai         s5, s3, 11
                  and          sp, t6, a0
                  or           s10, sp, s4
                  ori          s5, s1, -286
                  andi         s10, sp, -230
                  sub          t1, zero, t2
                  auipc        s1, 163778
                  andi         ra, s5, -640
                  sub          a5, s11, a3
                  add          a7, t5, a7
                  sltu         a1, a4, a0
                  or           s0, a3, s8
                  slt          s10, ra, a5
                  sll          s4, s10, a0
                  nop
                  srli         s0, s11, 19
                  srai         a0, a5, 31
                  slti         a2, a2, -1466
                  sra          s8, gp, a4
                  xori         s8, s6, 1794
                  slti         ra, t2, 342
                  andi         s4, t5, 1493
                  xori         t0, t1, 434
                  xor          gp, s6, s7
                  srli         t0, s10, 28
                  srl          s1, s1, a3
                  lui          gp, 227727
                  sltu         sp, ra, s6
                  sltu         a5, t6, tp
                  srl          s3, s9, s3
                  slti         a4, a3, 1424
                  add          a0, s10, s10
                  xor          zero, t2, a5
                  srl          t5, t1, s10
                  addi         zero, zero, 32
                  or           s10, a6, t6
                  and          s7, t1, s11
                  nop
                  xor          a6, t2, s0
                  sra          s4, s3, t2
                  xor          a7, t2, s9
                  sltu         s3, t4, t4
                  srli         s11, s6, 17
                  lui          s7, 114432
                  add          t1, s2, s4
                  slli         t3, a1, 1
                  srl          s10, t5, s5
                  slli         zero, a0, 19
                  add          a1, s0, s9
                  slli         sp, sp, 4
                  lui          s5, 678556
                  ori          s8, s2, -324
                  sltiu        s11, t5, 1175
                  srli         a5, s8, 26
                  andi         a2, a1, 1018
                  slti         a5, a3, -2030
                  nop
                  nop
                  ori          s5, a7, -880
                  sltu         a5, t2, a6
                  sltu         a0, a5, t5
                  xor          a6, a7, a1
                  sltiu        s2, s5, -173
                  and          t6, gp, a6
                  ori          a0, t4, 84
                  slt          t4, a3, t1
                  srli         gp, s3, 25
                  xori         a1, s6, 1225
                  xor          s8, s5, s4
                  lui          s11, 863631
                  slt          s11, s11, s0
                  and          a2, s1, t1
                  lui          s7, 901709
                  srli         ra, s8, 7
                  srli         a2, tp, 26
                  sltu         a0, s10, s11
                  slli         a6, a2, 4
                  add          s5, ra, s7
                  slt          a4, sp, sp
                  sltiu        a7, t3, -1372
                  sll          s11, s3, a4
                  addi         a5, s2, 167
                  srl          s0, s1, s2
                  srai         t0, s0, 25
                  sub          a3, s9, ra
                  slli         s8, s5, 24
                  auipc        a5, 2501
                  xor          zero, s8, s5
                  or           t0, a7, s9
                  srli         a5, a6, 18
                  or           gp, t0, tp
                  sltu         s8, t3, s5
                  slti         a4, t0, 917
                  xori         s10, s6, -1038
                  sltu         s8, a1, sp
                  sltu         s0, a6, s9
                  and          t0, t2, s9
                  sra          a5, a6, a6
                  ori          s2, a3, -206
                  lui          gp, 206826
                  ori          tp, a6, 128
                  or           a5, s8, s5
                  srl          zero, s3, s6
                  sra          s0, zero, a0
                  slti         t1, ra, 160
                  add          s0, a3, s11
                  slt          s2, a1, a0
                  sltiu        tp, tp, 1351
                  srli         t0, a6, 7
                  addi         a0, a2, 828
                  xor          zero, s8, t5
                  nop
                  slli         t6, a5, 29
                  xor          s5, s6, a3
                  and          s5, tp, t3
                  slli         a0, t5, 9
                  srl          a7, t4, a0
                  srai         zero, s5, 20
                  or           a2, s8, s7
                  nop
                  srl          s1, a6, t3
                  srai         a0, s10, 16
                  addi         gp, s2, -1227
                  or           s11, ra, tp
                  add          gp, t5, a3
                  xori         s1, a2, 893
                  sub          s2, gp, a6
                  sub          a7, s1, a4
                  sll          t6, s4, s11
                  ori          gp, zero, 1201
                  addi         s4, t1, -1826
                  sltiu        s5, a6, -2007
                  srl          a6, s7, s10
                  add          t6, gp, s6
                  slt          s10, s9, s1
                  slti         s1, s6, -1163
                  sra          t3, zero, s3
                  sltiu        t6, s9, -1958
                  srli         a3, ra, 10
                  nop
                  slti         zero, s2, 888
                  auipc        a4, 229861
                  srai         t0, t2, 30
                  and          s1, a6, gp
                  sltu         a7, a1, a1
                  xor          a6, sp, s8
                  xor          s11, a7, s4
                  ori          s10, tp, -420
                  lui          s11, 938372
                  andi         t6, s1, -1286
                  add          zero, s5, s0
                  sra          t4, s10, a2
                  sltiu        s8, a5, -926
                  slt          t3, t0, s3
                  and          t4, a5, ra
                  slt          t1, t5, a1
                  and          a3, s7, s8
                  slti         s3, sp, 1781
                  sra          zero, t0, t0
                  srl          tp, t5, a7
                  slli         s11, s9, 20
                  and          tp, s0, tp
                  addi         a3, a6, -1774
                  ori          s1, s11, -1537
                  and          a3, sp, ra
                  add          sp, t0, a6
                  add          t3, tp, sp
                  lui          s0, 219874
                  slt          t1, t2, s10
                  ori          t0, t2, -1281
                  slt          t1, a1, s7
                  sub          s7, t2, a6
                  sub          a5, a5, zero
                  ori          t1, s0, 1690
                  or           t0, s9, gp
                  nop
                  add          s3, s8, ra
                  or           s1, t6, zero
                  sll          s5, zero, gp
                  nop
                  or           t0, s9, s9
                  auipc        t6, 1002187
                  slti         a0, a4, 1366
                  auipc        s5, 714678
                  sub          a2, a4, t6
                  sltu         a1, ra, s2
                  add          t6, zero, s11
                  srli         a2, s6, 8
                  xori         s5, gp, 641
                  sub          a5, s10, s8
                  srai         a7, t3, 30
                  slli         s4, a4, 23
                  auipc        s8, 547310
                  auipc        t0, 294981
                  slti         t0, s10, 1327
                  sll          t4, ra, gp
                  and          t6, s6, s3
                  slti         ra, t0, -1711
                  sll          s10, a4, s5
                  slt          ra, a3, t2
                  slti         s2, a7, -393
                  sltiu        t4, a4, 390
                  slt          a0, t0, s1
                  srli         a7, a7, 23
                  auipc        a4, 244403
                  auipc        s4, 61315
                  srl          t6, sp, s2
                  slli         tp, s0, 17
                  ori          s2, t6, -1148
                  slti         s0, s2, -1920
                  nop
                  andi         s5, a6, -1781
                  sltiu        s1, t0, 206
                  sub          s3, a2, s4
                  slli         sp, a4, 4
                  srl          s3, ra, t1
                  sltu         s5, t4, s7
                  xor          s4, s7, s1
                  srai         t1, tp, 7
                  nop
                  sltiu        t3, s8, -878
                  andi         a3, t3, -848
                  auipc        a5, 98285
                  slt          s3, s8, t0
                  sltiu        a2, s2, -1205
                  andi         tp, s4, -1146
                  and          tp, s7, a3
                  srl          s1, t3, t0
                  srli         a3, gp, 21
                  srl          a7, s9, t6
                  nop
                  slli         a3, t3, 3
                  addi         s2, s5, 1698
                  ori          t1, t1, 1495
                  ori          a5, t3, 1044
                  sltiu        t4, s6, -415
                  srli         a6, s10, 5
                  nop
                  addi         s1, s2, 1719
                  slli         a4, a7, 21
                  nop
                  sra          s0, s8, s5
                  auipc        t1, 772729
                  nop
                  sll          s2, ra, s0
                  sltu         a4, a6, s9
                  and          s8, sp, a3
                  and          a4, s8, gp
                  ori          a3, a7, -369
                  slli         s10, a5, 0
                  sll          gp, t3, a4
                  auipc        t1, 308830
                  slli         s11, s0, 26
                  and          a5, s2, s11
                  srl          t0, ra, sp
                  sub          a1, a5, s1
                  xor          zero, s5, tp
                  sll          s5, s7, t6
                  slti         s1, s3, -1448
                  sub          s10, sp, s3
                  sltu         s3, ra, s4
                  srai         s0, s1, 21
                  sltu         s8, s0, a3
                  ori          ra, s1, 559
                  nop
                  slli         a6, tp, 28
                  auipc        s1, 897621
                  lui          s8, 248769
                  xor          s5, t2, s0
                  sra          t3, t3, s6
                  srli         t0, s1, 24
                  sra          s11, a7, s8
                  xori         t5, a3, -2035
                  auipc        t0, 165154
                  srai         a3, a2, 10
                  sltu         t3, ra, a7
                  or           s4, a2, s2
                  ori          a4, a4, -377
                  addi         ra, s1, 205
                  auipc        s10, 1008528
                  auipc        t6, 273277
                  andi         s8, t3, -1813
                  and          s8, a7, t3
                  slt          s7, gp, t2
                  sltu         ra, t5, zero
                  addi         a0, s7, 1584
                  srli         t4, a7, 12
                  ori          a3, t1, 830
                  sltu         s11, a5, sp
                  srai         a7, t3, 27
                  slt          s8, t1, zero
                  add          s8, s11, a1
                  sltiu        t1, t1, 42
                  sra          s5, t4, a3
                  sra          t1, s9, a4
                  lui          s7, 917563
                  srl          a7, ra, t2
                  sra          a6, s2, t0
                  slt          sp, a1, s4
                  addi         s2, gp, -512
                  xor          s7, t1, t5
                  auipc        a4, 970191
                  lui          s4, 973448
                  nop
                  slti         a3, s9, 1317
                  nop
                  slt          s1, s10, t2
                  addi         s7, s5, -1434
                  slti         a0, t2, -1584
                  xori         t5, a0, -1098
                  nop
                  sll          a1, a5, s1
                  slli         ra, s4, 29
                  srai         t1, t2, 23
                  slt          t3, s3, t3
                  sltiu        a6, ra, -482
                  xor          a5, s11, s5
                  slli         s8, s10, 16
                  sub          s2, t4, a0
                  srli         t5, a1, 21
                  lui          a1, 5537
                  sub          sp, a4, t6
                  addi         s11, a1, 1253
                  sltiu        s8, t1, 842
                  slli         a1, sp, 21
                  sub          a1, s10, zero
                  sub          tp, s10, t4
                  or           a6, t4, a4
                  lui          s11, 872405
                  xor          s3, a0, a6
                  srai         a7, t1, 17
                  sltiu        t0, t2, 1610
                  ori          s2, s6, -940
                  slt          s10, a3, a1
                  xori         sp, s5, 522
                  xori         s0, s3, -624
                  nop
                  srli         a5, t1, 22
                  lui          t6, 8287
                  xor          a5, gp, t4
                  sll          sp, a1, zero
                  sltiu        a0, s7, -729
                  sra          t6, s0, s5
                  and          a5, ra, s10
                  lui          s2, 636877
                  slt          s1, t0, t0
                  lui          t5, 251412
                  or           s4, s0, s2
                  auipc        s3, 67239
                  add          t0, s11, t4
                  ori          s8, s3, -1942
                  and          ra, s9, t0
                  or           s4, s6, t2
                  srl          t4, t2, a3
                  slt          s10, s3, t6
                  srai         t1, t5, 19
                  sll          s3, s7, s7
                  slti         s11, s5, -358
                  lui          a1, 640320
                  sltu         a3, s3, a6
                  ori          s8, a0, -790
                  or           ra, s3, s3
                  sltu         a4, sp, t1
                  slti         s8, s2, 185
                  xori         s5, s5, -1873
                  srai         sp, a7, 5
                  slli         t4, a0, 4
                  add          s1, s5, s9
                  slt          s1, s2, s10
                  slti         s1, t5, 621
                  addi         a5, s1, -323
                  ori          ra, s1, -1106
                  sll          s3, s0, s2
                  ori          s4, tp, -891
                  add          a1, a6, tp
                  xor          ra, s10, zero
                  sll          t0, a7, s8
                  xori         s8, a1, 152
                  or           s7, s6, s0
                  slti         s10, sp, -305
                  sra          s4, gp, tp
                  sltu         s0, a5, t0
                  sll          s5, t3, a2
                  or           gp, s7, s9
                  srli         t6, a6, 17
                  srai         sp, t2, 20
                  nop
                  slti         s8, s6, -679
                  xori         s10, tp, -1863
                  auipc        s10, 931651
                  slti         s0, s5, 1872
                  srli         a3, a2, 29
                  srai         t0, t5, 23
                  ori          t0, s6, -942
                  srli         a5, t5, 12
                  slt          s8, zero, ra
                  ori          s3, t5, -184
                  andi         a5, s8, 763
                  slti         sp, gp, -1205
                  sll          a0, s7, t1
                  ori          ra, t4, 1516
                  add          a5, s1, s10
                  sub          sp, a6, t3
                  xori         s10, sp, 251
                  xori         t6, a3, 1861
                  slti         t4, tp, -363
                  auipc        s2, 84790
                  or           t5, s0, s8
                  or           s3, ra, t4
                  nop
                  sltu         sp, t4, s10
                  srai         t6, s2, 1
                  slli         s8, t4, 21
                  nop
                  and          a0, a6, t3
                  sltiu        a0, a6, 1073
                  slt          s7, t4, t2
                  and          gp, s0, s10
                  sltiu        s4, gp, 991
                  andi         s0, a1, 1626
                  xor          t1, a2, a5
                  slt          t6, a4, s4
                  nop
                  or           t6, ra, t1
                  sra          s0, a5, a6
                  sra          t6, s7, s11
                  sltiu        t6, s3, -1507
                  slt          a2, s9, a2
                  andi         s5, t5, -839
                  sll          a3, t2, s1
                  ori          a5, sp, -131
                  sll          s11, t2, s9
                  slt          t5, t1, s0
                  nop
                  sra          s1, s4, a1
                  sll          t6, a0, s8
                  sub          a1, a2, a2
                  sra          t3, tp, t0
                  lui          a2, 780189
                  add          ra, s7, s3
                  add          gp, s3, a1
                  sltu         s5, t0, t1
                  andi         sp, s10, 1969
                  sltiu        s2, s10, 724
                  sub          s1, a6, a1
                  ori          a6, a5, -1818
                  sll          s3, s0, t0
                  addi         s1, gp, 1944
                  slti         s5, sp, -479
                  sll          tp, s5, s7
                  srl          s7, a2, s7
                  add          s10, t1, t3
                  add          gp, s8, s5
                  ori          s3, t3, -1306
                  or           zero, sp, tp
                  sltu         s3, s11, t4
                  ori          s0, a7, 1549
                  andi         t4, s10, -705
                  srl          t6, s9, a4
                  sltu         tp, t6, a0
                  add          tp, a3, s9
                  sra          s5, a7, a7
                  ori          a7, s11, -1807
                  xor          t1, ra, s1
                  andi         t5, a3, 1975
                  xori         s4, sp, -793
                  slti         a2, t2, -1160
                  sll          s11, s7, t0
                  sltu         a7, s9, s7
                  slt          t3, s9, s11
                  or           t6, s3, t1
                  lui          a5, 271865
                  and          a4, t0, s3
                  slt          t1, t5, tp
                  sltu         tp, a4, s10
                  add          s5, ra, s3
                  sll          a7, a5, zero
                  sub          t1, t3, a5
                  sll          t5, t4, a4
                  sub          t4, s5, s11
                  add          a7, s3, a5
                  sub          ra, a6, a2
                  sub          sp, s7, t3
                  lui          a1, 210411
                  add          a6, a0, tp
                  sub          zero, s7, a4
                  sub          tp, s1, s8
                  addi         a7, zero, 892
                  sra          a2, s11, t2
                  or           s8, gp, s3
                  sll          t0, s6, s2
                  srai         zero, t6, 28
                  slli         tp, s6, 19
                  or           s8, t1, s3
                  sub          a3, a1, s4
                  slli         t1, sp, 9
                  srli         a2, s9, 20
                  slti         s1, a4, 1632
                  sra          s3, t4, t4
                  slti         t6, gp, 1862
                  xor          a1, sp, t0
                  or           a7, t2, s4
                  slt          gp, a5, s1
                  ori          a0, a7, 1156
                  slli         t6, a1, 5
                  add          ra, a1, s7
                  addi         a1, a7, -30
                  ori          t4, a4, -117
                  addi         a3, s1, 1807
                  xor          t5, s0, s4
                  srli         a5, s6, 25
                  xori         a2, a6, 271
                  srl          gp, t0, a4
                  lui          t5, 75812
                  and          t6, t4, t2
                  sll          t6, s9, s7
                  andi         s5, t2, -1734
                  sll          s8, s11, t3
                  or           a4, t6, s3
                  slt          a1, a4, t1
                  sll          s5, t6, s3
                  lui          a4, 832491
                  nop
                  sll          t1, t3, t4
                  or           zero, sp, t2
                  sra          t0, t0, t3
                  slt          s0, s7, s0
                  slti         t0, s1, 816
                  xor          s10, s1, s7
                  sll          ra, s1, s7
                  lui          s5, 608540
                  sra          s5, t4, t5
                  andi         s7, t6, 414
                  sltu         t0, a0, s8
                  sub          t5, s7, ra
                  srl          a3, t2, zero
                  nop
                  xori         s2, t5, 2002
                  xor          a3, t0, gp
                  srai         zero, t6, 11
                  srl          a7, s8, s2
                  xor          ra, s0, t2
                  sltu         zero, s2, s7
                  add          t6, t2, s10
                  ori          s1, a6, -1583
                  add          a4, s8, s5
                  nop
                  sltiu        s7, t6, -637
                  sltu         a7, t6, gp
                  slt          a3, tp, a6
                  xor          a1, t2, s7
                  sltu         a5, t3, a7
                  slli         zero, s3, 7
                  slt          t4, a7, t1
                  srl          t5, s2, a1
                  ori          a1, s7, -1947
                  sub          t4, s6, a3
                  or           s2, s0, t5
                  sll          s3, s11, t1
                  ori          a3, tp, 257
                  slli         sp, s9, 15
                  sltu         s4, s2, s2
                  nop
                  xor          s0, sp, a6
                  ori          t0, a2, -479
                  slli         a1, s6, 11
                  andi         tp, a6, 1936
                  xori         a3, a0, 1821
                  andi         s2, a3, 45
                  slt          a1, a1, s0
                  sltu         s4, sp, a2
                  xori         zero, ra, 342
                  srli         a3, t5, 17
                  xor          sp, s7, t6
                  xor          a6, s10, a4
                  sra          t6, a0, ra
                  auipc        a2, 686662
                  slti         t6, s4, -1414
                  andi         s8, s10, 1314
                  sll          ra, a0, s0
                  and          a0, ra, gp
                  sub          s3, a1, a1
                  add          a3, a1, a4
                  auipc        ra, 866872
                  slli         a2, s4, 26
                  sltiu        a6, ra, -718
                  slt          a5, s9, a4
                  sll          t0, t3, s0
                  sub          s0, ra, t1
                  sub          s11, s4, s11
                  ori          sp, s9, 1542
                  sltu         t6, a4, zero
                  srl          a6, t1, t2
                  ori          a0, s5, 564
                  srli         a7, s8, 5
                  slti         ra, s3, -1360
                  auipc        a4, 978495
                  nop
                  srli         a7, t4, 1
                  nop
                  srl          s3, s10, a6
                  or           a5, a2, s2
                  xori         s10, t3, -753
                  addi         t3, a6, -1067
                  slt          gp, s9, a7
                  ori          a0, t4, -1968
                  slli         tp, s2, 30
                  ori          s4, s8, 157
                  sub          t5, a6, s4
                  addi         s8, s9, -637
                  addi         t0, s6, -1226
                  and          s1, s11, t1
                  and          s5, s1, t6
                  addi         a5, t1, -1565
                  slli         a5, t4, 21
                  slli         a0, s1, 0
                  xor          s2, t2, s9
                  sra          s10, s9, t4
                  xori         a5, zero, -1398
                  andi         t6, s3, 1589
                  auipc        s5, 396051
                  nop
                  ori          a1, gp, -1812
                  sltu         t0, s11, s0
                  xor          s3, a3, a1
                  sltiu        s0, sp, -640
                  nop
                  srl          t5, s7, s3
                  srai         t4, gp, 25
                  slli         s3, s7, 29
                  addi         a4, s1, 1300
                  xor          a4, t5, t1
                  srai         s11, t4, 11
                  slli         t0, a2, 15
                  sltu         s7, s1, s5
                  srai         ra, s8, 30
                  srl          t6, sp, a5
                  auipc        t6, 651704
                  and          tp, a0, t2
                  or           s3, s4, a4
                  lui          a2, 691596
                  addi         t0, s10, 352
                  sub          a4, s11, s8
                  sub          ra, t2, s0
                  addi         t1, t3, 1846
                  slli         t3, s1, 8
                  sra          sp, ra, s9
                  sltu         t6, t5, s0
                  addi         a4, s1, 1483
                  srl          sp, a5, a3
                  slli         ra, s4, 27
                  sll          a0, s3, s8
                  srai         a7, a1, 3
                  and          a3, a1, a2
                  sll          sp, t2, t6
                  add          s3, t4, a6
                  auipc        a2, 23816
                  slli         s7, t0, 14
                  sltu         a1, a4, tp
                  slt          t6, a6, a1
                  lui          s7, 737224
                  srl          t5, tp, tp
                  slli         s3, a7, 11
                  sub          s8, a3, t1
                  sltu         a5, a1, zero
                  slt          s0, t5, a1
                  sltu         t3, a6, gp
                  auipc        a7, 156107
                  xori         s11, a3, 273
                  and          s4, t2, a2
                  and          s0, s8, a4
                  sltiu        s10, s11, -2
                  slti         zero, s10, -1245
                  auipc        t6, 658973
                  lui          t6, 345718
                  xor          a2, zero, s0
                  slti         a4, t6, 2006
                  sltiu        a1, gp, -24
                  or           t4, a1, t4
                  srli         s11, s11, 5
                  xori         s5, t4, -1831
                  nop
                  and          t5, ra, a2
                  nop
                  srl          zero, a6, t2
                  xori         t5, a0, 219
                  srai         s10, t5, 9
                  add          s2, t5, zero
                  sltiu        s8, a5, -146
                  ori          t5, a6, -1315
                  srai         a3, s2, 29
                  ori          a2, ra, 292
                  slt          t1, s1, a7
                  or           s11, s7, a2
                  slt          t1, s5, s0
                  sra          a1, t2, t0
                  ori          s7, s5, -843
                  auipc        s5, 330467
                  lui          t5, 959806
                  nop
                  srai         a0, t0, 20
                  auipc        s0, 855344
                  sub          a3, a0, a1
                  addi         t5, zero, -810
                  srai         s1, ra, 5
                  sltu         s4, t2, a5
                  lui          t1, 501833
                  andi         t4, a3, -2014
                  sub          t6, t1, s6
                  add          t5, t2, a7
                  srai         a4, s5, 7
                  sra          a7, a1, s5
                  sltu         t4, a1, s10
                  sra          a0, s5, s7
                  srai         s3, s8, 23
                  slt          s2, t2, s10
                  slti         gp, s3, 1289
                  add          s1, s10, s8
                  slt          s1, s9, a5
                  or           s2, a0, a0
                  srli         a3, t5, 15
                  andi         s7, s7, 604
                  sub          t0, s0, zero
                  sltiu        gp, s4, 570
                  nop
                  ori          a1, s7, -158
                  auipc        s1, 976272
                  auipc        a1, 644395
                  nop
                  addi         t6, s10, -1232
                  sra          t0, gp, t3
                  xori         a5, t4, -1052
                  slt          t6, a4, a3
                  andi         a1, a4, -780
                  sll          ra, s6, s7
                  sra          s0, s11, a3
                  slti         sp, sp, 1684
                  sltiu        a0, s10, 182
                  andi         gp, s4, 1835
                  xori         s7, t5, 1795
                  srli         a0, s5, 14
                  slt          a7, s9, tp
                  sltiu        s10, s3, 1147
                  srai         a0, a1, 2
                  slli         a4, s11, 4
                  lui          t6, 908971
                  slti         tp, gp, 505
                  auipc        gp, 599461
                  slti         a2, a7, 2036
                  sll          t5, s0, s5
                  andi         a7, a4, -539
                  addi         s2, s6, -1222
                  srai         t4, t3, 30
                  add          s2, t5, a5
                  srl          a1, s3, t4
                  ori          a6, gp, -364
                  and          s1, s6, s5
                  xori         tp, gp, -1727
                  slli         tp, s10, 9
                  srai         s4, s9, 16
                  andi         t1, s5, -469
                  add          a5, a3, s1
                  xor          a0, zero, a3
                  xori         a0, s10, 838
                  sltiu        t3, a3, 1526
                  or           t4, a0, a1
                  addi         sp, s4, -989
                  nop
                  sltiu        s1, a7, 171
                  sub          s0, ra, s8
                  xori         s10, gp, -1044
                  addi         s1, t4, -1065
                  andi         t6, t4, 355
                  lui          gp, 1041358
                  slti         a6, a4, -584
                  srli         a6, s6, 24
                  slt          a1, s7, s3
                  sub          t3, a7, s9
                  and          a0, t0, s7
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
