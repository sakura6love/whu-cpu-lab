# WHU 计算机组成原理实验 · 单周期 RISC-V CPU

武汉大学《计算机组成原理》课程实验 —— 基于 **RV32I** 指令集的**单周期 CPU**，使用 Verilog 编写，
在 Vivado 2018.3 中完成设计，目标板卡为 **Nexys A7-100T**（`xc7a100tcsg324-1`）。

CPU 每条指令在一个时钟周期内完成：取指 → 译码 → 执行 → 访存 → 写回全部由组合逻辑实现，
只有 PC、通用寄存器堆（RF）和数据存储器（DM）是时序元件。运行结果通过板载 8 位七段数码管显示，
并通过 16 个拨码开关完成暂停、单步观察、切换显示内容等调试操作。

```
                         ┌──────────────────────── 单周期数据通路 ────────────────────────┐
   ┌──────┐    PC        ┌────────────┐  instr   ┌──────────────┐
   │  PC  ├─────────────►│  IM (ROM)  ├─────────►│     CTRL     ├──► RegWrite / MemWrite /
   └──▲───┘              └────────────┘          └──────────────┘    ALUSrc / WDSel /
      │ NPC                                                         EXTOp / ALUOp /
   ┌──┴───┐◄── PC, immout, aluout                                     NPCOp / DMType
   │ NPC  │
   └──────┘

   instr ──► ┌──────┐ RD1 ┌─────┐ aluout ┌──────┐ dout
             │  RF  ├────►│ ALU ├───────►│  DM  ├──────┐
   instr ──► └──▲───┘ RD2 └──▲──┘        └──────┘      │
                │            │ immout                  │
                │         ┌──┴───┐                    │
                │         │ EXT  │◄── instr           │
                │         └──────┘                    │
                └────────── WD ◄── WDSel(ALU / DM / PC+4) ◄─┘
```

## 1. 项目特性

| 项目 | 说明 |
| --- | --- |
| 指令集 | RISC-V RV32I 子集，共 **22 条**指令 |
| 数据宽度 | 32 bit |
| 结构 | 单周期（Single-Cycle），无流水线 |
| 指令存储 | `dist_mem_im` 分布式 ROM，深度 512 × 32 bit（IP 核） |
| 数据存储 | 128 × 8 bit 字节寻址 RAM，支持字 / 半字 / 字节读写 |
| 时钟 | 板载 100 MHz 晶振，经 `clkdiv` 分频后驱动 CPU（默认约 1.5 Hz，便于观察） |
| 输入 | 16 位拨码开关 `sw_i[15:0]`（复位、暂停、显示选择） |
| 输出 | 8 位七段数码管（`disp_seg_o` 段选 + `disp_an_o` 位选） |
| 开发环境 | Vivado 2018.3，Verilog-2001 |

## 2. 支持的指令

| 类型 | 指令 | 数量 | 备注 |
| --- | --- | --- | --- |
| R 型 | `add` `sub` `sll` `srl` `sra` | 5 | 由 `funct3` + `funct7` 区分 |
| I 型 | `addi` | 1 | 立即数符号扩展到 32 位 |
| Load | `lb` `lh` `lw` `lbu` `lhu` | 5 | 支持有符号 / 零扩展 |
| Store | `sb` `sh` `sw` | 3 | 按字节使能写入 |
| 分支 | `beq` `bne` `blt` `bge` `bltu` `bgeu` | 6 | 全部 6 条条件分支 |
| 跳转 | `jal` `jalr` | 2 | 均写回 `PC+4` 作为返回地址 |
| **合计** | | **22** | |

分支与跳转指令的地址计算：

- `beq/bne` → `NPC = PC + imm_B`（`Zero` 有效时）
- `blt/bge/bltu/bgeu` → ALU 计算比较结果，结果非零时 `Zero = 1`，走分支
- `jal` → `NPC = PC + imm_J`，`rd = PC + 4`
- `jalr` → `NPC = (rs1 + imm_I) & 0xFFFF_FFFE`（最低位清零），`rd = PC + 4`

## 3. 源码结构

