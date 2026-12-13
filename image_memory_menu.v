module image_memory_menu (
    input  clk,
    input  [3:0] image_select,
    input  [15:0] address,
    output reg [2:0] q
);

localparam IMG_MENU_TITLE      = 4'd0;
localparam IMG_P1_SELECTED     = 4'd1;
localparam IMG_P1_NOT_SELECTED = 4'd2;
localparam IMG_P2_SELECTED     = 4'd3;
localparam IMG_P2_NOT_SELECTED = 4'd4;
localparam IMG_COUNT_3         = 4'd5;
localparam IMG_COUNT_2         = 4'd6;
localparam IMG_COUNT_1         = 4'd7;
localparam IMG_START_MSG       = 4'd8;
localparam IMG_1_WON       = 4'd11;
localparam IMG_2_WON       = 4'd12;

localparam MENU_TITLE_W_CONST = 300; localparam MENU_TITLE_H_CONST = 210;
localparam P1_STATUS_W_CONST  = 100;  localparam P1_STATUS_H_CONST  = 100;
localparam P2_STATUS_W_CONST  = P1_STATUS_W_CONST; localparam P2_STATUS_H_CONST  = P1_STATUS_H_CONST;
localparam COUNT_IMG_W_CONST  = 100; localparam COUNT_IMG_H_CONST  = 100;

localparam START_MSG_W_CONST  = 301; localparam START_MSG_H_CONST  = 100;

localparam DEPTH_MENU_TITLE    = MENU_TITLE_W_CONST * MENU_TITLE_H_CONST;
localparam DEPTH_P_STATUS      = P1_STATUS_W_CONST  * P1_STATUS_H_CONST;
localparam DEPTH_COUNT_IMG     = COUNT_IMG_W_CONST  * COUNT_IMG_H_CONST;
localparam DEPTH_START_MSG     = START_MSG_W_CONST  * START_MSG_H_CONST;
localparam DEPTH_WIN             = 140  * 400;

reg [2:0] mem_menu_title[0:DEPTH_MENU_TITLE-1];
reg [2:0] mem_p1_selected[0:DEPTH_P_STATUS-1];
reg [2:0] mem_p1_not_selected[0:DEPTH_P_STATUS-1];
reg [2:0] mem_p2_selected[0:DEPTH_P_STATUS-1];
reg [2:0] mem_p2_not_selected[0:DEPTH_P_STATUS-1];
reg [2:0] mem_count_3[0:DEPTH_COUNT_IMG-1];
reg [2:0] mem_count_2[0:DEPTH_COUNT_IMG-1];
reg [2:0] mem_count_1[0:DEPTH_COUNT_IMG-1];
reg [2:0] mem_start_msg[0:DEPTH_START_MSG-1];
reg [2:0] mem_win_1[0:DEPTH_WIN-1];
reg [2:0] mem_win_2[0:DEPTH_WIN-1];

initial begin
    $readmemh("./menu_sprites/menu_title.txt",      mem_menu_title);
    $readmemh("./menu_sprites/P1selected.txt",      mem_p1_selected);
    $readmemh("./menu_sprites/P1_not_selected.txt", mem_p1_not_selected);
    $readmemh("./menu_sprites/P2selected.txt",      mem_p2_selected);
    $readmemh("./menu_sprites/P2_not_selected.txt", mem_p2_not_selected);
    $readmemh("./menu_sprites/count3.txt",          mem_count_3);
    $readmemh("./menu_sprites/count2.txt",          mem_count_2);
    $readmemh("./menu_sprites/count1.txt",          mem_count_1);
    $readmemh("./menu_sprites/start.txt",           mem_start_msg);
     $readmemh("./game_over_sprites/p1won.txt",           mem_win_1);
     $readmemh("./game_over_sprites/p2won.txt",           mem_win_2);
end

always @(posedge clk) begin
    case (image_select)
        IMG_MENU_TITLE:      q <= (address < DEPTH_MENU_TITLE) ? mem_menu_title[address]      : 3'b000;
        IMG_P1_SELECTED:     q <= (address < DEPTH_P_STATUS)   ? mem_p1_selected[address]     : 3'b000;
        IMG_P1_NOT_SELECTED: q <= (address < DEPTH_P_STATUS)   ? mem_p1_not_selected[address] : 3'b000;
        IMG_P2_SELECTED:     q <= (address < DEPTH_P_STATUS)   ? mem_p2_selected[address]     : 3'b000;
        IMG_P2_NOT_SELECTED: q <= (address < DEPTH_P_STATUS)   ? mem_p2_not_selected[address] : 3'b000;
        IMG_COUNT_3:         q <= (address < DEPTH_COUNT_IMG)  ? mem_count_3[address]         : 3'b000;
        IMG_COUNT_2:         q <= (address < DEPTH_COUNT_IMG)  ? mem_count_2[address]         : 3'b000;
        IMG_COUNT_1:         q <= (address < DEPTH_COUNT_IMG)  ? mem_count_1[address]         : 3'b000;
        IMG_START_MSG:       q <= (address < DEPTH_START_MSG)  ? mem_start_msg[address]       : 3'b000;
          IMG_1_WON:       q <= (address < DEPTH_WIN)  ? mem_win_1[address]       : 3'b000;
          IMG_2_WON:       q <= (address < DEPTH_WIN)  ? mem_win_2[address]       : 3'b000;
        default:             q <= 3'b000;
    endcase
end

endmodule
