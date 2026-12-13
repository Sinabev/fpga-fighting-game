module image_memory (
    input               clock,
    input        [4:0]  state,
    input        [15:0] address,
    output reg   [2:0]  q
);

localparam FRAME_IDLE                  = 5'd0;
localparam FRAME_ATTACK_STARTUP_1      = 5'd1;
localparam FRAME_ATTACK_ACTIVE_1       = 5'd2;
localparam FRAME_ATTACK_RECOVERY_1     = 5'd3;
localparam FRAME_BLOCK_1                 = 5'd4;
localparam FRAME_DIR_ATTACK_STARTUP_1  = 5'd5;
localparam FRAME_DIR_ATTACK_ACTIVE_1   = 5'd6;
localparam FRAME_DIR_ATTACK_RECOVERY_1 = 5'd7;
localparam FRAME_GET_HIT_1   = 5'd8;

localparam FRAME_IDLE_P2               = 5'd9;
localparam FRAME_ATTACK_STARTUP_2      = 5'd10;
localparam FRAME_ATTACK_ACTIVE_2       = 5'd11;
localparam FRAME_ATTACK_RECOVERY_2     = 5'd12;
localparam FRAME_BLOCK_2               = 5'd13;
localparam FRAME_DIR_ATTACK_STARTUP_2  = 5'd14;
localparam FRAME_DIR_ATTACK_ACTIVE_2   = 5'd15;
localparam FRAME_DIR_ATTACK_RECOVERY_2 = 5'd16;
localparam FRAME_GET_HIT_2             = 5'd17;

localparam IMAGE_WIDTH_S0  = 97; localparam IMAGE_HEIGHT_S0 = 160;
localparam IMAGE_WIDTH_S1  = 129; localparam IMAGE_HEIGHT_S1 = 112;
localparam IMAGE_WIDTH_S2  = 177; localparam IMAGE_HEIGHT_S2 = 92;
localparam IMAGE_WIDTH_S5  = 117; localparam IMAGE_HEIGHT_S5 = 156;
localparam IMAGE_WIDTH_S6  = 117; localparam IMAGE_HEIGHT_S6 = 156;
localparam IMAGE_WIDTH_S7  = 97; localparam IMAGE_HEIGHT_S7 = 112;
localparam IMAGE_WIDTH_S8  = 97; localparam IMAGE_HEIGHT_S8 = 144;

localparam DEPTH_S0 = IMAGE_WIDTH_S0 * IMAGE_HEIGHT_S0;
localparam DEPTH_S1 = IMAGE_WIDTH_S1 * IMAGE_HEIGHT_S1;
localparam DEPTH_S2 = IMAGE_WIDTH_S2 * IMAGE_HEIGHT_S2;
localparam DEPTH_S5 = IMAGE_WIDTH_S5 * IMAGE_HEIGHT_S5;
localparam DEPTH_S6 = IMAGE_WIDTH_S6 * IMAGE_HEIGHT_S6;
localparam DEPTH_S7 = IMAGE_WIDTH_S7 * IMAGE_HEIGHT_S7;
localparam DEPTH_S8 = IMAGE_WIDTH_S8 * IMAGE_HEIGHT_S8;

reg [2:0] mem_p1_idle[0:DEPTH_S0-1];
reg [2:0] mem_p1_attack_1[0:DEPTH_S1-1];
reg [2:0] mem_p1_attack_2[0:DEPTH_S2-1];
reg [2:0] mem_p1_dir_attack_1[0:DEPTH_S5-1];
reg [2:0] mem_p1_dir_attack_2[0:DEPTH_S6-1];
reg [2:0] mem_p1_block[0:DEPTH_S7-1];
reg [2:0] mem_p1_get_hit[0:DEPTH_S8-1];

reg [2:0] mem_p2_idle[0:DEPTH_S0-1];
reg [2:0] mem_p2_attack_1[0:DEPTH_S1-1];
reg [2:0] mem_p2_attack_2[0:DEPTH_S2-1];
reg [2:0] mem_p2_dir_attack_1[0:DEPTH_S5-1];
reg [2:0] mem_p2_dir_attack_2[0:DEPTH_S6-1];
reg [2:0] mem_p2_block[0:DEPTH_S7-1];
reg [2:0] mem_p2_get_hit[0:DEPTH_S8-1];