```
whu-cpu-lab/
├── README.md
├── icf.xdc                        # 管脚与时序约束（Nexys A7-100T）
├── Test_all.coe                   # 测试程序：276 条全指令集测试（分 8 段，由 SW[4:2] 选起始段）
└── cpu/
    ├── cpu.xpr                    # Vivado 2018.3 工程文件
    └── cpu.srcs/sources_1/
        ├── new/                   # 全部 RTL 源码
        │   ├── SCPU_TOP.v         # 顶层：数据通路连接、时钟分频、调试逻辑
        │   ├── PC.v               # 程序计数器（支持 pause 冻结；复位时装载 SW[4:2] 选定的起始 PC）
        │   ├── NPC.v              # 下一条指令地址选择
        │   ├── alu.v              # 算术逻辑单元
        │   ├── RF.v               # 32×32 通用寄存器堆（x0 恒为 0）
        │   ├── EXT.v              # 立即数扩展（I / S / B / J 型）
        │   ├── dm.v               # 数据存储器 128×8
        │   ├── CTRL.v             # 主控制器：指令译码与全部控制信号生成
        │   ├── ctrl_encode_def.v  # 控制信号编码宏定义（`include`）
        │   ├── seg7x16.v          # 七段数码管动态扫描驱动
        │   └── SCPU_TOP_tb.v      # 仿真 testbench
        └── ip/dist_mem_im/        # 指令 ROM IP（Distributed Memory Generator）
            ├── dist_mem_im.xci
            └── dist_mem_im.mif    # 初始化文件（由 Test_all.coe 生成）
```

### 模块职责

| 模块 | 文件 | 功能 |
| --- | --- | --- |
| `SCPU_TOP` | `SCPU_TOP.v` | 例化并连接各子模块；生成 CPU 时钟；实现寄存器堆 / ALU / DM 的循环查看逻辑与数码管数据通路选择 |
| `PC` | `PC.v` | 上升沿更新 `PC`，异步低电平复位并装载 `start_pc`；`pause=1` 时保持当前值 |
| `NPC` | `NPC.v` | 依据 `NPCOp` 在 `PC+4`、`PC+imm_B`、`PC+imm_J`、`aluout&~1` 之间选择 |
| `CTRL` | `CTRL.v` | 由 `opcode / funct3 / funct7 / Zero` 生成 `RegWrite`、`MemWrite`、`EXTOp`、`ALUOp`、`NPCOp`、`ALUSrc`、`DMType`、`WDSel` |
| `EXT` | `EXT.v` | I/S/B/J 四种立即数扩展，输出 32 位 `immout` |
| `RF` | `RF.v` | 双端口读、单端口写；`x0` 恒为 0，写 `x0` 被忽略 |
| `ALU` | `alu.v` | 加减、移位、比较；输出 32 位结果 `C` 与分支判定信号 `Zero[7:0]` |
| `dm` | `dm.v` | 字节寻址数据存储器；写口时序、读口组合；支持十进制/有符号扩展 |
| `seg7x16` | `seg7x16.v` | 100 MHz 分频扫描 8 位数码管，支持十六进制显示与图形直通两种模式 |

## 4. 控制信号编码

定义于 `ctrl_encode_def.v`：

**NPCOp（下一条指令地址）**

| 编码 | 宏 | 含义 |
| --- | --- | --- |
| `3'b000` | `NPC_PLUS4` | `PC + 4`，顺序执行 |
| `3'b001` | `NPC_BRANCH` | `PC + imm_B`，条件分支 |
| `3'b010` | `NPC_JUMP` | `PC + imm_J`，`jal` |
| `3'b011` | `NPC_JALR` | `(rs1 + imm_I) & ~1`，`jalr` |

**ALUOp（ALU 运算）**

| 编码 | 宏 | 运算 |
| --- | --- | --- |
| `5'b00000` | `ALUOp_nop` | 空操作，输出 0 |
| `5'b00001` | `ALUOp_add` | `A + B` |
| `5'b00010` | `ALUOp_sub` | `A - B`，`Zero = (A == B)` |
| `5'b00011` | `ALUOp_bne` | `A - B`，`Zero = (A != B)` |
| `5'b00100` | `ALUOp_blt` | `Zero = (A < B)` 有符号 |
| `5'b00101` | `ALUOp_bge` | `Zero = (A >= B)` 有符号 |
| `5'b00110` | `ALUOp_bltu` | `Zero = (A < B)` 无符号 |
| `5'b00111` | `ALUOp_bgeu` | `Zero = (A >= B)` 无符号 |
| `5'b01000` | `ALUOp_sll` | `A << B[4:0]` |
| `5'b01001` | `ALUOp_srl` | `A >> B[4:0]` 逻辑右移 |
| `5'b01010` | `ALUOp_sra` | `A >>> B[4:0]` 算术右移 |

**EXTOp（立即数扩展）**

| 编码 | 宏 | 类型 |
| --- | --- | --- |
| `3'b001` | `EXT_CTRL_STYPE` | S 型 |
| `3'b010` | `EXT_CTRL_ITYPE` | I 型 |
| `3'b011` | `EXT_CTRL_BTYPE` | B 型（末位补 0） |
| `3'b100` | `EXT_CTRL_JTYPE` | J 型（末位补 0） |

**DMType（访存宽度）**

