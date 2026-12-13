module clk_25MHz_generator(
    input clk,
    output reg clk_25MHz
);

initial clk_25MHz = 1'b0;

always @(posedge clk) begin
    clk_25MHz <= ~ clk_25MHz;

end
endmodule
