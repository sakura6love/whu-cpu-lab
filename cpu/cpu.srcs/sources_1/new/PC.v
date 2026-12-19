`timescale 1ns / 1ps

module PC(
    input             clk,
    input             rstn,
    input             pause,
    input      [31:0] start_pc,
    input      [31:0] NPC,
    output reg [31:0] PC
);
    always @(posedge clk or negedge rstn) begin
        if (!rstn)
            PC <= start_pc;
        else if (!pause)
            PC <= NPC;
    end
endmodule