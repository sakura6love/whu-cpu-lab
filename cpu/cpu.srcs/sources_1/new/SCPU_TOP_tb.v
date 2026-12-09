`timescale 1ns / 1ps

module SCPU_TOP_tb;
    reg         clk;
    reg         rstn;
    reg  [15:0] sw_i;
    wire [7:0]  disp_an_o;
    wire [7:0]  disp_seg_o;

    SCPU_TOP #(.SIM(1)) U_SCPU_TOP(
        .clk(clk),
        .rstn(rstn),
        .sw_i(sw_i),
        .disp_an_o(disp_an_o),
        .disp_seg_o(disp_seg_o)
    );

    initial begin
        clk  = 1'b0;
        rstn = 1'b0;
        sw_i = 16'b0100_0000_0000_0000; // SW[14]=1(看ROM), SW[1]=0(正常模式), SW[0]=0
        #20;
        rstn = 1'b1; // 释放复位，CPU开始运行！
        #2000;
        $stop;
    end

    always #5 clk = ~clk; // 100MHz
endmodule