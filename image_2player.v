module image_2player(
    input  clk,
    input  reset_round,
    input  play_enable,
    input  single_step_mode,
    input  key_step_trigger,

    input  right_move_p1,
    input  left_move_p1,
    input  attack_move_p1,

    input  right_move_p2,
    input  left_move_p2,
    input  attack_move_p2,

    input  hurt_box_en,
    input  hit_box_en,
    input  [9:0] h_count,
    input  [9:0] v_count,

    output reg [7:0] o_red,
    output reg [7:0] o_green,
    output reg [7:0] o_blue,

     output wire [2:0] player_1_health,
     output wire [2:0] player_2_health,
     output reg game_ended,
     output p1_has_won,
     output p2_has_won
);

// Sprite ROM frame indices.
localparam FRAME_IDLE                  = 5'd0;
localparam FRAME_ATTACK_STARTUP_1      = 5'd1;
localparam FRAME_ATTACK_ACTIVE_1       = 5'd2;
localparam FRAME_ATTACK_RECOVERY_1     = 5'd3;
localparam FRAME_BLOCK_1                    = 5'd4;
localparam FRAME_DIR_ATTACK_STARTUP_1  = 5'd5;
localparam FRAME_DIR_ATTACK_ACTIVE_1   = 5'd6;
localparam FRAME_DIR_ATTACK_RECOVERY_1 = 5'd7;
localparam FRAME_GET_HIT_1              = 5'd8;

localparam FRAME_IDLE_P2               = 5'd9;
localparam FRAME_ATTACK_STARTUP_2      = 5'd10;
localparam FRAME_ATTACK_ACTIVE_2       = 5'd11;
localparam FRAME_ATTACK_RECOVERY_2     = 5'd12;
localparam FRAME_BLOCK_2                    = 5'd13;
localparam FRAME_DIR_ATTACK_STARTUP_2  = 5'd14;
localparam FRAME_DIR_ATTACK_ACTIVE_2   = 5'd15;
localparam FRAME_DIR_ATTACK_RECOVERY_2 = 5'd16;
localparam FRAME_GET_HIT_2              = 5'd17;

// Startup, active, recovery, hit and block states.
localparam FSM_P1_IDLE  = 4'd0;
localparam FSM_P1_NA1   = 4'd1;
localparam FSM_P1_NA2   = 4'd2;
localparam FSM_P1_NA3   = 4'd3;
localparam FSM_P1_DA1   = 4'd5;
localparam FSM_P1_DA2   = 4'd6;
localparam FSM_P1_DA3   = 4'd7;
localparam FSM_P1_HIT   = 4'd8;
localparam FSM_P1_BLOCK   = 4'd9;

localparam FSM_P2_IDLE  = 4'd0;
localparam FSM_P2_NA1   = 4'd1;
localparam FSM_P2_NA2   = 4'd2;
localparam FSM_P2_NA3   = 4'd3;
localparam FSM_P2_DA1   = 4'd5;
localparam FSM_P2_DA2   = 4'd6;
localparam FSM_P2_DA3   = 4'd7;
localparam FSM_P2_HIT   = 4'd8;
localparam FSM_P2_BLOCK   = 4'd9;

localparam IMAGE_WIDTH_S0  = 97;  localparam IMAGE_HEIGHT_S0 = 160; localparam start_y0 = 320;
localparam IMAGE_WIDTH_S1  = 129; localparam IMAGE_HEIGHT_S1 = 112; localparam start_y1 = 368;
localparam IMAGE_WIDTH_S2  = 177; localparam IMAGE_HEIGHT_S2 = 92;  localparam start_y2 = 388;
localparam IMAGE_WIDTH_S5  = 117; localparam IMAGE_HEIGHT_S5 = 156; localparam start_y5 = 324;
localparam IMAGE_WIDTH_S6  = 117; localparam IMAGE_HEIGHT_S6 = 156; localparam start_y6 = 324;
localparam IMAGE_WIDTH_S7  = 97; localparam IMAGE_HEIGHT_S7 = 112; localparam start_y7 = 368;
localparam IMAGE_WIDTH_S8  = 97; localparam IMAGE_HEIGHT_S8 = 144; localparam start_y8 = 336;

parameter start_x_P1_initial = 10;
parameter start_x_P2_initial = 640 - IMAGE_WIDTH_S0 - 10;
localparam SCREEN_W    = 640;
localparam SCREEN_MIN_X = 0;

parameter MOVE_SPEED_DIVIDER = 250000;
reg [17:0] move_counter_p1 = 0;
reg [17:0] move_counter_p2 = 0;

localparam P1_MOVE_RIGHT_AMOUNT = 3;
localparam P1_MOVE_LEFT_AMOUNT  = 2;

localparam P2_MOVE_RIGHT_AMOUNT = 2;
localparam P2_MOVE_LEFT_AMOUNT  = 3;

localparam [7:0] BG_R = 8'd230, BG_G = 8'd255, BG_B = 8'd247;

reg key_step_trigger_meta = 1'b0;
reg key_step_trigger_sync = 1'b0;
reg key_step_trigger_prev = 1'b0;
wire key_step_event;

always @(posedge clk) begin
    key_step_trigger_meta <= key_step_trigger;
    key_step_trigger_sync <= key_step_trigger_meta;
    key_step_trigger_prev <= key_step_trigger_sync;
end
assign key_step_event = key_step_trigger_sync & ~key_step_trigger_prev;
wire game_logic_clk_en;
assign game_logic_clk_en = ((~single_step_mode) | (  single_step_mode & key_step_event)) & all_alive & play_enable & ~reset_round;

reg [2:0] controls_meta_p1 = 3'b000;
reg r_sync_p1 = 1'b0, l_sync_p1 = 1'b0, s_sync_p1 = 1'b0;
always @(posedge clk) begin
    controls_meta_p1 <= {right_move_p1, left_move_p1, attack_move_p1};
    {r_sync_p1, l_sync_p1, s_sync_p1} <= controls_meta_p1;
end
reg [2:0] controls_meta_p2 = 3'b000;
reg r_sync_p2 = 1'b0, l_sync_p2 = 1'b0, s_sync_p2 = 1'b0;
always @(posedge clk) begin
    controls_meta_p2 <= {right_move_p2, left_move_p2, attack_move_p2};
    {r_sync_p2, l_sync_p2, s_sync_p2} <= controls_meta_p2;
end

