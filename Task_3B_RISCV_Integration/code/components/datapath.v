
// datapath.v
module datapath (
    input         clk, reset,
    input  [1:0]  ResultSrc,
    input         ALUSrc, RegWrite,
    input  [1:0]  ImmSrc,
    input  [3:0]  ALUControl,
    input         Branch, Jump, Jalr,
    output [31:0] PC,
    input  [31:0] Instr,
    output [31:0] Mem_WrAddr, Mem_WrData,
    input  [31:0] ReadData,
    output [31:0] Result,
    output [31:0] PCW, ALUResultW, WriteDataW,
    output [2:0]  StoreFunct3,
    output        MemWriteM
);


wire [31:0] PCNext, PCJalr, PCPlus4, PCTarget;
wire [31:0] InstrD, PCD, PCPlus4D;
wire [31:0] RD1D, RD2D, ImmExtD;
wire [31:0] ImmExtRaw;
wire [31:0] RD1E, RD2E, ImmExtE, PCE, PCPlus4E;

wire [31:0] ALUResultE, WriteDataE;

wire [31:0] ALUResultM, WriteDataM, PCPlus4M;
wire [31:0] ReadDataM;
wire [31:0] ReadDataW;
wire [31:0] PCPlus4W, ResultW;

wire [31:0] SrcA, SrcB;
wire [31:0] PCTargetSelected;

wire [31:0] ForwardedA, ForwardedB;
wire [31:0] ALUResultForwardM;

wire [31:0] PCTargetE, PCJalrE;
wire [31:0] UResultE, UResultM, UResultW;

wire [4:0] Rs1E, Rs2E, RdE, RdM, RdW;
wire [2:0] Funct3D, Funct3E,Funct3M;
wire IsAuipcD, IsAuipcE;
wire IsAuipcM, IsAuipcW;

wire RegWriteD, RegWriteE, RegWriteM, RegWriteW;
wire [1:0] ResultSrcD, ResultSrcE, ResultSrcM, ResultSrcW;
wire MemWriteD, MemWriteE;
wire ALUSrcD, ALUSrcE, BranchD, BranchE;
wire JumpD, JumpE, JalrD, JalrE;
wire [1:0] ImmSrcD;
wire [3:0] ALUControlD, ALUControlE;

wire Zero, TakeBranch, PCSrcE;
wire StallF, StallD, FlushD, FlushE;
wire [1:0] ForwardAE, ForwardBE;


wire [31:0] ResultD;

wire [1:0] ResultSrcCtrl;
wire MemWriteCtrl, ALUSrcCtrl, RegWriteCtrl;
wire BranchCtrl, JumpCtrl, JalrCtrl;
wire [1:0] ImmSrcCtrl;
wire [3:0] ALUControlCtrl;

assign PCSrcE = (BranchE && TakeBranch) || JumpE || JalrE;

controller ctrl (
    .op(InstrD[6:0]),
    .funct3(InstrD[14:12]),
    .funct7b5(InstrD[30]),
    .ResultSrc(ResultSrcCtrl),
    .MemWrite(MemWriteCtrl),
    .ALUSrc(ALUSrcCtrl),
    .RegWrite(RegWriteCtrl),
    .Branch(BranchCtrl),
    .Jump(JumpCtrl),
    .Jalr(JalrCtrl),
    .ImmSrc(ImmSrcCtrl),
    .ALUControl(ALUControlCtrl)
);

// next PC logic
mux2 #(32) pcmux (
    PCPlus4,
    PCTargetSelected,
    PCSrcE,
    PCNext
);

mux2 #(32) jalrmux (
    PCNext,
    PCJalrE,
    JalrE,
    PCJalr
);

// stallF - should be wired from hazard unit

