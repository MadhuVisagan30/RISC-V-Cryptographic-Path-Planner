module mux3pc #(parameter WIDTH = 32) (
    input [WIDTH-1:0] d0, d1, d2,
    input [1:0] sel,
    output [WIDTH-1:0] y
);

assign y = (sel == 2'b00) ? d0 :
           (sel == 2'b01) ? d1 :
                            d2;

endmodule