// Hardware cycles and manual-step counts.
localparam DELAY_TICKS_FOR_ATTACK_STARTUP_CLOCK    = 2_083_333;
localparam DELAY_TICKS_FOR_ATTACK_ACTIVE_CLOCK     = 833_333;
localparam DELAY_TICKS_FOR_ATTACK_RECOVERY_CLOCK   = 6_666_667;
localparam DELAY_TICKS_FOR_DIR_ATTACK_STARTUP_CLOCK= 1_666_666;
localparam DELAY_TICKS_FOR_DIR_ATTACK_ACTIVE_CLOCK = 1_250_000;
localparam DELAY_TICKS_FOR_DIR_ATTACK_RECOVERY_CLOCK= 6_250_000;
localparam DELAY_TICKS_FOR_HIT_CLOCK= 6_666_667;
localparam DELAY_TICKS_FOR_BLOCK_CLOCK= 5_833_333;

localparam DELAY_TICKS_FOR_ATTACK_STARTUP_MANUAL    = 5;
localparam DELAY_TICKS_FOR_ATTACK_ACTIVE_MANUAL     = 2;
localparam DELAY_TICKS_FOR_ATTACK_RECOVERY_MANUAL   = 16;
localparam DELAY_TICKS_FOR_DIR_ATTACK_STARTUP_MANUAL= 4;
localparam DELAY_TICKS_FOR_DIR_ATTACK_ACTIVE_MANUAL = 3;
localparam DELAY_TICKS_FOR_DIR_ATTACK_RECOVERY_MANUAL= 15;
localparam DELAY_TICKS_FOR_HIT_MANUAL= 16;
localparam DELAY_TICKS_FOR_BLOCK_MANUAL= 14;

reg [3:0]  fsm_state_p1;
reg [24:0] delay_cnt_p1;
initial begin fsm_state_p1 = FSM_P1_IDLE; delay_cnt_p1 = 0; end

always @(posedge clk) begin
    if (reset_round) begin
        fsm_state_p1 <= FSM_P1_IDLE;
        delay_cnt_p1 <= 0;
    end else if (game_logic_clk_en) begin

         if (collision_p2_hits_p1_blocked) begin
            fsm_state_p1 <= FSM_P1_BLOCK;
            delay_cnt_p1 <= 0;

         end else if (collision_p2_hits_p1_hurtful && !collision_p2_hits_p1_blocked) begin
            fsm_state_p1 <= FSM_P1_HIT;
            delay_cnt_p1 <= 0;

         end else begin
        case (fsm_state_p1)
            FSM_P1_IDLE: begin
                fsm_state_p1 <= s_sync_p1 ? ((r_sync_p1|l_sync_p1) ? FSM_P1_DA1 : FSM_P1_NA1): FSM_P1_IDLE;
                delay_cnt_p1 <= 0;
            end
            FSM_P1_NA1: begin
                if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_ATTACK_STARTUP_MANUAL : DELAY_TICKS_FOR_ATTACK_STARTUP_CLOCK)-1) begin
                    delay_cnt_p1 <= delay_cnt_p1 + 1;
                    fsm_state_p1 <= FSM_P1_NA1;
                end else begin
                    delay_cnt_p1 <= 0;
                    fsm_state_p1 <= FSM_P1_NA2;
                end
            end
            FSM_P1_NA2: begin
                if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_ATTACK_ACTIVE_MANUAL : DELAY_TICKS_FOR_ATTACK_ACTIVE_CLOCK) - 1) begin
                    delay_cnt_p1 <= delay_cnt_p1 + 1;
                    fsm_state_p1 <= FSM_P1_NA2;
                end else begin
                    delay_cnt_p1 <= 0;
                    fsm_state_p1 <= FSM_P1_NA3;
                end
            end
            FSM_P1_NA3: begin
                if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_ATTACK_RECOVERY_MANUAL : DELAY_TICKS_FOR_ATTACK_RECOVERY_CLOCK) - 1) begin
                    delay_cnt_p1 <= delay_cnt_p1 + 1;
                    fsm_state_p1 <= FSM_P1_NA3;
                end else begin
                    delay_cnt_p1 <= 0;
                    fsm_state_p1 <= FSM_P1_IDLE;
                end
            end
            FSM_P1_DA1: begin
                if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_DIR_ATTACK_STARTUP_MANUAL : DELAY_TICKS_FOR_DIR_ATTACK_STARTUP_CLOCK) - 1) begin
                    delay_cnt_p1 <= delay_cnt_p1 + 1;
                    fsm_state_p1 <= FSM_P1_DA1;
                end else begin
                    delay_cnt_p1 <= 0;
                    fsm_state_p1 <= FSM_P1_DA2;
                end
            end
            FSM_P1_DA2: begin
                if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_DIR_ATTACK_ACTIVE_MANUAL : DELAY_TICKS_FOR_DIR_ATTACK_ACTIVE_CLOCK) - 1) begin
                    delay_cnt_p1 <= delay_cnt_p1 + 1;
                    fsm_state_p1 <= FSM_P1_DA2;
                end else begin
                    delay_cnt_p1 <= 0;
                    fsm_state_p1 <= FSM_P1_DA3;
                end
            end
            FSM_P1_DA3: begin
                if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_DIR_ATTACK_RECOVERY_MANUAL : DELAY_TICKS_FOR_DIR_ATTACK_RECOVERY_CLOCK) - 1) begin
                    delay_cnt_p1 <= delay_cnt_p1 + 1;
                    fsm_state_p1 <= FSM_P1_DA3;
                end else begin
                    delay_cnt_p1 <= 0;
                    fsm_state_p1 <= FSM_P1_IDLE;
                end
            end
                FSM_P1_HIT: begin
                    if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_HIT_MANUAL : DELAY_TICKS_FOR_HIT_CLOCK) - 1) begin
                        delay_cnt_p1 <= delay_cnt_p1 + 1;
                        fsm_state_p1 <= FSM_P1_HIT;
                    end else begin
                        delay_cnt_p1 <= 0;
                        fsm_state_p1 <= FSM_P1_IDLE;
                    end
                end
                FSM_P1_BLOCK: begin
                    if (delay_cnt_p1 < (single_step_mode ? DELAY_TICKS_FOR_BLOCK_MANUAL : DELAY_TICKS_FOR_BLOCK_CLOCK) - 1) begin
                        delay_cnt_p1 <= delay_cnt_p1 + 1;
                        fsm_state_p1 <= FSM_P1_BLOCK;
                    end else begin
                        delay_cnt_p1 <= 0;
                        fsm_state_p1 <= FSM_P1_IDLE;
                    end
                end
            default: begin
                fsm_state_p1 <= FSM_P1_IDLE;
                delay_cnt_p1 <= 0;
            end
        endcase
    end
     end
