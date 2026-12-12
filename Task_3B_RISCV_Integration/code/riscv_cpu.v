

module riscv_cpu (
    input         clk, reset,
    output [31:0] PC,
    input  [31:0] Instr,
    output        MemWrite,
    output [31:0] Mem_WrAddr, Mem_WrData,
    input  [31:0] ReadData,
    output [31:0] Result,
    output [ 2:0] funct3,
    output [31:0] PCW, ALUResultW, WriteDataW
);

wire        ALUSrc, RegWrite, Branch, Jump, Jalr;
wire [1:0]  ResultSrc, ImmSrc;
wire [3:0]  ALUControl;
wire [2:0] StoreFunct3;

wire        MemWriteCtrl;
wire        MemWriteM;

controller c (
    Instr[6:0], Instr[14:12], Instr[30],
    ResultSrc, MemWriteCtrl, ALUSrc,
    RegWrite, Branch, Jump, Jalr, ImmSrc, ALUControl
);

datapath dp (
    clk, reset, ResultSrc,
    ALUSrc, RegWrite, ImmSrc, ALUControl, Branch, Jump, Jalr,
    PC, Instr, Mem_WrAddr, Mem_WrData, ReadData, Result,
    PCW, ALUResultW, WriteDataW, StoreFunct3, MemWriteM
);

assign MemWrite = MemWriteM;
assign funct3   = StoreFunct3;

endmodule