reset_ff #(32) pcreg(clk, reset, StallF, PCJalr, PC);
adder          pcadd4(PC, 32'd4, PCPlus4);

// Pipeline Register 1 -> Fetch | Decode

pl_reg_fd plfd (
    .clk(clk),
    .en(StallD),
    .clr(FlushD || reset),
    .InstrF(Instr),
    .PCF(PC),
    .PCPlus4F(PCPlus4),
    .InstrD(InstrD),
    .PCD(PCD),
    .PCPlus4D(PCPlus4D)
);


// register file logic
reg_file rf (
    .clk(clk),
    .wr_en(RegWriteW),
    .rd_addr1(InstrD[19:15]),
    .rd_addr2(InstrD[24:20]),
    .wr_addr(RdW),
    .wr_data(ResultW),
    .rd_data1(RD1D),
    .rd_data2(RD2D)
);

imm_extend ext (
    .instr(InstrD[31:7]),
    .immsrc(ImmSrcCtrl),
    .immext(ImmExtRaw)
);

assign ImmExtD =
    (InstrD[6:0] == 7'b0110111 ||
     InstrD[6:0] == 7'b0010111)
    ? {InstrD[31:12], 12'b0}
    : ImmExtRaw;

pl_reg_de plde (
    .clk(clk),
    .en(~StallD),
    .clr(FlushE || reset),

    // Data
    .RD1D(RD1D),
    .RD2D(RD2D),
    .ImmExtD(ImmExtD),
    .PCD(PCD),
    .PCPlus4D(PCPlus4D),

    // Register addresses
    .Rs1D(InstrD[19:15]),
    .Rs2D(InstrD[24:20]),
    .RdD(InstrD[11:7]),

    // Control signals
    .RegWriteD(RegWriteCtrl),
    .ResultSrcD(ResultSrcCtrl),
    .MemWriteD(MemWriteCtrl),
    .JumpD(JumpCtrl),
.JalrD(JalrCtrl),
.BranchD(BranchCtrl),
.ALUControlD(ALUControlCtrl),
.ALUSrcD(ALUSrcCtrl),

    // Execute-stage outputs
    .RD1E(RD1E),
    .RD2E(RD2E),
    .ImmExtE(ImmExtE),
    .PCE(PCE),
    .PCPlus4E(PCPlus4E),
    .Rs1E(Rs1E),
    .Rs2E(Rs2E),
    .RdE(RdE),
    .RegWriteE(RegWriteE),
    .ResultSrcE(ResultSrcE),
    .MemWriteE(MemWriteE),
    .JumpE(JumpE),
    .BranchE(BranchE),
    .ALUControlE(ALUControlE),
    .ALUSrcE(ALUSrcE),
	 .JalrE(JalrE),
	 
	 .Funct3D(InstrD[14:12]),
.Funct3E(Funct3E),
.IsAuipcD(InstrD[6:0] == 7'b0010111),
.IsAuipcE(IsAuipcE)
);

// Branch decision in Execute stage
assign TakeBranch =
    (Funct3E == 3'b000) ? (ForwardedA == ForwardedB) :
    (Funct3E == 3'b001) ? (ForwardedA != ForwardedB) :
    (Funct3E == 3'b100) ? ($signed(ForwardedA) < $signed(ForwardedB)) :
    (Funct3E == 3'b101) ? ($signed(ForwardedA) >= $signed(ForwardedB)) :
    (Funct3E == 3'b110) ? (ForwardedA < ForwardedB) :
    (Funct3E == 3'b111) ? (ForwardedA >= ForwardedB) :
    1'b0;
	 
	 
//ALU logic
// Select the correct value for MEM-stage forwarding
assign ALUResultForwardM =
    (ResultSrcM == 2'b01) ? ReadData : ALUResultM;


// Execute stage: forwarding muxes
mux3 #(32) forward_a (
    RD1E, ResultW, ALUResultForwardM, ForwardAE, ForwardedA
);

mux3 #(32) forward_b (
    RD2E, ResultW, ALUResultForwardM, ForwardBE, ForwardedB
);

// Execute stage: ALU operand B
mux2 #(32) srcb_mux (
    ForwardedB, ImmExtE, ALUSrcE, SrcB
);

// Execute stage: ALU
alu alu (
    ForwardedA, SrcB, ALUControlE, ALUResultE, Zero
);

// Store data comes from the forwarded second operand
assign WriteDataE = ForwardedB;
// U-type result: LUI uses the immediate;
// AUIPC adds the immediate to the instruction's PC.
assign UResultE = IsAuipcE ? (PCE + ImmExtE) : ImmExtE;

// Branch/jump target calculation
adder #(32) branch_adder (
    PCE, ImmExtE, PCTargetE
);

assign PCTargetSelected = PCTargetE;

assign PCJalrE = {ALUResultE[31:1], 1'b0};

// Pipeline Register 3: Execute -> Memory
pl_reg_em plem (
    .clk(clk),
    .clr(reset),

    .ALUResultE(ALUResultE),
    .WriteDataE(WriteDataE),
    .PCPlus4E(PCPlus4E),
    .RdE(RdE),
    .RegWriteE(RegWriteE),
    .ResultSrcE(ResultSrcE),
    .MemWriteE(MemWriteE),

    .ALUResultM(ALUResultM),
    .WriteDataM(WriteDataM),
    .PCPlus4M(PCPlus4M),
    .RdM(RdM),
    .RegWriteM(RegWriteM),
    .ResultSrcM(ResultSrcM),
    .MemWriteM(MemWriteM),.IsAuipcE(IsAuipcE),
.IsAuipcM(IsAuipcM),.UResultE(UResultE),
.UResultM(UResultM),.Funct3E(Funct3E),
.Funct3M(Funct3M)
);


// Pipeline Register 4: Memory -> Writeback
pl_reg_mw plmw (
    .clk(clk),
    .reset(reset),

    .ALUResultM(ALUResultM),
    .ReadDataM(ReadData),
    .PCPlus4M(PCPlus4M),
    .RdM(RdM),
    .RegWriteM(RegWriteM),
    .ResultSrcM(ResultSrcM),

    .ALUResultW(ALUResultW),
    .ReadDataW(ReadDataW),
    .PCPlus4W(PCPlus4W),
    .RdW(RdW),
    .RegWriteW(RegWriteW),
    .ResultSrcW(ResultSrcW),.IsAuipcM(IsAuipcM),
.IsAuipcW(IsAuipcW),.UResultM(UResultM),
.UResultW(UResultW),.WriteDataM(WriteDataM),
.WriteDataW(WriteDataW)
);


// Result Source
// Writeback result selection
mux4 #(32) resultmux (
    ALUResultW,
    ReadDataW,
    PCPlus4W,
    UResultW,
    ResultSrcW,
    ResultW
);

assign Result = ResultW;

// Hazard detection and forwarding control
hazard_unit hu (
    .Rs1D(InstrD[19:15]),
    .Rs2D(InstrD[24:20]),
    .Rs1E(Rs1E),
    .Rs2E(Rs2E),
    .RdE(RdE),
    .RdM(RdM),
    .RdW(RdW),
    .PCSrcE(PCSrcE),
    .ResultSrcE0(ResultSrcE[0]),
    .RegWriteM(RegWriteM),
    .RegWriteW(RegWriteW),
    .ForwardAE(ForwardAE),
    .ForwardBE(ForwardBE),
    .StallF(StallF),
    .StallD(StallD),
    .FlushD(FlushD),
    .FlushE(FlushE),.ALUSrcD(ALUSrcCtrl),
.BranchD(BranchCtrl)
);

assign Mem_WrData = WriteDataM;
assign Mem_WrAddr = ALUResultM;
assign StoreFunct3 = Funct3M;

// Debug outputs aligned with the pipeline
assign PCW = PCPlus4W - 32'd4;


endmodule
