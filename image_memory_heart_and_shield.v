module image_memory_heart_and_shield (
    input  clk,
    input  [2:0] image_select,
    input  [15:0] address,
    output reg [2:0] q
);

localparam HEART_0      = 4'd0;
localparam HEART_1      = 4'd1;
localparam HEART_2      = 4'd2;
localparam HEART_3      = 4'd3;
localparam SHIELD_0     = 4'd4;
localparam SHIELD_1     = 4'd5;
localparam SHIELD_2     = 4'd6;
localparam SHIELD_3     = 4'd7;

localparam W_1 = 52; localparam W_2 = 124; localparam W_3  = 196;  localparam H  = 44;

localparam START_MSG_W_CONST  = 301; localparam START_MSG_H_CONST  = 100;

localparam DEPTH_1    = W_1 * H;
localparam DEPTH_2    = W_2 * H;
localparam DEPTH_3    = W_3 * H;

reg [2:0] all_0        [0:DEPTH_1-1];
reg [2:0] heart_1      [0:DEPTH_1-1];
reg [2:0] heart_2      [0:DEPTH_2-1];
reg [2:0] heart_3      [0:DEPTH_3-1];
reg [2:0] shield_1     [0:DEPTH_1-1];
reg [2:0] shield_2     [0:DEPTH_2-1];
reg [2:0] shield_3     [0:DEPTH_3-1];

initial begin
    $readmemh("./hearts_and_shields/all_0.txt",       all_0);
    $readmemh("./hearts_and_shields/heart_1.txt",       heart_1);
    $readmemh("./hearts_and_shields/heart_2.txt",       heart_2);
    $readmemh("./hearts_and_shields/heart_3.txt",       heart_3);
    $readmemh("./hearts_and_shields/shield_1.txt",      shield_1);
    $readmemh("./hearts_and_shields/shield_2.txt",      shield_2);
    $readmemh("./hearts_and_shields/shield_3.txt",      shield_3);
end

always @(posedge clk) begin
    case (image_select)
         HEART_0:      q <= (address < DEPTH_1)   ? all_0[address]     : 3'b000;
        HEART_1:      q <= (address < DEPTH_1)   ? heart_1[address]     : 3'b000;
        HEART_2:      q <= (address < DEPTH_2)   ? heart_2[address]     : 3'b000;
        HEART_3:      q <= (address < DEPTH_3)   ? heart_3[address]     : 3'b000;
          SHIELD_0:     q <= (address < DEPTH_1)   ? all_0[address]     : 3'b000;
        SHIELD_1:     q <= (address < DEPTH_1)   ? shield_1[address]    : 3'b000;
        SHIELD_2:     q <= (address < DEPTH_2)   ? shield_2[address]    : 3'b000;
        SHIELD_3:     q <= (address < DEPTH_3)   ? shield_3[address]    : 3'b000;
        default:      q <= 3'b000;
    endcase
end

endmodule