initial begin

    $readmemh("./ss_images/ss_idle_1.txt", mem_p1_idle);
    $readmemh("./ss_images/ss_attack_1_1.txt", mem_p1_attack_1);
    $readmemh("./ss_images/ss_attack_2_1.txt", mem_p1_attack_2);
    $readmemh("./ss_images/ss_directional_attack_1.txt", mem_p1_dir_attack_1);
    $readmemh("./ss_images/ss_directional_attack_1.txt", mem_p1_dir_attack_2);
     $readmemh("./ss_images/ss_hit_1.txt", mem_p1_get_hit);
     $readmemh("./ss_images/ss_block_1.txt", mem_p1_block);

    $readmemh("./ss_images/ss_idle_2.txt", mem_p2_idle);
    $readmemh("./ss_images/ss_attack_1_2.txt", mem_p2_attack_1);
    $readmemh("./ss_images/ss_attack_2_2.txt", mem_p2_attack_2);
    $readmemh("./ss_images/ss_directional_attack_2.txt", mem_p2_dir_attack_1);
    $readmemh("./ss_images/ss_directional_attack_2.txt", mem_p2_dir_attack_2);
     $readmemh("./ss_images/ss_hit_2.txt", mem_p2_get_hit);
     $readmemh("./ss_images/ss_block_2.txt", mem_p2_block);

end

always @(posedge clock) begin
    case (state)

        FRAME_IDLE:                  q <= (address < DEPTH_S0) ? mem_p1_idle[address] : 3'b0;
        FRAME_ATTACK_STARTUP_1:      q <= (address < DEPTH_S1) ? mem_p1_attack_1[address] : 3'b0;
        FRAME_ATTACK_ACTIVE_1:       q <= (address < DEPTH_S2) ? mem_p1_attack_2[address] : 3'b0;
        FRAME_ATTACK_RECOVERY_1:     q <= (address < DEPTH_S2) ? mem_p1_attack_2[address] : 3'b0;
        FRAME_DIR_ATTACK_STARTUP_1:  q <= (address < DEPTH_S5) ? mem_p1_dir_attack_1[address] : 3'b0;
        FRAME_DIR_ATTACK_ACTIVE_1:   q <= (address < DEPTH_S6) ? mem_p1_dir_attack_2[address] : 3'b0;
        FRAME_DIR_ATTACK_RECOVERY_1: q <= (address < DEPTH_S6) ? mem_p1_dir_attack_2[address] : 3'b0;
          FRAME_BLOCK_1:                    q <= (address < DEPTH_S7) ? mem_p1_block[address] : 3'b0;
        FRAME_GET_HIT_1:                    q <= (address < DEPTH_S8) ? mem_p1_get_hit[address] : 3'b0;

        FRAME_IDLE_P2:               q <= (address < DEPTH_S0) ? mem_p2_idle[address] : 3'b0;
        FRAME_ATTACK_STARTUP_2:      q <= (address < DEPTH_S1) ? mem_p2_attack_1[address] : 3'b0;
        FRAME_ATTACK_ACTIVE_2:       q <= (address < DEPTH_S2) ? mem_p2_attack_2[address] : 3'b0;
        FRAME_ATTACK_RECOVERY_2:     q <= (address < DEPTH_S2) ? mem_p2_attack_2[address] : 3'b0;
        FRAME_DIR_ATTACK_STARTUP_2:  q <= (address < DEPTH_S5) ? mem_p2_dir_attack_1[address] : 3'b0;
        FRAME_DIR_ATTACK_ACTIVE_2:   q <= (address < DEPTH_S6) ? mem_p2_dir_attack_2[address] : 3'b0;
        FRAME_DIR_ATTACK_RECOVERY_2: q <= (address < DEPTH_S6) ? mem_p2_dir_attack_2[address] : 3'b0;
          FRAME_BLOCK_2:                    q <= (address < DEPTH_S7) ? mem_p2_block[address] : 3'b0;
        FRAME_GET_HIT_2:                    q <= (address < DEPTH_S8) ? mem_p2_get_hit[address] : 3'b0;

        default: q <= 3'd0;
    endcase
end
endmodule
