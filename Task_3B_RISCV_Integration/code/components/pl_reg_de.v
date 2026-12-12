
module pl_reg_de (
    input             clk,
    input             en,
    input             clr,

    // Data signals from Decode stage
    input      [31:0] RD1D,
    input      [31:0] RD2D,
    input      [31:0] ImmExtD,
    input      [31:0] PCD,
    input      [31:0] PCPlus4D,
	 input [2:0] Funct3D,
	 input IsAuipcD,

    // Register addresses
    input      [4:0]  Rs1D,
    input      [4:0]  Rs2D,
    input      [4:0]  RdD,

    // Control signals from Decode stage
    input             RegWriteD,
    input      [1:0]  ResultSrcD,
    input             MemWriteD,
input             JumpD,
input             JalrD,
input             BranchD,
    input      [3:0]  ALUControlD,
    input             ALUSrcD,

    // Data signals to Execute stage
    output reg [31:0] RD1E,
    output reg [31:0] RD2E,
    output reg [31:0] ImmExtE,
    output reg [31:0] PCE,
    output reg [31:0] PCPlus4E,

    // Register addresses to Execute stage
    output reg [4:0]  Rs1E,
    output reg [4:0]  Rs2E,
    output reg [4:0]  RdE,
	 output reg [2:0] Funct3E,
	 output reg IsAuipcE,

    // Control signals to Execute stage
    output reg        RegWriteE,
    output reg [1:0]  ResultSrcE,
    output reg        MemWriteE,
    output reg        JumpE,
output reg        JalrE,
output reg        BranchE,
    output reg [3:0]  ALUControlE,
    output reg        ALUSrcE
);

always @(posedge clk) begin
    if (clr) begin
        RD1E       <= 0;
        RD2E       <= 0;
        ImmExtE    <= 0;
        PCE        <= 0;
        PCPlus4E   <= 0;

        Rs1E       <= 0;
        Rs2E       <= 0;
        RdE        <= 0;

        RegWriteE  <= 0;
        ResultSrcE <= 0;
        MemWriteE  <= 0;
        JumpE      <= 0;
		  JalrE <= 1'b0;
        BranchE    <= 0;
        ALUControlE <= 0;
        ALUSrcE    <= 0;
		  
		  Funct3E <= 3'b000;
		  IsAuipcE <= 1'b0;
    end
    else if (en) begin
        RD1E       <= RD1D;
        RD2E       <= RD2D;
        ImmExtE    <= ImmExtD;
        PCE        <= PCD;
        PCPlus4E   <= PCPlus4D;

        Rs1E       <= Rs1D;
        Rs2E       <= Rs2D;
        RdE        <= RdD;

        RegWriteE  <= RegWriteD;
        ResultSrcE <= ResultSrcD;
        MemWriteE  <= MemWriteD;
        JumpE      <= JumpD;
		  JalrE <= JalrD;
        BranchE    <= BranchD;
        ALUControlE <= ALUControlD;
        ALUSrcE    <= ALUSrcD;
		  
		  Funct3E <= Funct3D;
		  IsAuipcE <= IsAuipcD;
    end
end

endmodule
