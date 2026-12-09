`include "ctrl_encode_def.v"
`timescale 1ns / 1ps

module dm(
    input             clk,
    input             DMWr,
    input      [5:0]  addr,
    input      [31:0] din,
    input      [2:0]  DMType,
    output reg [31:0] dout
);
    reg [7:0] dmem [127:0];
    integer i;

    initial begin
        for (i = 0; i < 128; i = i + 1)
            dmem[i] = 8'd0;
    end

    // 写内存（时序逻辑，小端序）
    always @(posedge clk) begin
        if (DMWr) begin
            case (DMType)
                `dm_byte: begin
                    dmem[addr] <= din[7:0];
                end
                `dm_halfword: begin
                    dmem[addr]   <= din[7:0];
                    dmem[addr+1] <= din[15:8];
                end
                `dm_word: begin
                    dmem[addr]   <= din[7:0];
                    dmem[addr+1] <= din[15:8];
                    dmem[addr+2] <= din[23:16];
                    dmem[addr+3] <= din[31:24];
                end
                default: ;
            endcase
        end
    end

    // 读内存（组合逻辑，支持字/半字/字节及符号扩展）
    always @(*) begin
        case (DMType)
            `dm_byte:              dout = {{24{dmem[addr][7]}}, dmem[addr]};
            `dm_byte_unsigned:     dout = {24'd0, dmem[addr]};
            `dm_halfword:          dout = {{16{dmem[addr+1][7]}}, dmem[addr+1], dmem[addr]};
            `dm_halfword_unsigned: dout = {16'd0, dmem[addr+1], dmem[addr]};
            `dm_word:              dout = {dmem[addr+3], dmem[addr+2], dmem[addr+1], dmem[addr]};
            default:               dout = 32'd0;
        endcase
    end
endmodule