`include "ctrl_encode_def.v"
`timescale 1ns / 1ps

module CTRL(
    input  [6:0] Op,       // instr[6:0]
    input  [6:0] Funct7,   // instr[31:25]
    input  [2:0] Funct3,   // instr[14:12]
    input        Zero,     // 来自ALU的条件判断结果 (Zero[0])
    output       RegWrite, // 写寄存器堆使能
    output       MemWrite, // 写数据存储器使能
    output [2:0] EXTOp,    // 立即数扩展控制
    output [4:0] ALUOp,    // ALU运算类型
    output [2:0] NPCOp,    // 下一条PC选择
    output       ALUSrc,   // ALU B端选择: 0=RD2, 1=immout
    output [2:0] DMType,   // 访存粒度(字/半字/字节)
    output [1:0] WDSel     // 写回RF数据源: 00=ALU, 01=DM, 10=PC+4
);
    // 1. 识别指令大类 (opcode)
    wire rtype   = (Op == 7'b0110011); // R-type: add, sub, sll, srl, sra
    wire itype_r = (Op == 7'b0010011); // I-type算术: addi 等
    wire itype_l = (Op == 7'b0000011); // I-type读内存: lw, lh, lb, lhu, lbu
    wire stype   = (Op == 7'b0100011); // S-type写内存: sw, sh, sb
    wire btype   = (Op == 7'b1100011); // B-type分支: beq, bne, blt, bge, bltu, bgeu
    wire i_jal   = (Op == 7'b1101111); // J-type: jal
    wire i_jalr  = (Op == 7'b1100111) & (Funct3 == 3'b000); // I-type: jalr

    // 2. 识别具体指令
    // R-type
    wire i_add = rtype & (Funct3 == 3'b000) & (Funct7 == 7'b0000000);
    wire i_sub = rtype & (Funct3 == 3'b000) & (Funct7 == 7'b0100000);
    wire i_sll = rtype & (Funct3 == 3'b001) & (Funct7 == 7'b0000000);
    wire i_srl = rtype & (Funct3 == 3'b101) & (Funct7 == 7'b0000000);
    wire i_sra = rtype & (Funct3 == 3'b101) & (Funct7 == 7'b0100000);

    // I-type 算术
    wire i_addi = itype_r & (Funct3 == 3'b000);

    // Load & Store
    wire i_lb  = itype_l & (Funct3 == 3'b000);
    wire i_lh  = itype_l & (Funct3 == 3'b001);
    wire i_lw  = itype_l & (Funct3 == 3'b010);
    wire i_lbu = itype_l & (Funct3 == 3'b100);
    wire i_lhu = itype_l & (Funct3 == 3'b101);

    wire i_sb  = stype & (Funct3 == 3'b000);
    wire i_sh  = stype & (Funct3 == 3'b001);
    wire i_sw  = stype & (Funct3 == 3'b010);

    // B-type (6种条件分支全部支持！)
    wire i_beq  = btype & (Funct3 == 3'b000);
    wire i_bne  = btype & (Funct3 == 3'b001);
    wire i_blt  = btype & (Funct3 == 3'b100);
    wire i_bge  = btype & (Funct3 == 3'b101);
    wire i_bltu = btype & (Funct3 == 3'b110);
    wire i_bgeu = btype & (Funct3 == 3'b111);

    // 3. 生成基本控制信号
    assign RegWrite = rtype | itype_r | itype_l | i_jal | i_jalr;
    assign MemWrite = stype;
    assign ALUSrc   = itype_r | itype_l | stype | i_jalr;

    // 写回寄存器选择：00=ALU结果, 01=内存读出, 10=PC+4(J指令保存返回地址!)
    assign WDSel = (i_jal | i_jalr) ? 2'b10 :
                   (itype_l)        ? 2'b01 : 2'b00;

    // 立即数扩展类型
    assign EXTOp = (i_jal)                   ? `EXT_CTRL_JTYPE :
                   (btype)                   ? `EXT_CTRL_BTYPE :
                   (stype)                   ? `EXT_CTRL_STYPE : `EXT_CTRL_ITYPE;

    // DMType (严格对齐手册第38页公式)
    assign DMType[2] = i_lbu;
    assign DMType[1] = i_lb | i_sb | i_lhu;
    assign DMType[0] = i_lh | i_sh | i_lb | i_sb;

    // 下一条指令地址 NPCOp (B指令只有当Zero==1条件成立时才跳!)
    assign NPCOp = (i_jal)           ? `NPC_JUMP   :
                   (i_jalr)          ? `NPC_JALR   :
                   (btype && Zero)   ? `NPC_BRANCH : `NPC_PLUS4;

    // ALUOp
    assign ALUOp = (i_add | i_addi | itype_l | stype | i_jalr) ? `ALUOp_add  :
                   (i_sub | i_beq)                              ? `ALUOp_sub  :
                   (i_bne)                                      ? `ALUOp_bne  :
                   (i_blt)                                      ? `ALUOp_blt  :
                   (i_bge)                                      ? `ALUOp_bge  :
                   (i_bltu)                                     ? `ALUOp_bltu :
                   (i_bgeu)                                     ? `ALUOp_bgeu :
                   (i_sll)                                      ? `ALUOp_sll  :
                   (i_srl)                                      ? `ALUOp_srl  :
                   (i_sra)                                      ? `ALUOp_sra  : `ALUOp_nop;
endmodule