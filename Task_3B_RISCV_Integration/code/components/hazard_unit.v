
module hazard_unit (
    input      [4:0] Rs1D,
    input      [4:0] Rs2D,
    input      [4:0] Rs1E,
    input      [4:0] Rs2E,
    input      [4:0] RdE,
    input      [4:0] RdM,
    input      [4:0] RdW,
    input            PCSrcE,
    input            ResultSrcE0,
    input            RegWriteM,
    input            RegWriteW,
	 input ALUSrcD,
input BranchD,

    output reg [1:0] ForwardAE,
    output reg [1:0] ForwardBE,
    output           StallF,
    output           StallD,
    output           FlushD,
    output           FlushE
);

    // Forwarding controls
    always @(*) begin
        ForwardAE = 2'b00;
        ForwardBE = 2'b00;

        // EX/MEM forwarding has priority over MEM/WB
        if (RegWriteM && (RdM != 0) && (RdM == Rs1E))
            ForwardAE = 2'b10;
        else if (RegWriteW && (RdW != 0) && (RdW == Rs1E))
            ForwardAE = 2'b01;

        if (RegWriteM && (RdM != 0) && (RdM == Rs2E))
            ForwardBE = 2'b10;
        else if (RegWriteW && (RdW != 0) && (RdW == Rs2E))
            ForwardBE = 2'b01;
    end

    // Load-use hazard detection
    wire lwStall =
    ResultSrcE0 &&
    (RdE != 0) &&
    (
        (RdE == Rs1D) ||
        ((RdE == Rs2D) && (!ALUSrcD || BranchD))
    );

    assign StallF = lwStall;
    assign StallD = lwStall;

    // Flush Decode after a taken branch/jump in Execute.
    assign FlushD = PCSrcE;
    assign FlushE = lwStall || PCSrcE;

endmodule