| 编码 | 宏 | 含义 |
| --- | --- | --- |
| `3'b000` | `dm_word` | 32 位字 |
| `3'b001` | `dm_halfword` | 16 位半字，符号扩展 |
| `3'b010` | `dm_halfword_unsigned` | 16 位半字，零扩展 |
| `3'b011` | `dm_byte` | 8 位字节，符号扩展 |
| `3'b100` | `dm_byte_unsigned` | 8 位字节，零扩展 |

**WDSel（写回数据来源）**：`2'b00` = ALU 结果，`2'b01` = 存储器读数据，`2'b10` = `PC+4`。

## 5. 存储器与地址映射

| 存储器 | 规模 | 地址来源 | 说明 |
| --- | --- | --- | --- |
| IM（`dist_mem_im`） | 512 × 32 bit | `PC[10:2]` | 深度 512，容纳 276 条测试指令（地址 `0x000`–`0x44C`） |
| DM（`dm`） | 128 × 8 bit | `aluout[5:0]` | 字节寻址，字访问占用连续 4 字节 |

工程中没有独立的地址译码：`sw/lw` 的基址来自 `rs1`，偏移由 `imm` 给出，ALU 加法结果直接作为 `DM` 地址。

## 6. 板级开关说明

| 开关 | 功能 |
| --- | --- |
| `SW[0]` | 0 = 十六进制显示；1 = 图形模式（固定显示 `01234567 89ABCDEF`） |
| `SW[1]` | 1 = **暂停/单步**：冻结 PC、禁止寄存器堆与 DM 写入，CPU 状态保持不变 |
| `SW[4:2]` | 选择复位后从哪一段测试程序起跑（见下表），复位时锁存进 `PC` |
| `SW[11]` | 1 = 循环显示数据存储器内容（每周期地址 +1） |
| `SW[12]` | 1 = 循环显示 ALU 内部信号（`RD1` → `alu_B` → `aluout` → `Zero`） |
| `SW[13]` | 1 = 循环显示寄存器堆内容（`x0` 起逐个寄存器刷新） |
| `SW[14]` | 1 = 显示当前取到的指令 `instr` |
| `SW[15]` | 时钟档位：0 = `clkdiv[25]`（约 1.5 Hz），1 = `clkdiv[27]`（更慢，便于逐条观察） |

`SW[14:11]` 采用优先编码，同时拨上多个时按 `SW14 > SW13 > SW12 > SW11` 的顺序取一个有效显示源；
均未拨上时默认显示当前指令。

`SW[4:2]` 选择起始测试段（必须在复位/重新下载时拨好，因为 `start_pc` 只在复位时装载）：

| `SW[4:2]` | 起始地址 | 测试段 |
| --- | --- | --- |
| `000`（默认） | `0x300` | JAL |
| `001` | `0x37C` | JALR |
| `010` | `0x000` | BEQ |
| `011` | `0x080` | BNE |
| `100` | `0x100` | BLT |
| `101` | `0x180` | BGE |
| `110` | `0x200` | BLTU |
| `111` | `0x280` | BGEU |

复位信号 `rstn` 低电平有效，对应板载 `CPU_RESETN` 按键。

## 7. 使用方法

### 7.1 打开工程

```bash
git clone https://github.com/sakura6love/whu-cpu-lab.git
cd whu-cpu-lab/cpu
# Vivado 2018.3 → File → Project → Open → 选择 cpu.xpr
```

仓库已剔除 Vivado 的 `*.cache`、`*.runs`、`*.sim`、`*.hw` 等生成目录，
首次打开后需要 **Generate Output Products** 重新生成 `dist_mem_im` 的 IP 输出。

> 注意：`dist_mem_im.xci` 中 `coefficient_file` 指向 `../../../../../Test_all.coe`，
> 因此 `Test_all.coe` 和 `icf.xdc` 必须保留在仓库根目录，否则 IP 重新生成会找不到初始化文件。

### 7.2 仿真

工程已包含 `SCPU_TOP_tb.v`（`SIM = 1`，使用 `clkdiv[1]` 的高速时钟缩短仿真时间）：

1. 在 Vivado 中把 `SCPU_TOP_tb` 设为顶层仿真模块；
2. Run Simulation → Run All；
3. testbench 在 20 ns 释放复位，运行 2000 ns 后 `$stop`，
   可在波形窗口观察 `PC`、`instr`、`aluout`、`WD` 等信号逐周期变化。

### 7.3 综合与上板

1. 确认约束文件 `icf.xdc` 已加入工程（顶层 `SCPU_TOP`，目标器件 `xc7a100tcsg324-1`）；
2. Generate Bitstream；
3. Hardware Manager → Open Target → Program Device，下载 `cpu.bit`；
4. 按下 `CPU_RESETN` 复位，拨动开关观察数码管输出。

### 7.4 选择测试段 / 更换测试程序