end

reg [3:0]  fsm_state_p2;
reg [24:0] delay_cnt_p2;
initial begin fsm_state_p2 = FSM_P2_IDLE; delay_cnt_p2 = 0; end

always @(posedge clk) begin
    if (reset_round) begin
        fsm_state_p2 <= FSM_P2_IDLE;
        delay_cnt_p2 <= 0;
    end else if (game_logic_clk_en) begin

         if (collision_p1_hits_p2_blocked) begin
            fsm_state_p2 <= FSM_P2_BLOCK;
            delay_cnt_p2 <= 0;

         end else if (collision_p1_hits_p2_hurtful && !collision_p1_hits_p2_blocked) begin
            fsm_state_p2 <= FSM_P2_HIT;
            delay_cnt_p2 <= 0;

         end else begin

        case (fsm_state_p2)
            FSM_P2_IDLE: begin
                fsm_state_p2 <= s_sync_p2 ? ((r_sync_p2|l_sync_p2) ? FSM_P2_DA1 : FSM_P2_NA1): FSM_P2_IDLE;
                delay_cnt_p2 <= 0;
            end
            FSM_P2_NA1: begin
                if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_ATTACK_STARTUP_MANUAL : DELAY_TICKS_FOR_ATTACK_STARTUP_CLOCK)-1) begin
                    delay_cnt_p2 <= delay_cnt_p2 + 1;
                    fsm_state_p2 <= FSM_P2_NA1;
                end else begin
                    delay_cnt_p2 <= 0;
                    fsm_state_p2 <= FSM_P2_NA2;
                end
            end
            FSM_P2_NA2: begin
                if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_ATTACK_ACTIVE_MANUAL : DELAY_TICKS_FOR_ATTACK_ACTIVE_CLOCK) - 1) begin
                    delay_cnt_p2 <= delay_cnt_p2 + 1;
                    fsm_state_p2 <= FSM_P2_NA2;
                end else begin
                    delay_cnt_p2 <= 0;
                    fsm_state_p2 <= FSM_P2_NA3;
                end
            end
            FSM_P2_NA3: begin
                if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_ATTACK_RECOVERY_MANUAL : DELAY_TICKS_FOR_ATTACK_RECOVERY_CLOCK) - 1) begin
                    delay_cnt_p2 <= delay_cnt_p2 + 1;
                    fsm_state_p2 <= FSM_P2_NA3;
                end else begin
                    delay_cnt_p2 <= 0;
                    fsm_state_p2 <= FSM_P2_IDLE;
                end
            end
            FSM_P2_DA1: begin
                if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_DIR_ATTACK_STARTUP_MANUAL : DELAY_TICKS_FOR_DIR_ATTACK_STARTUP_CLOCK) - 1) begin
                    delay_cnt_p2 <= delay_cnt_p2 + 1;
                    fsm_state_p2 <= FSM_P2_DA1;
                end else begin
                    delay_cnt_p2 <= 0;
                    fsm_state_p2 <= FSM_P2_DA2;
                end
            end
            FSM_P2_DA2: begin
                if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_DIR_ATTACK_ACTIVE_MANUAL : DELAY_TICKS_FOR_DIR_ATTACK_ACTIVE_CLOCK) - 1) begin
                    delay_cnt_p2 <= delay_cnt_p2 + 1;
                    fsm_state_p2 <= FSM_P2_DA2;
                end else begin
                    delay_cnt_p2 <= 0;
                    fsm_state_p2 <= FSM_P2_DA3;
                end
            end
            FSM_P2_DA3: begin
                if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_DIR_ATTACK_RECOVERY_MANUAL : DELAY_TICKS_FOR_DIR_ATTACK_RECOVERY_CLOCK) - 1) begin
                    delay_cnt_p2 <= delay_cnt_p2 + 1;
                    fsm_state_p2 <= FSM_P2_DA3;
                end else begin
                    delay_cnt_p2 <= 0;
                    fsm_state_p2 <= FSM_P2_IDLE;
                end
            end
                FSM_P2_HIT: begin
                    if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_HIT_MANUAL : DELAY_TICKS_FOR_HIT_CLOCK) - 1) begin
                        delay_cnt_p2 <= delay_cnt_p2 + 1;
                        fsm_state_p2 <= FSM_P2_HIT;
                    end else begin
                        delay_cnt_p2 <= 0;
                        fsm_state_p2 <= FSM_P2_IDLE;
                    end
                end
                FSM_P2_BLOCK: begin
                    if (delay_cnt_p2 < (single_step_mode ? DELAY_TICKS_FOR_BLOCK_MANUAL : DELAY_TICKS_FOR_BLOCK_CLOCK) - 1) begin
                        delay_cnt_p2 <= delay_cnt_p2 + 1;
                        fsm_state_p2 <= FSM_P2_BLOCK;
                    end else begin
                        delay_cnt_p2 <= 0;
                        fsm_state_p2 <= FSM_P2_IDLE;
                    end
                end
            default: begin
                fsm_state_p2 <= FSM_P2_IDLE;
                delay_cnt_p2 <= 0;
            end
        endcase
          end
    end
end

reg [9:0] current_image_width_p1;
reg [9:0] current_image_height_p1;
reg [9:0] current_starty_p1;

always @(*) begin
    case (fsm_state_p1)
        FSM_P1_IDLE: begin current_image_width_p1 = IMAGE_WIDTH_S0; current_image_height_p1 = IMAGE_HEIGHT_S0; current_starty_p1 = start_y0; end
        FSM_P1_NA1:  begin current_image_width_p1 = IMAGE_WIDTH_S1; current_image_height_p1 = IMAGE_HEIGHT_S1; current_starty_p1 = start_y1; end
        FSM_P1_NA2:  begin current_image_width_p1 = IMAGE_WIDTH_S2; current_image_height_p1 = IMAGE_HEIGHT_S2; current_starty_p1 = start_y2; end
        FSM_P1_NA3:  begin current_image_width_p1 = IMAGE_WIDTH_S2; current_image_height_p1 = IMAGE_HEIGHT_S2; current_starty_p1 = start_y2; end
        FSM_P1_DA1:  begin current_image_width_p1 = IMAGE_WIDTH_S5; current_image_height_p1 = IMAGE_HEIGHT_S5; current_starty_p1 = start_y5; end
        FSM_P1_DA2:  begin current_image_width_p1 = IMAGE_WIDTH_S6; current_image_height_p1 = IMAGE_HEIGHT_S6; current_starty_p1 = start_y6; end
        FSM_P1_DA3:  begin current_image_width_p1 = IMAGE_WIDTH_S6; current_image_height_p1 = IMAGE_HEIGHT_S6; current_starty_p1 = start_y6; end
          FSM_P1_BLOCK:  begin current_image_width_p1 = IMAGE_WIDTH_S7; current_image_height_p1 = IMAGE_HEIGHT_S7; current_starty_p1 = start_y7; end
        FSM_P1_HIT:  begin current_image_width_p1 = IMAGE_WIDTH_S8; current_image_height_p1 = IMAGE_HEIGHT_S8; current_starty_p1 = start_y8; end
        default:    begin current_image_width_p1 = IMAGE_WIDTH_S0; current_image_height_p1 = IMAGE_HEIGHT_S0; current_starty_p1 = start_y0; end
    endcase
