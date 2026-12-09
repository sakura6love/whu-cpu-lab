// NPC control signal (下条指令地址选择)
`define NPC_PLUS4   3'b000  // 顺序执行 PC + 4
`define NPC_BRANCH  3'b001  // B指令跳转 PC + imm_B
`define NPC_JUMP    3'b010  // JAL跳转 PC + imm_J
`define NPC_JALR    3'b011  // JALR跳转 (rs1 + imm_I) & ~1

// ALU control signal (对齐手册第26页定义并扩展)
`define ALUOp_nop   5'b00000
`define ALUOp_add   5'b00001
`define ALUOp_sub   5'b00010
`define ALUOp_bne   5'b00011
`define ALUOp_blt   5'b00100
`define ALUOp_bge   5'b00101
`define ALUOp_bltu  5'b00110
`define ALUOp_bgeu  5'b00111
`define ALUOp_sll   5'b01000
`define ALUOp_srl   5'b01001
`define ALUOp_sra   5'b01010

// EXT control signal (立即数扩展类型，对齐手册第38页)
`define EXT_CTRL_ITYPE 3'b010
`define EXT_CTRL_STYPE 3'b001
`define EXT_CTRL_BTYPE 3'b011
`define EXT_CTRL_JTYPE 3'b100

// DMType (对齐手册第31页与第38页)
`define dm_word               3'b000
`define dm_halfword           3'b001
`define dm_halfword_unsigned  3'b010
`define dm_byte               3'b011
`define dm_byte_unsigned      3'b100