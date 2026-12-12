module data_mem #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter MEM_SIZE   = 128
) (
    input                       clk,
    input                       wr_en,
    input      [2:0]            funct3,
    input      [ADDR_WIDTH-1:0] wr_addr,
    input      [31:0]           wr_data,
    output reg [DATA_WIDTH-1:0] rd_data_mem
);

    localparam ADDR_BITS = $clog2(MEM_SIZE);

    // 128 words x 32 bits = 512 bytes
    // Keep this exact array name for testbench compatibility.
    reg [31:0] data_ram [0:MEM_SIZE-1];

    // Map 0x02000000 to data_ram[0].
    wire [ADDR_WIDTH-1:0] local_addr =
        wr_addr - 32'h02000000;

    wire [ADDR_BITS-1:0] word_addr =
        local_addr[ADDR_BITS+1:2];

    // -----------------------------
    // WRITE OPERATIONS
    // -----------------------------
    always @(posedge clk) begin
        if (wr_en) begin
            case (funct3)

                // SB - Store Byte
                3'b000: begin
                    case (wr_addr[1:0])
                        2'b00: data_ram[word_addr][7:0]
                                    <= wr_data[7:0];

                        2'b01: data_ram[word_addr][15:8]
                                    <= wr_data[7:0];

                        2'b10: data_ram[word_addr][23:16]
                                    <= wr_data[7:0];

                        2'b11: data_ram[word_addr][31:24]
                                    <= wr_data[7:0];
                    endcase
                end

                // SH - Store Halfword
                3'b001: begin
                    if (wr_addr[1] == 1'b0) begin
                        data_ram[word_addr][15:0]
                            <= wr_data[15:0];
                    end
                    else begin
                        data_ram[word_addr][31:16]
                            <= wr_data[15:0];
                    end
                end

                // SW - Store Word
                3'b010: begin
                    data_ram[word_addr] <= wr_data;
                end

                default: ;
            endcase
        end
    end

    // -----------------------------
    // READ OPERATIONS
    // Asynchronous read
    // -----------------------------
    reg [7:0]  selected_byte;
    reg [15:0] selected_half;

    always @(*) begin

        selected_byte = 8'b0;
        selected_half = 16'b0;
        rd_data_mem   = 32'b0;

        case (wr_addr[1:0])
            2'b00: selected_byte = data_ram[word_addr][7:0];
            2'b01: selected_byte = data_ram[word_addr][15:8];
            2'b10: selected_byte = data_ram[word_addr][23:16];
            2'b11: selected_byte = data_ram[word_addr][31:24];
        endcase

        if (wr_addr[1] == 1'b0)
            selected_half = data_ram[word_addr][15:0];
        else
            selected_half = data_ram[word_addr][31:16];

        case (funct3)

            // LB
            3'b000:
                rd_data_mem = {
                    {24{selected_byte[7]}},
                    selected_byte
                };

            // LH
            3'b001:
                rd_data_mem = {
                    {16{selected_half[15]}},
                    selected_half
                };

            // LW
            3'b010:
                rd_data_mem = data_ram[word_addr];

            // LBU
            3'b100:
                rd_data_mem = {24'b0, selected_byte};

            // LHU
            3'b101:
                rd_data_mem = {16'b0, selected_half};

            default:
                rd_data_mem = 32'b0;

        endcase
    end

endmodule