end

reg [9:0] current_image_width_p2;
reg [9:0] current_image_height_p2;
reg [9:0] current_starty_p2;

always @(*) begin
    case (fsm_state_p2)
        FSM_P2_IDLE: begin current_image_width_p2 = IMAGE_WIDTH_S0; current_image_height_p2 = IMAGE_HEIGHT_S0; current_starty_p2 = start_y0; end
        FSM_P2_NA1:  begin current_image_width_p2 = IMAGE_WIDTH_S1; current_image_height_p2 = IMAGE_HEIGHT_S1; current_starty_p2 = start_y1; end
        FSM_P2_NA2:  begin current_image_width_p2 = IMAGE_WIDTH_S2; current_image_height_p2 = IMAGE_HEIGHT_S2; current_starty_p2 = start_y2; end
        FSM_P2_NA3:  begin current_image_width_p2 = IMAGE_WIDTH_S2; current_image_height_p2 = IMAGE_HEIGHT_S2; current_starty_p2 = start_y2; end
        FSM_P2_DA1:  begin current_image_width_p2 = IMAGE_WIDTH_S5; current_image_height_p2 = IMAGE_HEIGHT_S5; current_starty_p2 = start_y5; end
        FSM_P2_DA2:  begin current_image_width_p2 = IMAGE_WIDTH_S6; current_image_height_p2 = IMAGE_HEIGHT_S6; current_starty_p2 = start_y6; end
        FSM_P2_DA3:  begin current_image_width_p2 = IMAGE_WIDTH_S6; current_image_height_p2 = IMAGE_HEIGHT_S6; current_starty_p2 = start_y6; end
        FSM_P2_BLOCK:  begin current_image_width_p2 = IMAGE_WIDTH_S7; current_image_height_p2 = IMAGE_HEIGHT_S7; current_starty_p2 = start_y7; end
        FSM_P2_HIT:  begin current_image_width_p2 = IMAGE_WIDTH_S8; current_image_height_p2 = IMAGE_HEIGHT_S8; current_starty_p2 = start_y8; end
        default:    begin current_image_width_p2 = IMAGE_WIDTH_S0; current_image_height_p2 = IMAGE_HEIGHT_S0; current_starty_p2 = start_y0; end
    endcase
end

// Player 1 is left-anchored; player 2 is right-anchored as sprite widths change.
reg [9:0] sprite_x1 = start_x_P1_initial;
reg [9:0] right_anchor_p2 = start_x_P2_initial + IMAGE_WIDTH_S0;
wire [9:0] sprite_x_p2 = right_anchor_p2 - current_image_width_p2;
wire move_tick_p1 = single_step_mode || (move_counter_p1 >= MOVE_SPEED_DIVIDER-1);
wire move_tick_p2 = single_step_mode || (move_counter_p2 >= MOVE_SPEED_DIVIDER-1);
wire p1_in = move_tick_p1 && !s_sync_p1 && fsm_state_p1 == FSM_P1_IDLE && r_sync_p1;
wire p2_in = move_tick_p2 && !s_sync_p2 && fsm_state_p2 == FSM_P2_IDLE && l_sync_p2 && !r_sync_p2;
wire p1_can_in = p1_in && (sprite_x1 + current_image_width_p1 + P1_MOVE_RIGHT_AMOUNT <= sprite_x_p2);
wire p2_can_in = p2_in && (sprite_x1 + current_image_width_p1 + P2_MOVE_LEFT_AMOUNT + (p1_can_in ? P1_MOVE_RIGHT_AMOUNT : 0) <= sprite_x_p2);
always @(posedge clk) begin
    if (reset_round) begin
        sprite_x1 <= start_x_P1_initial;
        right_anchor_p2 <= start_x_P2_initial + IMAGE_WIDTH_S0;
        move_counter_p1 <= 0;
        move_counter_p2 <= 0;
    end else if (game_logic_clk_en) begin
        move_counter_p1 <= move_tick_p1 ? 0 : move_counter_p1 + 1'b1;
        move_counter_p2 <= move_tick_p2 ? 0 : move_counter_p2 + 1'b1;
        if (move_tick_p1 && !s_sync_p1 && fsm_state_p1 == FSM_P1_IDLE) begin
            if (p1_can_in) sprite_x1 <= sprite_x1 + P1_MOVE_RIGHT_AMOUNT;
            else if (!r_sync_p1 && l_sync_p1)
                sprite_x1 <= (sprite_x1 >= P1_MOVE_LEFT_AMOUNT) ? sprite_x1 - P1_MOVE_LEFT_AMOUNT : 0;
        end
        if (move_tick_p2 && !s_sync_p2 && fsm_state_p2 == FSM_P2_IDLE) begin
            if (r_sync_p2)
                right_anchor_p2 <= (right_anchor_p2 + P2_MOVE_RIGHT_AMOUNT <= SCREEN_W) ? right_anchor_p2 + P2_MOVE_RIGHT_AMOUNT : SCREEN_W;
            else if (p2_can_in) right_anchor_p2 <= right_anchor_p2 - P2_MOVE_LEFT_AMOUNT;
        end
    end
end

