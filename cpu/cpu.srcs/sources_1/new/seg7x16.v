`timescale 1ns / 1ps

module seg7x16(
    input             clk,
    input             rstn,
    input      [63:0] i_data,
    input             disp_mode,
    output reg [7:0]  o_seg,
    output reg [7:0]  o_sel
);
    // 100MHz 分频扫描8位数码管
    reg [14:0] cnt;
    wire       seg7_clk = cnt[14];
    always @(posedge clk or negedge rstn) begin
        if (!rstn) cnt <= 15'd0;
        else       cnt <= cnt + 1'b1;
    end

    reg [2:0] seg7_addr;
    always @(posedge seg7_clk or negedge rstn) begin
        if (!rstn) seg7_addr <= 3'd0;
        else       seg7_addr <= seg7_addr + 1'b1;
    end

    // 位选信号（共阳极低电平有效）
    always @(*) begin
        case (seg7_addr)
            3'd0: o_sel = 8'b1111_1110;
            3'd1: o_sel = 8'b1111_1101;
            3'd2: o_sel = 8'b1111_1011;
            3'd3: o_sel = 8'b1111_0111;
            3'd4: o_sel = 8'b1110_1111;
            3'd5: o_sel = 8'b1101_1111;
            3'd6: o_sel = 8'b1011_1111;
            3'd7: o_sel = 8'b0111_1111;
        endcase
    end

    // 提取当前位对应的4位十六进制数或8位图形码
    reg [3:0] seg_data;
    reg [7:0] o_seg_r;
    always @(*) begin
        case (seg7_addr)
            3'd0: begin seg_data = i_data[3:0];   o_seg_r = i_data[7:0];   end
            3'd1: begin seg_data = i_data[7:4];   o_seg_r = i_data[15:8];  end
            3'd2: begin seg_data = i_data[11:8];  o_seg_r = i_data[23:16]; end
            3'd3: begin seg_data = i_data[15:12]; o_seg_r = i_data[31:24]; end
            3'd4: begin seg_data = i_data[19:16]; o_seg_r = i_data[39:32]; end
            3'd5: begin seg_data = i_data[23:20]; o_seg_r = i_data[47:40]; end
            3'd6: begin seg_data = i_data[27:24]; o_seg_r = i_data[55:48]; end
            3'd7: begin seg_data = i_data[31:28]; o_seg_r = i_data[63:56]; end
        endcase
    end

    // 七段译码（disp_mode=0显示十六进制，disp_mode=1直通图形）
    always @(*) begin
        if (disp_mode == 1'b1) begin
            o_seg = o_seg_r;
        end else begin
            case (seg_data)
                4'h0: o_seg = 8'hC0;
                4'h1: o_seg = 8'hF9;
                4'h2: o_seg = 8'hA4;
                4'h3: o_seg = 8'hB0;
                4'h4: o_seg = 8'h99;
                4'h5: o_seg = 8'h92;
                4'h6: o_seg = 8'h82;
                4'h7: o_seg = 8'hF8;
                4'h8: o_seg = 8'h80;
                4'h9: o_seg = 8'h90;
                4'hA: o_seg = 8'h88;
                4'hB: o_seg = 8'h83;
                4'hC: o_seg = 8'hC6;
                4'hD: o_seg = 8'hA1;
                4'hE: o_seg = 8'h86;
                4'hF: o_seg = 8'h8E;
            endcase
        end
    end
endmodule