`timescale 1ns / 1ps

`include "ctrl_encode_def.v"

module NPC(
    input      [31:0] PC,
    input      [2:0]  NPCOp,
    input      [31:0] IMM,
    input      [31:0] aluout,
    output reg [31:0] NPC,
    output     [31:0] pc_plus4
);
    assign pc_plus4 = PC + 32'd4;

    always @(*) begin
        case (NPCOp)
            `NPC_PLUS4:  NPC = pc_plus4;
            `NPC_BRANCH: NPC = PC + IMM;
            `NPC_JUMP:   NPC = PC + IMM;
            `NPC_JALR:   NPC = aluout & 32'hFFFF_FFFE; // 最低位置0
            default:     NPC = pc_plus4;
        endcase
    end
endmodule