// FSM state to sprite ROM selection.
reg [4:0] selected_rom_state_p1;
always @(*) begin
    case(fsm_state_p1)
        FSM_P1_IDLE: selected_rom_state_p1 = FRAME_IDLE;
        FSM_P1_NA1:  selected_rom_state_p1 = FRAME_ATTACK_STARTUP_1;
        FSM_P1_NA2:  selected_rom_state_p1 = FRAME_ATTACK_ACTIVE_1;
        FSM_P1_NA3:  selected_rom_state_p1 = FRAME_ATTACK_RECOVERY_1;
        FSM_P1_DA1:  selected_rom_state_p1 = FRAME_DIR_ATTACK_STARTUP_1;
        FSM_P1_DA2:  selected_rom_state_p1 = FRAME_DIR_ATTACK_ACTIVE_1;
        FSM_P1_DA3:  selected_rom_state_p1 = FRAME_DIR_ATTACK_RECOVERY_1;
          FSM_P1_HIT:  selected_rom_state_p1 = FRAME_GET_HIT_1;
          FSM_P1_BLOCK:  selected_rom_state_p1 = FRAME_BLOCK_1;
        default:     selected_rom_state_p1 = FRAME_IDLE;
    endcase
end

reg [4:0] selected_rom_state_p2;
always @(*) begin
    case(fsm_state_p2)
        FSM_P2_IDLE: selected_rom_state_p2 = FRAME_IDLE_P2;
        FSM_P2_NA1:  selected_rom_state_p2 = FRAME_ATTACK_STARTUP_2;
        FSM_P2_NA2:  selected_rom_state_p2 = FRAME_ATTACK_ACTIVE_2;
        FSM_P2_NA3:  selected_rom_state_p2 = FRAME_ATTACK_RECOVERY_2;
        FSM_P2_DA1:  selected_rom_state_p2 = FRAME_DIR_ATTACK_STARTUP_2;
        FSM_P2_DA2:  selected_rom_state_p2 = FRAME_DIR_ATTACK_ACTIVE_2;
        FSM_P2_DA3:  selected_rom_state_p2 = FRAME_DIR_ATTACK_RECOVERY_2;
          FSM_P2_HIT:  selected_rom_state_p2 = FRAME_GET_HIT_2;
          FSM_P2_BLOCK:  selected_rom_state_p2 = FRAME_BLOCK_2;
        default:     selected_rom_state_p2 = FRAME_IDLE_P2;
    endcase
end

wire [15:0] pixel_address_p1_to_rom;
wire [2:0]  pixel_data_from_rom_p1;
image_memory rom_p1 (
    .clock   (clk),
    .state   (selected_rom_state_p1),
    .address (pixel_address_p1_to_rom),
    .q       (pixel_data_from_rom_p1)
);

wire [15:0] pixel_address_p2_to_rom;
wire [2:0]  pixel_data_from_rom_p2;
image_memory rom_p2 (
    .clock   (clk),
    .state   (selected_rom_state_p2),
    .address (pixel_address_p2_to_rom),
    .q       (pixel_data_from_rom_p2)
);

reg [9:0] h_r, v_r;

reg [9:0] sx1_r, cw1_r, ch1_r, cy1_r;
reg [3:0] fsm_state_p1_r;

reg [9:0] sx2_r, cw2_r, ch2_r, cy2_r;
reg [3:0] fsm_state_p2_r;

always @(posedge clk) begin
    h_r  <= h_count; v_r  <= v_count;

    sx1_r <= sprite_x1; cw1_r <= current_image_width_p1; ch1_r <= current_image_height_p1; cy1_r <= current_starty_p1;
    fsm_state_p1_r <= fsm_state_p1;

    sx2_r <= sprite_x_p2; cw2_r <= current_image_width_p2; ch2_r <= current_image_height_p2; cy2_r <= current_starty_p2;
    fsm_state_p2_r <= fsm_state_p2;

end
assign pixel_address_p1_to_rom = (h_count >= sprite_x1 && h_count < sprite_x1+current_image_width_p1 && v_count >= current_starty_p1 && v_count < current_starty_p1+current_image_height_p1) ? (v_count-current_starty_p1)*current_image_width_p1+(h_count-sprite_x1) : 16'hffff;
assign pixel_address_p2_to_rom = (h_count >= sprite_x_p2 && h_count < sprite_x_p2+current_image_width_p2 && v_count >= current_starty_p2 && v_count < current_starty_p2+current_image_height_p2) ? (v_count-current_starty_p2)*current_image_width_p2+(h_count-sprite_x_p2) : 16'hffff;

// Debug overlays use the same registered geometry as the sprites.
wire left_edge1   = (h_r == sx1_r);
wire right_edge1  = (h_r == sx1_r + cw1_r - 1);
wire top_edge1    = (v_r == cy1_r);
wire bottom_edge1 = (v_r == cy1_r + ch1_r - 1);
wire in_horiz1    = (h_r >= sx1_r) && (h_r < sx1_r + cw1_r);
wire in_vert1     = (v_r >= cy1_r) && (v_r < cy1_r + ch1_r);
wire box1_sync    = hurt_box_en && ( (left_edge1  && in_vert1)  || (right_edge1 && in_vert1)  || (top_edge1   && in_horiz1) || (bottom_edge1&& in_horiz1) );

localparam BOX2_W_P1NA2 = 50, BOX2_H_P1NA2 = 30;
wire [9:0] bx2_p1na2_x = sx1_r + cw1_r - BOX2_W_P1NA2;
wire [9:0] by2_p1na2_y = cy1_r + ch1_r - BOX2_H_P1NA2;
wire be2_p1na2_left   = (h_r == bx2_p1na2_x);
wire be2_p1na2_right  = (h_r == bx2_p1na2_x + BOX2_W_P1NA2 - 1);
wire be2_p1na2_top    = (v_r == by2_p1na2_y);
wire be2_p1na2_bottom = (v_r == by2_p1na2_y + BOX2_H_P1NA2 - 1);
wire be2_p1na2_horiz  = (h_r >= bx2_p1na2_x) && (h_r < bx2_p1na2_x + BOX2_W_P1NA2);
wire be2_p1na2_vert   = (v_r >= by2_p1na2_y) && (v_r < by2_p1na2_y + BOX2_H_P1NA2);
wire box2_sync_p1na2  = hit_box_en && (fsm_state_p1_r == FSM_P1_NA2) && ((be2_p1na2_left &&be2_p1na2_vert) || (be2_p1na2_right &&be2_p1na2_vert) || (be2_p1na2_top  &&be2_p1na2_horiz)|| (be2_p1na2_bottom&&be2_p1na2_horiz));

