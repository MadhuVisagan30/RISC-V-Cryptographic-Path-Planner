
module pl_reg_em (
    input             clk,
    input             clr,

    // Data signals from Execute stage
    input      [31:0] ALUResultE,
    input      [31:0] WriteDataE,
    input      [31:0] PCPlus4E,
    input      [4:0]  RdE,
	 input IsAuipcE,

    // Control signals from Execute stage
    input             RegWriteE,
    input      [1:0]  ResultSrcE,
    input             MemWriteE,
	 input [31:0] UResultE,
	 
	 input      [2:0] Funct3E,
output reg [2:0] Funct3M,

    // Data signals to Memory stage
    output reg [31:0] ALUResultM,
    output reg [31:0] WriteDataM,
    output reg [31:0] PCPlus4M,
    output reg [4:0]  RdM,

    // Control signals to Memory stage
    output reg        RegWriteM,
    output reg [1:0]  ResultSrcM,
    output reg        MemWriteM,
	 output reg IsAuipcM,output reg [31:0] UResultM
);

always @(posedge clk) begin
    if (clr) begin
		  
		  Funct3M <= 3'b000;
        ALUResultM <= 0;
        WriteDataM <= 0;
        PCPlus4M   <= 0;
        RdM        <= 0;

        RegWriteM  <= 0;
        ResultSrcM <= 0;
        MemWriteM  <= 0;
		  IsAuipcM <= 1'b0;
		  
		  UResultM <= 32'b0;
    end
    else begin
	 
		  Funct3M <= Funct3E;
        ALUResultM <= ALUResultE;
        WriteDataM <= WriteDataE;
        PCPlus4M   <= PCPlus4E;
        RdM        <= RdE;
		  UResultM <= UResultE;

        RegWriteM  <= RegWriteE;
        ResultSrcM <= ResultSrcE;
        MemWriteM  <= MemWriteE;
		  IsAuipcM <= IsAuipcE;
    end
end

endmodule
