`timescale 1ns / 1ps

module PC(
    input             clk,
    input             rstn,
    input             pause,   // sw_i[1]==1 调试模式时暂停PC
    input      [31:0] NPC,
    output reg [31:0] PC
);
    always @(posedge clk or negedge rstn) begin
        if (!rstn)
            PC <= 32'h0000_0000;
        else if (!pause)
            PC <= NPC;
    end
endmodule