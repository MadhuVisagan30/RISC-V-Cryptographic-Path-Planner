module pl_reg_mw (
    input             clk, reset,

    // Data signals from Memory stage
    input      [31:0] ALUResultM,
    input      [31:0] ReadDataM,
    input      [31:0] PCPlus4M,
    input      [31:0] UResultM,
    input      [4:0]  RdM,
    input             IsAuipcM,
    input      [31:0] WriteDataM,

    // Control signals from Memory stage
    input             RegWriteM,
    input      [1:0]  ResultSrcM,

    // Data signals to Writeback stage
    output reg [31:0] ALUResultW,
    output reg [31:0] UResultW,
    output reg [31:0] ReadDataW,
    output reg [31:0] PCPlus4W,
    output reg [4:0]  RdW,
    output reg [31:0] WriteDataW,

    // Control signals to Writeback stage
    output reg        RegWriteW,
    output reg [1:0]  ResultSrcW,
    output reg        IsAuipcW
);

always @(posedge clk) begin
    if (reset) begin
        WriteDataW <= 32'b0;
        ALUResultW <= 32'b0;
        ReadDataW  <= 32'b0;
        PCPlus4W   <= 32'b0;
        RdW        <= 5'b0;
        RegWriteW  <= 1'b0;
        ResultSrcW <= 2'b0;
        IsAuipcW   <= 1'b0;
        UResultW   <= 32'b0;
    end
    else begin
        WriteDataW <= WriteDataM;
        ALUResultW <= ALUResultM;
        ReadDataW  <= ReadDataM;
        PCPlus4W   <= PCPlus4M;
        RdW        <= RdM;
        RegWriteW  <= RegWriteM;
        ResultSrcW <= ResultSrcM;
        IsAuipcW   <= IsAuipcM;
        UResultW   <= UResultM;
    end
end

endmodule