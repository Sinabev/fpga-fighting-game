module menu_system (
    input  clk,
    input reset_menu,
    input  [9:0] h_count,
    input  [9:0] v_count,
    input  menu_select_sw,
    input  proceed_key_any,

    output reg [7:0] o_red,
    output reg [7:0] o_green,
    output reg [7:0] o_blue,
    output reg sequence_complete,
    output reg game_mode_out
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

localparam ST_MENU_P1_FOCUS  = 4'd0;
localparam ST_MENU_P2_FOCUS  = 4'd1;
localparam ST_COUNT_3        = 4'd2;
localparam ST_COUNT_2        = 4'd3;
localparam ST_COUNT_1        = 4'd4;
localparam ST_SHOW_STARTMSG  = 4'd5;
localparam ST_SEQUENCE_DONE  = 4'd6;

reg [3:0] current_fsm_state;
reg [3:0] next_fsm_state;

parameter ONE_SECOND_TICKS = 25_000_000;
reg [24:0] timer_1sec_count;

reg menu_select_sw_sync1 = 0, menu_select_sw_sync2 = 0;
reg proceed_key_sync1 = 0, proceed_key_sync2 = 0, proceed_key_prev = 0;
wire proceed_key_pressed_edge;

always @(posedge clk) begin

    menu_select_sw_sync1 <= menu_select_sw;
    menu_select_sw_sync2 <= menu_select_sw_sync1;

    proceed_key_sync1 <= proceed_key_any;
    proceed_key_sync2 <= proceed_key_sync1;
    proceed_key_prev  <= proceed_key_sync2;
end

assign proceed_key_pressed_edge = proceed_key_sync2 & ~proceed_key_prev;

parameter MENU_TITLE_W = 300; parameter MENU_TITLE_H = 210;
parameter MENU_TITLE_X = (640 - MENU_TITLE_W) / 2;
parameter MENU_TITLE_Y = 30;
parameter P_STATUS_W = 100;  parameter P_STATUS_H = 100;
parameter P1_STATUS_X = (640 / 2) - P_STATUS_W - 50;
parameter P2_STATUS_X = (640 / 2) + 50;
parameter STATUS_Y = MENU_TITLE_Y + MENU_TITLE_H + 40;
parameter COUNT_IMG_W = 100; parameter COUNT_IMG_H = 100;
parameter COUNT_IMG_X = (640 - COUNT_IMG_W) / 2;
parameter COUNT_IMG_Y = STATUS_Y + P_STATUS_H - 200;
parameter START_MSG_W = 301; parameter START_MSG_H = 100;
parameter START_MSG_X = (640 - START_MSG_W) / 2;
parameter START_MSG_Y = COUNT_IMG_Y;

localparam [7:0] BG_R = 8'd230, BG_G = 8'd255, BG_B = 8'd247;
wire [3:0] rom_img_select_w;
wire [15:0] rom_address_w;
wire [2:0]  rom_pixel_data_w;
image_memory_menu menu_item_rom ( .clk(clk), .image_select(rom_img_select_w), .address(rom_address_w), .q(rom_pixel_data_w) );

reg        is_active_pixel_piped;

initial begin
    current_fsm_state = ST_MENU_P1_FOCUS;
    timer_1sec_count = 0;
    sequence_complete = 1'b0;
    game_mode_out = 1'b0;
end

always @(posedge clk) begin
    if (reset_menu) begin
        current_fsm_state <= ST_MENU_P1_FOCUS;
        timer_1sec_count <= 0;
        sequence_complete <= 0;
        game_mode_out <= 0;
    end else begin
    if (next_fsm_state != current_fsm_state) begin
        timer_1sec_count <= 0;
    end else begin
        case (current_fsm_state)
            ST_COUNT_3, ST_COUNT_2, ST_COUNT_1, ST_SHOW_STARTMSG: begin
                if (timer_1sec_count < ONE_SECOND_TICKS - 1) begin
                    timer_1sec_count <= timer_1sec_count + 1;
                end else begin
                    timer_1sec_count <= 0;
                end
            end
            default: timer_1sec_count <= 0;
        endcase
    end

    if ((current_fsm_state == ST_MENU_P1_FOCUS || current_fsm_state == ST_MENU_P2_FOCUS) &&
        proceed_key_pressed_edge && next_fsm_state == ST_COUNT_3) begin

        game_mode_out <= menu_select_sw_sync2;
    end

    current_fsm_state <= next_fsm_state;

    if (next_fsm_state == ST_SEQUENCE_DONE && current_fsm_state != ST_SEQUENCE_DONE) begin
        sequence_complete <= 1'b1;
    end else begin
        sequence_complete <= 1'b0;
    end
    end
end

always @(*) begin
    next_fsm_state = current_fsm_state;
    case (current_fsm_state)
        ST_MENU_P1_FOCUS: begin

            if (menu_select_sw_sync2) next_fsm_state = ST_MENU_P2_FOCUS;
            else if (proceed_key_pressed_edge) next_fsm_state = ST_COUNT_3;
        end
        ST_MENU_P2_FOCUS: begin

            if (!menu_select_sw_sync2) next_fsm_state = ST_MENU_P1_FOCUS;
            else if (proceed_key_pressed_edge) next_fsm_state = ST_COUNT_3;
        end
        ST_COUNT_3:       if (timer_1sec_count == ONE_SECOND_TICKS - 1) next_fsm_state = ST_COUNT_2;
        ST_COUNT_2:       if (timer_1sec_count == ONE_SECOND_TICKS - 1) next_fsm_state = ST_COUNT_1;
        ST_COUNT_1:       if (timer_1sec_count == ONE_SECOND_TICKS - 1) next_fsm_state = ST_SHOW_STARTMSG;
        ST_SHOW_STARTMSG: if (timer_1sec_count == ONE_SECOND_TICKS - 1) next_fsm_state = ST_SEQUENCE_DONE;
        ST_SEQUENCE_DONE: next_fsm_state = ST_SEQUENCE_DONE;
        default:          next_fsm_state = ST_MENU_P1_FOCUS;
    endcase
end

reg  current_is_active_pixel_calc;
reg [3:0]  current_rom_img_select_calc;
reg [15:0] current_rom_address_calc;
always @(*) begin
    current_is_active_pixel_calc = 1'b0;
    current_rom_img_select_calc = IMG_MENU_TITLE;
    current_rom_address_calc = 16'hFFFF;
    if (current_fsm_state == ST_MENU_P1_FOCUS || current_fsm_state == ST_MENU_P2_FOCUS) begin
        if (h_count >= MENU_TITLE_X && h_count < (MENU_TITLE_X + MENU_TITLE_W) && v_count >= MENU_TITLE_Y && v_count < (MENU_TITLE_Y + MENU_TITLE_H)) begin
            current_is_active_pixel_calc = 1'b1;
            current_rom_img_select_calc = IMG_MENU_TITLE;
            current_rom_address_calc = (v_count - MENU_TITLE_Y) * MENU_TITLE_W + (h_count - MENU_TITLE_X);
        end
    end
    if (!current_is_active_pixel_calc && (current_fsm_state == ST_MENU_P1_FOCUS || current_fsm_state == ST_MENU_P2_FOCUS)) begin
        if (current_fsm_state == ST_MENU_P1_FOCUS) begin
            if (h_count >= P1_STATUS_X && h_count < (P1_STATUS_X + P_STATUS_W) && v_count >= STATUS_Y && v_count < (STATUS_Y + P_STATUS_H)) begin
                current_is_active_pixel_calc = 1'b1;
                current_rom_img_select_calc = IMG_P1_SELECTED;
                current_rom_address_calc = (v_count - STATUS_Y) * P_STATUS_W + (h_count - P1_STATUS_X);
            end else if (h_count >= P2_STATUS_X && h_count < (P2_STATUS_X + P_STATUS_W) && v_count >= STATUS_Y && v_count < (STATUS_Y + P_STATUS_H)) begin
                current_is_active_pixel_calc = 1'b1;
                current_rom_img_select_calc = IMG_P2_NOT_SELECTED;
                current_rom_address_calc = (v_count - STATUS_Y) * P_STATUS_W + (h_count - P2_STATUS_X);
            end
        end else if (current_fsm_state == ST_MENU_P2_FOCUS) begin
            if (h_count >= P1_STATUS_X && h_count < (P1_STATUS_X + P_STATUS_W) && v_count >= STATUS_Y && v_count < (STATUS_Y + P_STATUS_H)) begin
                current_is_active_pixel_calc = 1'b1;
                current_rom_img_select_calc = IMG_P1_NOT_SELECTED;
                current_rom_address_calc = (v_count - STATUS_Y) * P_STATUS_W + (h_count - P1_STATUS_X);
            end else if (h_count >= P2_STATUS_X && h_count < (P2_STATUS_X + P_STATUS_W) && v_count >= STATUS_Y && v_count < (STATUS_Y + P_STATUS_H)) begin
                current_is_active_pixel_calc = 1'b1;
                current_rom_img_select_calc = IMG_P2_SELECTED;
                current_rom_address_calc = (v_count - STATUS_Y) * P_STATUS_W + (h_count - P2_STATUS_X);
            end
        end
    end
    if (!current_is_active_pixel_calc) begin
        case (current_fsm_state)
            ST_COUNT_3, ST_COUNT_2, ST_COUNT_1: begin
                if (h_count >= COUNT_IMG_X && h_count < (COUNT_IMG_X + COUNT_IMG_W) && v_count >= COUNT_IMG_Y && v_count < (COUNT_IMG_Y + COUNT_IMG_H)) begin
                    current_is_active_pixel_calc = 1'b1;
                    current_rom_address_calc = (v_count - COUNT_IMG_Y) * COUNT_IMG_W + (h_count - COUNT_IMG_X);
                    if (current_fsm_state == ST_COUNT_3) current_rom_img_select_calc = IMG_COUNT_3;
                    else if (current_fsm_state == ST_COUNT_2) current_rom_img_select_calc = IMG_COUNT_2;
                    else current_rom_img_select_calc = IMG_COUNT_1;
                end
            end
            ST_SHOW_STARTMSG: begin
                if (h_count >= START_MSG_X && h_count < (START_MSG_X + START_MSG_W) && v_count >= START_MSG_Y && v_count < (START_MSG_Y + START_MSG_H)) begin
                    current_is_active_pixel_calc = 1'b1;
                    current_rom_img_select_calc = IMG_START_MSG;
                    current_rom_address_calc = (v_count - START_MSG_Y) * START_MSG_W + (h_count - START_MSG_X);
                end
            end
        endcase
    end
end
assign rom_img_select_w = current_rom_img_select_calc;
assign rom_address_w    = current_rom_address_calc;
always @(posedge clk) begin
    is_active_pixel_piped <= current_is_active_pixel_calc;

    if (is_active_pixel_piped && rom_pixel_data_w != 3'd7) begin
        o_red   <= {rom_pixel_data_w[0], {7{rom_pixel_data_w[0]}}};
        o_green <= {rom_pixel_data_w[1], {7{rom_pixel_data_w[1]}}};
        o_blue  <= {rom_pixel_data_w[2], {7{rom_pixel_data_w[2]}}};
    end else begin
        {o_red, o_green, o_blue} <= {BG_R, BG_G, BG_B};
    end
end

endmodule
