`timescale 1ns / 1ps

module RF(
    input         clk,
    input         rst,      // 低电平有效复位
    input         RFWr,     // RegWrite
    input  [15:0] sw_i,
    input  [4:0]  A1, A2, A3,
    input  [31:0] WD,
    output [31:0] RD1, RD2
);
    reg [31:0] rf [31:0];
    integer i;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            for (i = 0; i < 32; i = i + 1)
                rf[i] <= 32'd0;
        end
        else if (RFWr && (!sw_i[1]) && (A3 != 5'd0)) begin
            // sw_i[1]==0正常模式允许写入；x0(A3==0)永远保持为0！
            rf[A3] <= WD;
        end
    end

    assign RD1 = (A1 != 5'd0) ? rf[A1] : 32'd0;
    assign RD2 = (A2 != 5'd0) ? rf[A2] : 32'd0;
endmodule