localparam BOX3_W_P1DA2 = 96, BOX3_H_P1DA2 = 102;
wire [9:0] bx3_p1da2_x = sx1_r + cw1_r - BOX3_W_P1DA2;
wire [9:0] by3_p1da2_y = cy1_r + ch1_r - BOX3_H_P1DA2;
wire be3_p1da2_left   = (h_r == bx3_p1da2_x);
wire be3_p1da2_right  = (h_r == bx3_p1da2_x + BOX3_W_P1DA2 - 1);
wire be3_p1da2_top    = (v_r == by3_p1da2_y);
wire be3_p1da2_bottom = (v_r == by3_p1da2_y + BOX3_H_P1DA2 - 1);
wire be3_p1da2_horiz  = (h_r >= bx3_p1da2_x) && (h_r < bx3_p1da2_x + BOX3_W_P1DA2);
wire be3_p1da2_vert   = (v_r >= by3_p1da2_y) && (v_r < by3_p1da2_y + BOX3_H_P1DA2);
wire box3_sync_p1da2  = hit_box_en && (fsm_state_p1_r == FSM_P1_DA2) && ((be3_p1da2_left &&be3_p1da2_vert) || (be3_p1da2_right &&be3_p1da2_vert) || (be3_p1da2_top  &&be3_p1da2_horiz)|| (be3_p1da2_bottom&&be3_p1da2_horiz));

wire left_edge2   = (h_r == sx2_r);
wire right_edge2  = (h_r == sx2_r + cw2_r - 1);
wire top_edge2    = (v_r == cy2_r);
wire bottom_edge2 = (v_r == cy2_r + ch2_r - 1);
wire in_horiz2    = (h_r >= sx2_r) && (h_r < sx2_r + cw2_r);
wire in_vert2     = (v_r >= cy2_r) && (v_r < cy2_r + ch2_r);
wire box_p2_hurt_sync = hurt_box_en && ((left_edge2  && in_vert2)  || (right_edge2 && in_vert2)  || (top_edge2   && in_horiz2) || (bottom_edge2&& in_horiz2) );

localparam BOX2_W_P2NA2 = BOX2_W_P1NA2, BOX2_H_P2NA2 = BOX2_H_P1NA2;
wire [9:0] bx2_p2na2_x = sx2_r;
wire [9:0] by2_p2na2_y = cy2_r + ch2_r - BOX2_H_P2NA2;
wire be2_p2na2_left   = (h_r == bx2_p2na2_x);
wire be2_p2na2_right  = (h_r == bx2_p2na2_x + BOX2_W_P2NA2 - 1);
wire be2_p2na2_top    = (v_r == by2_p2na2_y);
wire be2_p2na2_bottom = (v_r == by2_p2na2_y + BOX2_H_P2NA2 - 1);
wire be2_p2na2_horiz  = (h_r >= bx2_p2na2_x) && (h_r < bx2_p2na2_x + BOX2_W_P2NA2);
wire be2_p2na2_vert   = (v_r >= by2_p2na2_y) && (v_r < by2_p2na2_y + BOX2_H_P2NA2);
wire box2_sync_p2na2  = hit_box_en && (fsm_state_p2_r == FSM_P2_NA2) &&
                         ((be2_p2na2_left &&be2_p2na2_vert) || (be2_p2na2_right &&be2_p2na2_vert) ||
                          (be2_p2na2_top  &&be2_p2na2_horiz)|| (be2_p2na2_bottom&&be2_p2na2_horiz));

localparam BOX3_W_P2DA2 = BOX3_W_P1DA2, BOX3_H_P2DA2 = BOX3_H_P1DA2;
wire [9:0] bx3_p2da2_x = sx2_r;
wire [9:0] by3_p2da2_y = cy2_r + ch2_r - BOX3_H_P2DA2;
wire be3_p2da2_left   = (h_r == bx3_p2da2_x);
wire be3_p2da2_right  = (h_r == bx3_p2da2_x + BOX3_W_P2DA2 - 1);
wire be3_p2da2_top    = (v_r == by3_p2da2_y);
wire be3_p2da2_bottom = (v_r == by3_p2da2_y + BOX3_H_P2DA2 - 1);
wire be3_p2da2_horiz  = (h_r >= bx3_p2da2_x) && (h_r < bx3_p2da2_x + BOX3_W_P2DA2);
wire be3_p2da2_vert   = (v_r >= by3_p2da2_y) && (v_r < by3_p2da2_y + BOX3_H_P2DA2);
wire box3_sync_p2da2  = hit_box_en && (fsm_state_p2_r == FSM_P2_DA2) &&
                         ((be3_p2da2_left &&be3_p2da2_vert) || (be3_p2da2_right &&be3_p2da2_vert) ||
                          (be3_p2da2_top  &&be3_p2da2_horiz)|| (be3_p2da2_bottom&&be3_p2da2_horiz));

wire is_p1_sprite_pixel_check = (h_r >= sx1_r && h_r < sx1_r + cw1_r && v_r >= cy1_r && v_r < cy1_r + ch1_r);
wire is_p2_sprite_pixel_check = (h_r >= sx2_r && h_r < sx2_r + cw2_r && v_r >= cy2_r && v_r < cy2_r + ch2_r);

// Half-open rectangles overlap only when their shared area is positive.
function overlaps;
    input [10:0] ax, ay, aw, ah, bx, by, bw, bh;
    begin overlaps = (ax < bx+bw) && (bx < ax+aw) && (ay < by+bh) && (by < ay+ah); end
endfunction
wire p1_normal = fsm_state_p1 == FSM_P1_NA2;
wire p2_normal = fsm_state_p2 == FSM_P2_NA2;
wire p1_active = p1_normal || fsm_state_p1 == FSM_P1_DA2;
wire p2_active = p2_normal || fsm_state_p2 == FSM_P2_DA2;
wire [10:0] p1_hit_w = p1_normal ? BOX2_W_P1NA2 : BOX3_W_P1DA2;
wire [10:0] p1_hit_h = p1_normal ? BOX2_H_P1NA2 : BOX3_H_P1DA2;
wire [10:0] p2_hit_w = p2_normal ? BOX2_W_P2NA2 : BOX3_W_P2DA2;
wire [10:0] p2_hit_h = p2_normal ? BOX2_H_P2NA2 : BOX3_H_P2DA2;
reg p1_attack_used = 0, p2_attack_used = 0;
wire collision_p1_hits_p2 = p1_active && !p1_attack_used && overlaps(sprite_x1+current_image_width_p1-p1_hit_w, current_starty_p1+current_image_height_p1-p1_hit_h, p1_hit_w, p1_hit_h, sprite_x_p2, current_starty_p2, current_image_width_p2, current_image_height_p2);
wire collision_p2_hits_p1 = p2_active && !p2_attack_used && overlaps(sprite_x_p2, current_starty_p2+current_image_height_p2-p2_hit_h, p2_hit_w, p2_hit_h, sprite_x1, current_starty_p1, current_image_width_p1, current_image_height_p1);
wire collision_p2_hits_p1_blocked = collision_p2_hits_p1 && fsm_state_p1 == FSM_P1_IDLE && l_sync_p1 && hud_frame_sel_1s > 4;
wire collision_p2_hits_p1_hurtful = collision_p2_hits_p1 && !collision_p2_hits_p1_blocked;
wire collision_p1_hits_p2_blocked = collision_p1_hits_p2 && fsm_state_p2 == FSM_P2_IDLE && r_sync_p2 && hud_frame_sel_2s > 4;
wire collision_p1_hits_p2_hurtful = collision_p1_hits_p2 && !collision_p1_hits_p2_blocked;

