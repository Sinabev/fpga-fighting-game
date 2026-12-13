module EE314VGA #(
    parameter TICKS_PER_SECOND = 25_000_000,
    parameter RANDOM_ACTION_TICKS = 5_000_000
)(
    input CLOCK_50,
    input [3:0] KEY,
    input [9:0] SW,
    output [9:0] LEDR,
    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_CLK, VGA_BLANK_N, VGA_SYNC_N,
    inout [35:0] GPIO,
    output [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5
);
localparam MENU=2'd0, PLAY=2'd1, OVER=2'd2;
reg [1:0] state=MENU;
reg two_player=0;
wire clk_auto;
wire [9:0] h_count, v_count;
wire hs_raw, vs_raw, blank_raw;
vga_timing timing(CLOCK_50, clk_auto, VGA_CLK, hs_raw, vs_raw, blank_raw, VGA_SYNC_N, h_count, v_count);
// Align blanking and sync with the two-stage pixel renderer.
reg hs_delayed=1, vs_delayed=1, blank_d1=0, blank_d2=0;
always @(posedge clk_auto) begin
    hs_delayed <= hs_raw; vs_delayed <= vs_raw;
    blank_d1 <= blank_raw; blank_d2 <= blank_d1;
end
assign VGA_HS=hs_delayed;
assign VGA_VS=vs_delayed;
assign VGA_BLANK_N=blank_d2;
reg [2:0] switches_meta=0, switches_sync=0;
always @(posedge clk_auto) begin
    switches_meta<={SW[9],SW[8],SW[1]};
    switches_sync<=switches_meta;
end
wire play = state==PLAY;
wire reset_round = state==MENU;
wire menu_key = ~KEY[3] | ~KEY[2] | ~KEY[1];
reg key_meta=0, key_sync=0, key_prev=0;
always @(posedge clk_auto) begin key_meta<=menu_key; key_sync<=key_meta; key_prev<=key_sync; end
wire key_edge=key_sync && !key_prev;
wire menu_done, mode_from_menu;
wire [7:0] menu_r,menu_g,menu_b,game_r,game_g,game_b,number_r,number_g,number_b;
menu_system #(.ONE_SECOND_TICKS(TICKS_PER_SECOND)) menu_inst (
    .clk(clk_auto), .reset_menu(state!=MENU), .h_count(h_count), .v_count(v_count),
    .menu_select_sw(SW[0]), .proceed_key_any(menu_key), .o_red(menu_r), .o_green(menu_g), .o_blue(menu_b),
    .sequence_complete(menu_done), .game_mode_out(mode_from_menu));
wire random_left,random_right,random_attack;
random_opponent #(.ACTION_TICKS(RANDOM_ACTION_TICKS)) opponent (
    .clk(clk_auto), .reset_round(reset_round), .enable(play && !two_player),
    .single_step(switches_sync[0]), .step_button(~KEY[0]),
    .left(random_left), .right(random_right), .attack(random_attack));
wire [2:0] hp1,hp2;
wire ended,p1_won,p2_won;
image_2player battle (
    .clk(clk_auto), .reset_round(reset_round), .play_enable(play), .single_step_mode(switches_sync[0]), .key_step_trigger(~KEY[0]),
    .right_move_p1(play && ~KEY[2]), .left_move_p1(play && ~KEY[3]), .attack_move_p1(play && ~KEY[1]),
    .right_move_p2(play && (two_player ? ~GPIO[4] : random_right)),
    .left_move_p2(play && (two_player ? ~GPIO[3] : random_left)),
    .attack_move_p2(play && (two_player ? ~GPIO[5] : random_attack)),
    .hurt_box_en(switches_sync[1]), .hit_box_en(switches_sync[2]), .h_count(h_count), .v_count(v_count),
    .o_red(game_r), .o_green(game_g), .o_blue(game_b), .player_1_health(hp1), .player_2_health(hp2),
    .game_ended(ended), .p1_has_won(p1_won), .p2_has_won(p2_won));
reg [25:0] timer_ticks=0;
reg [6:0] seconds=0;
reg [6:0] final_seconds=0;
always @(posedge clk_auto) begin
    case(state)
        MENU: begin
            seconds<=0; timer_ticks<=0; final_seconds<=0;
            if(menu_done) begin two_player<=mode_from_menu; state<=PLAY; end
        end
        PLAY: begin
            if(ended) begin final_seconds<=seconds; state<=OVER; end
            else if(timer_ticks==TICKS_PER_SECOND-1) begin
                timer_ticks<=0;
                if(seconds<99) seconds<=seconds+1'b1;
            end else timer_ticks<=timer_ticks+1'b1;
        end
        OVER: if(key_edge) state<=MENU;
        default: state<=MENU;
    endcase
end
wire number_active;
display_number number_display(.clk(clk_auto),.h_count(h_count),.v_count(v_count),.number_in(seconds),.o_red(number_r),.o_green(number_g),.o_blue(number_b),.is_pixel_active(number_active));
assign {VGA_R,VGA_G,VGA_B}=state==MENU ? {menu_r,menu_g,menu_b} : (play && number_active ? {number_r,number_g,number_b} : {game_r,game_g,game_b});
reg [25:0] blink_count=0;
reg blink=0;
always @(posedge clk_auto) begin
    if(state!=OVER) begin blink_count<=0; blink<=0; end
    else if(blink_count==(TICKS_PER_SECOND/2)-1) begin blink_count<=0; blink<=~blink; end
    else blink_count<=blink_count+1'b1;
end
assign LEDR=state==OVER ? {10{blink}} : (play ? {hp1>2,hp1>1,hp1>0,4'b0000,hp2>2,hp2>1,hp2>0} : 10'b0);
wire [3:0] tens=final_seconds/10, ones=final_seconds%10;
wire [6:0] hex_tens,hex_ones;
seven_segment_decoder dt(tens,hex_tens), d1(ones,hex_ones);
localparam BLANK=7'b1111111;
assign HEX5=play ? 7'b0001110 : (state==OVER ? 7'b0001100 : BLANK);
assign HEX4=play ? 7'b1111001 : (state==OVER ? (p1_won ? 7'b1111001 : 7'b0100100) : BLANK);
assign HEX3=play ? 7'b1000010 : (state==OVER ? 7'b0111111 : BLANK);
assign HEX2=play ? 7'b0001001 : BLANK;
assign HEX1=play ? 7'b0000111 : (state==OVER ? hex_tens : BLANK);
assign HEX0=state==OVER ? hex_ones : BLANK;
endmodule
