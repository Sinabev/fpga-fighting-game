module display_number (
    input clk,
    input [9:0] h_count,
    input [9:0] v_count,
    input [6:0] number_in,

    output reg [7:0] o_red,
    output reg [7:0] o_green,
    output reg [7:0] o_blue,
    output reg is_pixel_active
);

localparam FONT_WIDTH  = 18;
localparam FONT_HEIGHT = 24;
localparam DIGIT_SPACING = 4;

localparam TOTAL_WIDTH = (2 * FONT_WIDTH) + DIGIT_SPACING;
localparam START_X = (640 - TOTAL_WIDTH) / 2;
localparam START_Y = 10;

wire [3:0] tens_digit;
wire [3:0] ones_digit;
assign tens_digit = number_in / 10;
assign ones_digit = number_in % 10;

wire [8:0] rom_addr_tens, rom_addr_ones;
wire rom_is_in_tens_box, rom_is_in_ones_box;

assign rom_is_in_tens_box = (h_count >= START_X) && (h_count < START_X + FONT_WIDTH) &&
                            (v_count >= START_Y) && (v_count < START_Y + FONT_HEIGHT);
assign rom_addr_tens = rom_is_in_tens_box ? (v_count - START_Y) * FONT_WIDTH + (h_count - START_X) : 9'h1FF;

assign rom_is_in_ones_box = (h_count >= START_X + FONT_WIDTH + DIGIT_SPACING) && (h_count < START_X + FONT_WIDTH + DIGIT_SPACING + FONT_WIDTH) &&
                            (v_count >= START_Y) && (v_count < START_Y + FONT_HEIGHT);
assign rom_addr_ones = rom_is_in_ones_box ? (v_count - START_Y) * FONT_WIDTH + (h_count - (START_X + FONT_WIDTH + DIGIT_SPACING)) : 9'h1FF;

wire tens_pixel_is_lit;
wire ones_pixel_is_lit;

font_rom rom_tens (
    .digit(tens_digit),
    .address(rom_addr_tens),
    .is_lit(tens_pixel_is_lit)
);

font_rom rom_ones (
    .digit(ones_digit),
    .address(rom_addr_ones),
    .is_lit(ones_pixel_is_lit)
);

reg pixel_to_draw_piped;

always @(posedge clk) begin

    if (rom_is_in_tens_box) begin
        pixel_to_draw_piped <= tens_pixel_is_lit;
    end else if (rom_is_in_ones_box) begin
        pixel_to_draw_piped <= ones_pixel_is_lit;
    end else begin
        pixel_to_draw_piped <= 1'b0;
    end

    if (pixel_to_draw_piped) begin
        is_pixel_active <= 1'b1;

        o_red   <= 8'h00;
        o_green <= 8'h00;
        o_blue  <= 8'h00;
    end else begin
        is_pixel_active <= 1'b0;

        {o_red, o_green, o_blue} <= 24'd0;
    end
end

endmodule
