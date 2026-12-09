`timescale 1ns / 1ps

`include "ctrl_encode_def.v"

module EXT(
    input      [11:0] iimm,   // instr[31:20]
    input      [11:0] simm,   // {instr[31:25], instr[11:7]}
    input      [11:0] bimm,   // {instr[31], instr[7], instr[30:25], instr[11:8]}
    input      [19:0] jimm,   // {instr[31], instr[19:12], instr[20], instr[30:21]}
    input      [2:0]  EXTOp,
    output reg [31:0] immout
);
    always @(*) begin
        case (EXTOp)
            `EXT_CTRL_ITYPE: immout = {{20{iimm[11]}}, iimm};
            `EXT_CTRL_STYPE: immout = {{20{simm[11]}}, simm};
            `EXT_CTRL_BTYPE: immout = {{19{bimm[11]}}, bimm, 1'b0}; // 最低位补0
            `EXT_CTRL_JTYPE: immout = {{11{jimm[19]}}, jimm, 1'b0}; // 最低位补0
            default:         immout = 32'd0;
        endcase
    end
endmodule