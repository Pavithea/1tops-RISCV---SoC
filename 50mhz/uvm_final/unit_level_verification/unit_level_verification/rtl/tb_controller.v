`timescale 1ns/1fs
module tb_controller;
reg [6:0] opcode; reg [2:0] funct3; reg [6:0] funct7;
reg [11:0] funct12; reg [4:0] rs1, rd; reg br_taken;
wire [3:0] aluop; wire rf_en,sel_a,sel_b,rd_en,wr_en;
wire [1:0] wb_sel; wire [2:0] mem_acc_mode,br_type;
wire br_take,csr_rd,csr_wr,is_mret,is_ecall,is_ebreak,illegal_inst;

integer pass_count,fail_count,test_count,directed_count,random_count;
integer i,seed,initial_seed;
reg [31:0] exp_vec,act_vec;

controller dut(
 .opcode(opcode),.funct3(funct3),.funct7(funct7),.funct12(funct12),
 .rs1(rs1),.rd(rd),.br_taken(br_taken),.aluop(aluop),.rf_en(rf_en),
 .sel_a(sel_a),.sel_b(sel_b),.rd_en(rd_en),.wr_en(wr_en),.wb_sel(wb_sel),
 .mem_acc_mode(mem_acc_mode),.br_type(br_type),.br_take(br_take),
 .csr_rd(csr_rd),.csr_wr(csr_wr),.is_mret(is_mret),.is_ecall(is_ecall),
 .is_ebreak(is_ebreak),.illegal_inst(illegal_inst));

controller_assertions u_controller_assertions (
 .opcode(opcode), .funct3(funct3), .funct7(funct7), .funct12(funct12),
 .rs1(rs1), .rd(rd), .br_taken(br_taken),
 .aluop(aluop), .rf_en(rf_en), .sel_a(sel_a), .sel_b(sel_b),
 .rd_en(rd_en), .wr_en(wr_en), .wb_sel(wb_sel),
 .mem_acc_mode(mem_acc_mode), .br_type(br_type), .br_take(br_take),
 .csr_rd(csr_rd), .csr_wr(csr_wr), .is_mret(is_mret),
 .is_ecall(is_ecall), .is_ebreak(is_ebreak),
 .illegal_inst(illegal_inst)
);

controller_coverage u_controller_coverage (
 .opcode(opcode), .funct3(funct3), .funct7(funct7), .funct12(funct12),
 .rs1(rs1), .rd(rd), .br_taken(br_taken),
 .aluop(aluop), .rf_en(rf_en), .rd_en(rd_en), .wr_en(wr_en),
 .br_take(br_take), .csr_rd(csr_rd), .csr_wr(csr_wr),
 .is_mret(is_mret), .is_ecall(is_ecall), .is_ebreak(is_ebreak),
 .illegal_inst(illegal_inst)
);

function [31:0] pack;
input [3:0] aop; input ren,sa,sb,rden,wren; input [1:0] wb;
input [2:0] mm,bt; input btk,crd,cwr,mret,ecall,ebrk,ill;
begin pack={4'b0,aop,ren,sa,sb,rden,wren,wb,mm,bt,btk,crd,cwr,mret,ecall,ebrk,ill,4'b0}; end
endfunction

task model;
input [6:0] op; input [2:0] f3; input [6:0] f7; input [11:0] f12;
input [4:0] s1,d; input btaken;
reg [3:0] aop; reg ren,sa,sb,rden,wren; reg [1:0] wb;
reg [2:0] mm,btyp; reg btk,crd,cwr,mret,ecall,ebrk,ill;
begin
 aop=0;ren=0;sa=1;sb=0;rden=0;wren=0;wb=2'b01;mm=3'b111;btyp=3'b011;
 btk=0;crd=0;cwr=0;mret=0;ecall=0;ebrk=0;ill=0;
 case(op)
  7'b0110011: begin
   ren=1; sa=1; sb=0;
   case(f3)
    3'b000: if(f7==0)aop=0; else if(f7==7'b0100000)aop=1; else begin ren=0;ill=1;end
    3'b001: if(f7==0)aop=2; else begin ren=0;ill=1;end
    3'b010: if(f7==0)aop=3; else begin ren=0;ill=1;end
    3'b011: if(f7==0)aop=4; else begin ren=0;ill=1;end
    3'b100: if(f7==0)aop=5; else begin ren=0;ill=1;end
    3'b101: if(f7==0)aop=6; else if(f7==7'b0100000)aop=7; else begin ren=0;ill=1;end
    3'b110: if(f7==0)aop=8; else begin ren=0;ill=1;end
    3'b111: if(f7==0)aop=9; else begin ren=0;ill=1;end
   endcase
  end
  7'b0010011: begin
   ren=1;sa=1;sb=1;
   case(f3)
    3'b000:aop=0; 3'b010:aop=3; 3'b011:aop=4; 3'b100:aop=5; 3'b110:aop=8; 3'b111:aop=9;
    3'b001: if(f7==0)aop=2; else begin ren=0;ill=1;end
    3'b101: if(f7==0)aop=6; else if(f7==7'b0100000)aop=7; else begin ren=0;ill=1;end
    default: begin ren=0;ill=1;end
   endcase
  end
  7'b0000011: begin
   ren=1;sa=1;sb=1;rden=1;wb=2'b10;
   case(f3) 0:mm=0;1:mm=1;2:mm=2;4:mm=3;5:mm=4;
    default: begin mm=7;ren=0;rden=0;ill=1;end endcase
  end
  7'b0100011: begin
   sa=1;sb=1;wren=1;
   case(f3) 0:mm=0;1:mm=1;2:mm=2;
    default: begin mm=7;wren=0;ill=1;end endcase
  end
  7'b1100011: begin
   sa=0;sb=1;btyp=f3;btk=btaken;
   if(f3==2 || f3==3) begin btk=0;ill=1;end
  end
  7'b0110111: begin ren=1;sa=0;sb=1;aop=4'b1010;end
  7'b0010111: begin ren=1;sa=0;sb=1;aop=0;end
  7'b1101111: begin ren=1;sa=0;sb=1;wb=0;btk=1;end
  7'b1100111: begin
   ren=1;sa=1;sb=1;wb=0;btk=1;
   if(f3!=0) begin ren=0;btk=0;ill=1;end
  end
  7'b0001111: begin if(f3!=0)ill=1;end
  7'b1110011: begin
   case(f3)
    3'b000: case(f12)
      12'h000: if(s1==0 && d==0)ecall=1; else ill=1;
      12'h001: if(s1==0 && d==0)ebrk=1; else ill=1;
      12'h105: if(!(s1==0 && d==0))ill=1;
      12'h302: if(s1==0 && d==0)mret=1; else ill=1;
      default: ill=1;
    endcase
    3'b001,3'b101: begin ren=1;wb=3;crd=(d!=0);cwr=1;end
    3'b010,3'b011,3'b110,3'b111: begin ren=1;wb=3;crd=1;cwr=1;end
    default: ill=1;
   endcase
  end
  default: ill=1;
 endcase
 exp_vec=pack(aop,ren,sa,sb,rden,wren,wb,mm,btyp,btk,crd,cwr,mret,ecall,ebrk,ill);
end
endtask

task check;
input [6:0] op; input [2:0] f3; input [6:0] f7; input [11:0] f12;
input [4:0] s1,d; input btaken; input [8*32-1:0] name;
begin
 opcode=op;funct3=f3;funct7=f7;funct12=f12;rs1=s1;rd=d;br_taken=btaken; #1;
 model(op,f3,f7,f12,s1,d,btaken);
 act_vec=pack(aluop,rf_en,sel_a,sel_b,rd_en,wr_en,wb_sel,mem_acc_mode,br_type,
              br_take,csr_rd,csr_wr,is_mret,is_ecall,is_ebreak,illegal_inst);
 test_count=test_count+1;
 if(act_vec===exp_vec) begin pass_count=pass_count+1;
   if(test_count<=directed_count)$display("[PASS] %-24s",name);
 end else begin fail_count=fail_count+1;
   $display("[FAIL] %-24s op=%02h f3=%h f7=%02h f12=%03h rs1=%0d rd=%0d bt=%b",name,op,f3,f7,f12,s1,d,btaken);
   $display(" expected=%08h actual=%08h",exp_vec,act_vec);
 end
end
endtask

initial begin
 pass_count=0;fail_count=0;test_count=0;directed_count=64;random_count=100000;
 initial_seed=1;if($value$plusargs("SEED=%d",initial_seed));seed=initial_seed;
 $display("============================================================");
 $display(" CONTROLLER UNIT VERIFICATION");
 $display("============================================================");

 // R-type legal/illegal
 check(7'b0110011,0,0,0,1,1,0,"ADD");
 check(7'b0110011,0,7'b0100000,0,1,1,0,"SUB");
 check(7'b0110011,1,0,0,1,1,0,"SLL");
 check(7'b0110011,2,0,0,1,1,0,"SLT");
 check(7'b0110011,3,0,0,1,1,0,"SLTU");
 check(7'b0110011,4,0,0,1,1,0,"XOR");
 check(7'b0110011,5,0,0,1,1,0,"SRL");
 check(7'b0110011,5,7'b0100000,0,1,1,0,"SRA");
 check(7'b0110011,6,0,0,1,1,0,"OR");
 check(7'b0110011,7,0,0,1,1,0,"AND");
 check(7'b0110011,0,7'b0000001,0,1,1,0,"R_INVALID");

 // I-type ALU
 check(7'b0010011,0,0,0,1,1,0,"ADDI");
 check(7'b0010011,2,0,0,1,1,0,"SLTI");
 check(7'b0010011,3,0,0,1,1,0,"SLTIU");
 check(7'b0010011,4,0,0,1,1,0,"XORI");
 check(7'b0010011,6,0,0,1,1,0,"ORI");
 check(7'b0010011,7,0,0,1,1,0,"ANDI");
 check(7'b0010011,1,0,0,1,1,0,"SLLI");
 check(7'b0010011,5,0,0,1,1,0,"SRLI");
 check(7'b0010011,5,7'b0100000,0,1,1,0,"SRAI");
 check(7'b0010011,1,7'b0100000,0,1,1,0,"SHIFT_INVALID");

 // Loads/stores
 check(7'b0000011,0,0,0,1,1,0,"LB");
 check(7'b0000011,1,0,0,1,1,0,"LH");
 check(7'b0000011,2,0,0,1,1,0,"LW");
 check(7'b0000011,4,0,0,1,1,0,"LBU");
 check(7'b0000011,5,0,0,1,1,0,"LHU");
 check(7'b0000011,7,0,0,1,1,0,"LOAD_INVALID");
 check(7'b0100011,0,0,0,1,0,0,"SB");
 check(7'b0100011,1,0,0,1,0,0,"SH");
 check(7'b0100011,2,0,0,1,0,0,"SW");
 check(7'b0100011,7,0,0,1,0,0,"STORE_INVALID");

 // Branches
 check(7'b1100011,0,0,0,1,0,0,"BEQ_NOT_TAKEN");
 check(7'b1100011,0,0,0,1,0,1,"BEQ_TAKEN");
 check(7'b1100011,1,0,0,1,0,1,"BNE_TAKEN");
 check(7'b1100011,4,0,0,1,0,1,"BLT_TAKEN");
 check(7'b1100011,5,0,0,1,0,1,"BGE_TAKEN");
 check(7'b1100011,6,0,0,1,0,1,"BLTU_TAKEN");
 check(7'b1100011,7,0,0,1,0,1,"BGEU_TAKEN");
 check(7'b1100011,2,0,0,1,0,1,"BR_INVALID");

 // Upper/jump/fence
 check(7'b0110111,0,0,0,0,1,0,"LUI");
 check(7'b0010111,0,0,0,0,1,0,"AUIPC");
 check(7'b1101111,0,0,0,0,1,0,"JAL");
 check(7'b1100111,0,0,0,1,1,0,"JALR");
 check(7'b1100111,1,0,0,1,1,0,"JALR_INVALID");
 check(7'b0001111,0,0,0,0,0,0,"FENCE");
 check(7'b0001111,1,0,0,0,0,0,"FENCE_I_UNSUPPORTED");

 // SYSTEM/CSR
 check(7'b1110011,0,0,12'h000,0,0,0,"ECALL");
 check(7'b1110011,0,0,12'h001,0,0,0,"EBREAK");
 check(7'b1110011,0,0,12'h105,0,0,0,"WFI_NOP");
 check(7'b1110011,0,0,12'h302,0,0,0,"MRET");
 check(7'b1110011,0,0,12'h777,0,0,0,"SYSTEM_UNKNOWN_FUNCT12");
 check(7'b1110011,0,0,12'h000,1,0,0,"ECALL_BAD_RS1");
check(7'b1110011,0,0,12'h001,1,0,0,"EBREAK_BAD_RS1");
check(7'b1110011,0,0,12'h105,0,1,0,"WFI_BAD_RD");
check(7'b1110011,0,0,12'h302,1,0,0,"MRET_BAD_RS1");
check(7'b1110011,0,0,12'h000,0,1,0,"ECALL_BAD_RD");
check(7'b1110011,0,0,12'h001,0,1,0,"EBREAK_BAD_RD");
check(7'b1110011,0,0,12'h105,1,0,0,"WFI_BAD_RS1");
check(7'b1110011,0,0,12'h302,0,1,0,"MRET_BAD_RD");
 check(7'b1110011,1,0,12'h300,1,1,0,"CSRRW");
 check(7'b1110011,1,0,12'h300,1,0,0,"CSRRW_RD_X0");
 check(7'b1110011,2,0,12'h300,0,1,0,"CSRRS_RS1_X0");
 check(7'b1110011,4,0,12'h300,1,1,0,"SYSTEM_RESERVED");
 check(7'b1111111,0,0,0,0,0,0,"UNKNOWN_OPCODE");

 $display("Starting %0d random controller vectors",random_count);
 for(i=0;i<random_count;i=i+1) begin
   check($random(seed),$random(seed),$random(seed),$random(seed),
         $random(seed),$random(seed),$random(seed),"RANDOM");
 end

 $display("============================================================");
 $display(" CONTROLLER UNIT TEST SUMMARY");
 $display("Directed tests : %0d",directed_count);
 $display("Random tests   : %0d",random_count);
 $display("Total tests    : %0d",test_count);
 $display("Pass count     : %0d",pass_count);
 $display("Fail count     : %0d",fail_count);
 $display("Initial seed   : %0d",initial_seed);
 $display("============================================================");
 if(fail_count==0 && pass_count==test_count &&
    test_count==directed_count+random_count) begin
   $display("[PASS] CONTROLLER UNIT SIGNOFF"); $display("* TEST PASS *"); $finish;
 end else begin
   $display("[FAIL] CONTROLLER UNIT SIGNOFF"); $display("* TEST FAIL *"); $finish(1);
 end
end
endmodule