localparam HEART_0  = 3'd0, HEART_1  = 3'd1, HEART_2  = 3'd2, HEART_3  = 3'd3;
localparam SHIELD_0  = 3'd4, SHIELD_1 = 3'd5, SHIELD_2 = 3'd6, SHIELD_3 = 3'd7;
localparam W_1 = 52, W_2 = 124, W_3 = 196, H = 44;

localparam X_P1_HEART_BASE  =  10;
localparam Y_P1_HEART       =   5;
localparam P1_HEART_SPACING =   4;

localparam X_P1_SHIELD_BASE =  10;
localparam Y_P1_SHIELD      =  60;
localparam P1_SHIELD_SPACING=   4;

localparam X_P2_HEART_BASE  = 400;
localparam Y_P2_HEART       =   5;
localparam P2_HEART_SPACING =   4;

localparam X_P2_SHIELD_BASE = 400;
localparam Y_P2_SHIELD      =  60;
localparam P2_SHIELD_SPACING=   4;

reg [2:0] hud_frame_sel_1h = HEART_3;
reg [2:0] hud_frame_sel_1s = SHIELD_3;
reg [2:0] hud_frame_sel_2h = HEART_3;
reg [2:0] hud_frame_sel_2s = SHIELD_3;

reg [9:0] cur_w_1h, hud_x_1h, hud_y_1h;  reg [15:0] hud_addr_1h;
reg [9:0] cur_w_1s, hud_x_1s, hud_y_1s;  reg [15:0] hud_addr_1s;
reg [9:0] cur_w_2h, hud_x_2h, hud_y_2h;  reg [15:0] hud_addr_2h;
reg [9:0] cur_w_2s, hud_x_2s, hud_y_2s;  reg [15:0] hud_addr_2s;

wire [2:0] hud_pix_1h, hud_pix_1s, hud_pix_2h, hud_pix_2s;

image_memory_heart_and_shield rom_1h(.clk(clk), .image_select(hud_frame_sel_1h), .address(hud_addr_1h), .q(hud_pix_1h));
image_memory_heart_and_shield rom_1s(.clk(clk), .image_select(hud_frame_sel_1s), .address(hud_addr_1s), .q(hud_pix_1s));
image_memory_heart_and_shield rom_2h(.clk(clk), .image_select(hud_frame_sel_2h), .address(hud_addr_2h), .q(hud_pix_2h));
image_memory_heart_and_shield rom_2s(.clk(clk), .image_select(hud_frame_sel_2s), .address(hud_addr_2s), .q(hud_pix_2s));

always @(*) begin

  case(hud_frame_sel_1h)
    HEART_1: cur_w_1h = W_1;
    HEART_2: cur_w_1h = W_2;
    HEART_3: cur_w_1h = W_3;
    default: cur_w_1h = W_1;
  endcase
  hud_x_1h = X_P1_HEART_BASE;
  hud_y_1h = Y_P1_HEART;
  if (h_count>=hud_x_1h && h_count<hud_x_1h+cur_w_1h &&
      v_count>=hud_y_1h && v_count<hud_y_1h+H)
    hud_addr_1h = (v_count - hud_y_1h)*cur_w_1h + (h_count - hud_x_1h);
  else hud_addr_1h = 16'hFFFF;

  case(hud_frame_sel_1s)
    SHIELD_1: cur_w_1s = W_1;
    SHIELD_2: cur_w_1s = W_2;
    SHIELD_3: cur_w_1s = W_3;
    default: cur_w_1s = W_1;
  endcase
  hud_x_1s = X_P1_SHIELD_BASE;
  hud_y_1s = Y_P1_SHIELD;
  if (h_count>=hud_x_1s && h_count<hud_x_1s+cur_w_1s &&
      v_count>=hud_y_1s && v_count<hud_y_1s+H)
    hud_addr_1s = (v_count - hud_y_1s)*cur_w_1s + (h_count - hud_x_1s);
  else hud_addr_1s = 16'hFFFF;

  case(hud_frame_sel_2h)
    HEART_1: cur_w_2h = W_1;
    HEART_2: cur_w_2h = W_2;
    HEART_3: cur_w_2h = W_3;
    default: cur_w_2h = W_1;
  endcase
  hud_x_2h = X_P2_HEART_BASE;
  hud_y_2h = Y_P2_HEART;
  if (h_count>=hud_x_2h && h_count<hud_x_2h+cur_w_2h &&
      v_count>=hud_y_2h && v_count<hud_y_2h+H)
    hud_addr_2h = (v_count - hud_y_2h)*cur_w_2h + (h_count - hud_x_2h);
  else hud_addr_2h = 16'hFFFF;

  case(hud_frame_sel_2s)
    SHIELD_1: cur_w_2s = W_1;
    SHIELD_2: cur_w_2s = W_2;
    SHIELD_3: cur_w_2s = W_3;
    default: cur_w_2s = W_1;
  endcase
  hud_x_2s = X_P2_SHIELD_BASE;
  hud_y_2s = Y_P2_SHIELD;
  if (h_count>=hud_x_2s && h_count<hud_x_2s+cur_w_2s &&
      v_count>=hud_y_2s && v_count<hud_y_2s+H)
    hud_addr_2s = (v_count - hud_y_2s)*cur_w_2s + (h_count - hud_x_2s);
  else hud_addr_2s = 16'hFFFF;
end

