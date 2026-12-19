`timescale 1ns / 1ps

module SCPU_TOP #(
    parameter SIM = 0
)(
    input         clk,        // 100MHz 时钟
    input         rstn,       // 低电平复位
    input  [15:0] sw_i,       // 16个拨码开关
    output [7:0]  disp_an_o,  // 数码管位选
    output [7:0]  disp_seg_o  // 数码管段选
);
    // 1. 时钟分频
    reg [31:0] clkdiv;
    always @(posedge clk or negedge rstn) begin
        if (!rstn) clkdiv <= 32'd0;
        else       clkdiv <= clkdiv + 1'b1;
    end
    wire Clk_CPU = (SIM) ? clkdiv[1] : (sw_i[15] ? clkdiv[27] : clkdiv[25]);

    // 2. 内部连线声明
    wire [31:0] PC, NPC, pc_plus4, instr;
    wire [31:0] RD1, RD2, WD, immout, alu_B, aluout, dout;
    wire [7:0]  Zero;
    wire        RegWrite, MemWrite, ALUSrc;
    wire [2:0]  EXTOp, NPCOp, DMType;
    wire [4:0]  ALUOp;
    wire [1:0]  WDSel;

    // 3. PC 与 NPC
    // 根据 SW[4:2] 选择复位起跑段（对应原版 test_all.coe 准确地址）
    reg [31:0] start_pc;
    always @(*) begin
        case (sw_i[4:2])
            3'b000:  start_pc = 32'h0000_0300; // 默认：JAL 段 
            3'b001:  start_pc = 32'h0000_037C; // SW[2]=1：JALR 段 
            3'b010:  start_pc = 32'h0000_0000; // SW[3]=1：BEQ 段
            3'b011:  start_pc = 32'h0000_0080; // SW[3:2]=11：BNE 段
            3'b100:  start_pc = 32'h0000_0100; // SW[4]=1：BLT 段
            3'b101:  start_pc = 32'h0000_0180; // BGE 段
            3'b110:  start_pc = 32'h0000_0200; // BLTU 段
            3'b111:  start_pc = 32'h0000_0280; // BGEU 段
            default: start_pc = 32'h0000_0300;
        endcase
    end

    PC U_PC(
        .clk(Clk_CPU),
        .rstn(rstn),
        .pause(sw_i[1]),
        .start_pc(start_pc), 
        .NPC(NPC),
        .PC(PC)
    );

    NPC U_NPC(
        .PC(PC),
        .NPCOp(NPCOp),
        .IMM(immout),
        .aluout(aluout),
        .NPC(NPC),
        .pc_plus4(pc_plus4)
    );

    // 4. ROM (dist_mem_im)
    dist_mem_im U_IM(
        .a(PC[10:2]),
        .spo(instr)
    );

    // 5. 指令译码与控制信号生成 CTRL
    CTRL U_CTRL(
        .Op(instr[6:0]),
        .Funct7(instr[31:25]),
        .Funct3(instr[14:12]),
        .Zero(Zero[0]),
        .RegWrite(RegWrite),
        .MemWrite(MemWrite),
        .EXTOp(EXTOp),
        .ALUOp(ALUOp),
        .NPCOp(NPCOp),
        .ALUSrc(ALUSrc),
        .DMType(DMType),
        .WDSel(WDSel)
    );

    // 6. 立即数扩展 EXT
    EXT U_EXT(
        .iimm(instr[31:20]),
        .simm({instr[31:25], instr[11:7]}),
        .bimm({instr[31], instr[7], instr[30:25], instr[11:8]}),
        .jimm({instr[31], instr[19:12], instr[20], instr[30:21]}),
        .EXTOp(EXTOp),
        .immout(immout)
    );

    // 7. 寄存器堆 RF
    assign WD = (WDSel == 2'b10) ? pc_plus4 :
                (WDSel == 2'b01) ? dout     : aluout;

    RF U_RF(
        .clk(Clk_CPU),
        .rst(rstn),
        .RFWr(RegWrite),
        .sw_i(sw_i),
        .A1(instr[19:15]),
        .A2(instr[24:20]),
        .A3(instr[11:7]),
        .WD(WD),
        .RD1(RD1),
        .RD2(RD2)
    );

    // 8. ALU
    assign alu_B = ALUSrc ? immout : RD2;

    alu U_ALU(
        .A(RD1),
        .B(alu_B),
        .ALUOp(ALUOp),
        .C(aluout),
        .Zero(Zero)
    );

    // 9. 数据存储器 DM
    dm U_DM(
        .clk(Clk_CPU),
        .DMWr(MemWrite & (~sw_i[1])),
        .addr(aluout[5:0]),
        .din(RD2),
        .DMType(DMType),
        .dout(dout)
    );

    // 10. 数码管循环查看逻辑 (对齐手册第22、26、32页)
    reg [4:0]  reg_addr;
    reg [31:0] reg_data;
    always @(posedge Clk_CPU or negedge rstn) begin
        if (!rstn) begin
            reg_addr <= 5'd0;
            reg_data <= 32'd0;
        end else if (sw_i[13] == 1'b1) begin
            reg_data <= U_RF.rf[reg_addr];
            reg_addr <= reg_addr + 1'b1;
        end
    end

    reg [2:0]  alu_addr;
    reg [31:0] alu_disp_data;
    always @(posedge Clk_CPU or negedge rstn) begin
        if (!rstn) begin
            alu_addr      <= 3'd0;
            alu_disp_data <= 32'd0;
        end else if (sw_i[12] == 1'b1) begin
            alu_addr <= alu_addr + 1'b1;
            case (alu_addr)
                3'b000: alu_disp_data <= RD1;
                3'b001: alu_disp_data <= alu_B;
                3'b010: alu_disp_data <= aluout;
                3'b011: alu_disp_data <= {24'd0, Zero};
                default: begin alu_disp_data <= 32'hFFFFFFFF; alu_addr <= 3'd0; end
            endcase
        end
    end

    reg [3:0]  dmem_addr;
    reg [31:0] dmem_data;
    always @(posedge Clk_CPU or negedge rstn) begin
        if (!rstn) begin
            dmem_addr <= 4'd0;
            dmem_data <= 32'd0;
        end else if (sw_i[11] == 1'b1) begin
            dmem_data <= {24'd0, U_DM.dmem[dmem_addr]};
            dmem_addr <= dmem_addr + 1'b1;
        end
    end

    // 数码管显示内容多路选择
    reg [63:0] display_data;
    always @(*) begin
        if (sw_i[0] == 1'b0) begin
            case (sw_i[14:11])
                4'b1000: display_data = {32'd0, instr};         // SW14: 显示当前指令
                4'b0100: display_data = {32'd0, reg_data};      // SW13: 循环显示RF
                4'b0010: display_data = {32'd0, alu_disp_data}; // SW12: 循环显示ALU
                4'b0001: display_data = {32'd0, dmem_data};     // SW11: 循环显示DM
                default: display_data = {32'd0, instr};
            endcase
        end else begin
            display_data = 64'h01234567_89ABCDEF; // SW0=1 图形/测试模式
        end
    end

    seg7x16 u_seg7x16(
        .clk(clk),
        .rstn(rstn),
        .i_data(display_data),
        .disp_mode(sw_i[0]),
        .o_seg(disp_seg_o),
        .o_sel(disp_an_o)
    );
endmodule