- **切换测试段**：工程已装载 276 条全指令集测试程序，用 `SW[4:2]` 选择起跑段（见第 6 节），按 `CPU_RESETN` 复位后生效；
- **更换测试程序**：
  1. 修改 `Test_all.coe`（保持 `memory_initialization_radix=16;` 头部与十六进制指令序列）；
  2. 在 Vivado 中打开 `dist_mem_im` IP，重新指定 `.coe` 文件并重新生成输出产物；
  3. 若指令超过 512 条需同步调整 IP 深度与顶层 ROM 地址位宽；若程序入口不是 `SW[4:2]` 表中的固定地址，需修改 `SCPU_TOP.v` 中的 `start_pc` 选择逻辑；
  4. 重新综合、生成比特流。

## 8. 测试程序

`Test_all.coe` 为 **276 条指令**的全指令集测试程序（地址 `0x000`–`0x44C`），
按测试点分成 8 段，相邻段之间用全零 NOP 间隔；每段以一段公共的
“寄存器初始化 + `sw`/`lw` 访存读写”序列开头（`x1`–`x3` 写入 `256(x0)`–`258(x0)`，
再 `lw` 读回 `x4`–`x6`），随后是该分支/跳转指令的“跳转成功 / 不跳转 / 反向回跳”用例。

| 段 | 起始地址 | `SW[4:2]` | 条数 | 测试内容 |
| --- | --- | --- | --- | --- |
| BEQ | `0x000` | `010` | 32 | `beq` 相等跳转、不等不跳、相等回跳循环 |
| BNE | `0x080` | `011` | 32 | `bne` 不等跳转、相等不跳 |
| BLT | `0x100` | `100` | 32 | `blt` 有符号小于跳转、不小于不跳 |
| BGE | `0x180` | `101` | 32 | `bge` 有符号大于等于跳转 |
| BLTU | `0x200` | `110` | 32 | `bltu` 无符号小于跳转 |
| BGEU | `0x280` | `111` | 32 | `bgeu` 无符号大于等于跳转 |
| JAL | `0x300` | `000` | 31 | `jal` 前向跳转与回跳 |
| JALR | `0x37C` | `001` | 53 | `jalr x1, 960(x0)`（目标 `0x3C0`）跳转/回跳；段尾另附 `sll`/`srl`/`sra` 移位用例 |

各段内被跳转绕过的代码用于确认控制流没有误执行（例如 `addi x10, x10, 666`），
若分支/跳转错误，寄存器堆与 DM 会出现明显异常，可用 `SW[12]`–`SW[14]` 逐拍查看。

> 注：从 `0x37C` 入口顺序执行 JALR 段时，位于 `0x3D4` 的 `jalr x1, 960(x0)` 会跳回
> `0x3C0` 形成循环，因此 `0x3F0` 之后的 `sll`/`srl`/`sra` 用例不会在该入口下被执行。

全程序覆盖 7 类 opcode：`0x13`（133 条）、`0x33`（73 条）、`0x23`（24 条）、`0x03`（24 条）、
`0x63`（18 条）、`0x6f`（2 条）、`0x67`（2 条），用于完整回归 22 条指令。

## 9. 验证状态

- RTL 源码完整，指令译码、立即数扩展、ALU、访存通路均已实现；
- 指令 ROM IP 已生成，工程可直接打开并重新生成输出产物；
- 提供 `SCPU_TOP_tb.v` 行为级仿真激励；
- 仓库**不含** `.bit` 比特流与综合/实现报告，需要在本机 Vivado 中重新综合。

## 10. 已知限制

1. **指令集不完整**：未实现 `and`、`or`、`xor`、`slt`、`sltu`、`slli`、`srli`、`srai`、
   `lui`、`auipc`、`fence`、`ecall/ebreak` 以及 CSR 相关指令。
2. **无异常与中断处理**：非法指令、非对齐访问、除零等均未做检测。
3. **数据存储器偏小**：仅 128 字节，且地址只取 `aluout[5:0]`，
   高位地址被丢弃，实测时需注意 `sw/lw` 的偏移不要超过 64 字节。
4. **起始 PC 由开关固定**：复位后只能从 `SW[4:2]` 预设的 8 个入口之一起跑，
   不能从任意地址开始执行。
5. **`icf.xdc` 中 `led_o[15:0]` 约束为遗留内容**：顶层未引出 LED 端口，
   Vivado 会给出 "no objects matched" 警告，不影响综合。
6. **单周期结构**：关键路径包含取指、译码、ALU、访存、写回全过程，
   实际可综合频率远低于 100 MHz，板载使用分频时钟运行。

## 11. 参考资料

- 《计算机组成原理》课程实验指导手册（武汉大学计算机学院，未随本仓库分发）
- *The RISC-V Instruction Set Manual, Volume I: Unprivileged ISA*
- Xilinx Vivado Design Suite 2018.3 / Nexys A7-100T 参考手册