// A single active attack can consume at most one heart or shield.
always @(posedge clk) begin
    if (reset_round) begin
        hud_frame_sel_1h <= HEART_3; hud_frame_sel_2h <= HEART_3;
        hud_frame_sel_1s <= SHIELD_3; hud_frame_sel_2s <= SHIELD_3;
        p1_attack_used <= 0; p2_attack_used <= 0;
    end else if (game_logic_clk_en) begin
        if (!p1_active) p1_attack_used <= 0;
        else if (collision_p1_hits_p2) p1_attack_used <= 1;
        if (!p2_active) p2_attack_used <= 0;
        else if (collision_p2_hits_p1) p2_attack_used <= 1;
        if (collision_p2_hits_p1_blocked) hud_frame_sel_1s <= hud_frame_sel_1s - 1'b1;
        else if (collision_p2_hits_p1_hurtful && hud_frame_sel_1h != HEART_0) hud_frame_sel_1h <= hud_frame_sel_1h - 1'b1;
        if (collision_p1_hits_p2_blocked) hud_frame_sel_2s <= hud_frame_sel_2s - 1'b1;
        else if (collision_p1_hits_p2_hurtful && hud_frame_sel_2h != HEART_0) hud_frame_sel_2h <= hud_frame_sel_2h - 1'b1;
    end
end

assign player_1_health = hud_frame_sel_1h;
assign player_2_health = hud_frame_sel_2h;
wire player_1_won = (hud_frame_sel_2h == HEART_0);
wire player_2_won = (hud_frame_sel_1h == HEART_0);
assign p1_has_won = player_1_won;
assign p2_has_won = player_2_won && !player_1_won;

wire all_alive = (~player_2_won) && (~player_1_won);

localparam WIN_IMG_W = 400;
localparam WIN_IMG_H = 140;

localparam WIN_IMG_X = 120;
localparam WIN_IMG_Y = 110;

reg  [15:0] win_pixel_address;
wire [2:0]  win_pixel_data;
reg         win_region;

always @(*) begin
  if (h_count >= WIN_IMG_X && h_count < WIN_IMG_X + WIN_IMG_W &&
      v_count >= WIN_IMG_Y && v_count < WIN_IMG_Y + WIN_IMG_H) begin
    win_region = 1'b1;
    win_pixel_address =
       (v_count - WIN_IMG_Y) * WIN_IMG_W
     + (h_count - WIN_IMG_X);
  end else begin
    win_region = 1'b0;
    win_pixel_address = 16'hFFFF;
  end
end

wire [3:0] win_sel = player_1_won ? 4'd11
                     : player_2_won ? 4'd12
                     : 4'd0;

image_memory_menu win_rom (
    .clk          (clk),
    .image_select (win_sel),
    .address      (win_pixel_address),
    .q            (win_pixel_data)
);

reg hud_valid_1h, hud_valid_1s, hud_valid_2h, hud_valid_2s;
always @(posedge clk) begin
    hud_valid_1h <= hud_addr_1h != 16'hFFFF;
    hud_valid_1s <= hud_addr_1s != 16'hFFFF;
    hud_valid_2h <= hud_addr_2h != 16'hFFFF;
    hud_valid_2s <= hud_addr_2s != 16'hFFFF;
end
initial game_ended = 0;
reg       win_region_r;
always @(posedge clk) begin

  win_region_r     <= win_region;
  game_ended <= reset_round ? 1'b0 : ~all_alive;
end

always @(posedge clk) begin
    if (game_ended && !play_enable && !reset_round && win_region_r) begin

        o_red   <= {win_pixel_data[0], {7{win_pixel_data[0]}}};
        o_green <= {win_pixel_data[1], {7{win_pixel_data[1]}}};
        o_blue  <= {win_pixel_data[2], {7{win_pixel_data[2]}}};
    end

    else if      (box3_sync_p1da2)       {o_red,o_green,o_blue} <= {8'hFF,8'h00,8'h00};
    else if (box3_sync_p2da2)       {o_red,o_green,o_blue} <= {8'hE0,8'h00,8'h00};
    else if (box2_sync_p1na2)       {o_red,o_green,o_blue} <= {8'hFF,8'h00,8'h00};
    else if (box2_sync_p2na2)       {o_red,o_green,o_blue} <= {8'hE0,8'h00,8'h00};
    else if (box1_sync)             {o_red,o_green,o_blue} <= {8'h80,8'h80,8'h80};
    else if (box_p2_hurt_sync)      {o_red,o_green,o_blue} <= {8'h70,8'h70,8'h70};

    else if (is_p1_sprite_pixel_check && pixel_data_from_rom_p1 != 3'd7) begin
        o_red   <= {pixel_data_from_rom_p1[0],{7{pixel_data_from_rom_p1[0]}}};
        o_green <= {pixel_data_from_rom_p1[1],{7{pixel_data_from_rom_p1[1]}}};
        o_blue  <= {pixel_data_from_rom_p1[2],{7{pixel_data_from_rom_p1[2]}}};
    end else if (is_p2_sprite_pixel_check && pixel_data_from_rom_p2 != 3'd7) begin
        o_red   <= {pixel_data_from_rom_p2[0],{7{pixel_data_from_rom_p2[0]}}};
        o_green <= {pixel_data_from_rom_p2[1],{7{pixel_data_from_rom_p2[1]}}};
        o_blue  <= {pixel_data_from_rom_p2[2],{7{pixel_data_from_rom_p2[2]}}};

    end else if (hud_valid_1h && hud_pix_1h != 3'd7) begin
        o_red   <= {hud_pix_1h[0],{7{hud_pix_1h[0]}}};
        o_green <= {hud_pix_1h[1],{7{hud_pix_1h[1]}}};
        o_blue  <= {hud_pix_1h[2],{7{hud_pix_1h[2]}}};
    end else if (hud_valid_1s && hud_pix_1s != 3'd7) begin
        o_red   <= {hud_pix_1s[0],{7{hud_pix_1s[0]}}};
        o_green <= {hud_pix_1s[1],{7{hud_pix_1s[1]}}};
        o_blue  <= {hud_pix_1s[2],{7{hud_pix_1s[2]}}};
    end else if (hud_valid_2h && hud_pix_2h != 3'd7) begin
        o_red   <= {hud_pix_2h[0],{7{hud_pix_2h[0]}}};
        o_green <= {hud_pix_2h[1],{7{hud_pix_2h[1]}}};
        o_blue  <= {hud_pix_2h[2],{7{hud_pix_2h[2]}}};
    end else if (hud_valid_2s && hud_pix_2s != 3'd7) begin
        o_red   <= {hud_pix_2s[0],{7{hud_pix_2s[0]}}};
        o_green <= {hud_pix_2s[1],{7{hud_pix_2s[1]}}};
        o_blue  <= {hud_pix_2s[2],{7{hud_pix_2s[2]}}};

    end else begin
        {o_red,o_green,o_blue} <= {BG_R,BG_G,BG_B};
    end
end

endmodule
