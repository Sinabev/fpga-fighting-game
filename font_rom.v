module font_rom (
    input [3:0] digit,
    input [8:0] address,
    output reg is_lit
);

localparam FONT_WIDTH = 18;
localparam FONT_HEIGHT = 24;

wire [4:0] y_coord;
wire [4:0] x_coord;
assign y_coord = address / FONT_WIDTH;
assign x_coord = address % FONT_WIDTH;

always @(*) begin
    is_lit = 1'b0;
    case (digit)
        4'd0: begin
            if ((y_coord > 1 && y_coord < 22) && (x_coord > 1 && x_coord < 16)) begin
                if (!((y_coord > 5 && y_coord < 18) && (x_coord > 5 && x_coord < 12))) begin
                    is_lit = 1'b1;
                end
            end
        end
        4'd1: begin
            if (x_coord > 7 && x_coord < 12 && y_coord > 1 && y_coord < 22) is_lit = 1'b1;
            if (x_coord > 4 && x_coord < 9 && y_coord > 2 && y_coord < 6) is_lit = 1'b1;
            if (x_coord > 4 && x_coord < 15 && y_coord > 18 && y_coord < 22) is_lit = 1'b1;
        end
        4'd2: begin
            if ((y_coord > 1 && y_coord < 6) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 18 && y_coord < 22) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 9 && y_coord < 14) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((x_coord > 11 && x_coord < 16) && (y_coord > 4 && y_coord < 11)) is_lit = 1'b1;
            if ((x_coord > 1 && x_coord < 6) && (y_coord > 12 && y_coord < 20)) is_lit = 1'b1;
        end
        4'd3: begin
            if ((y_coord > 1 && y_coord < 6) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 18 && y_coord < 22) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 9 && y_coord < 14) && (x_coord > 5 && x_coord < 16)) is_lit = 1'b1;
            if ((x_coord > 11 && x_coord < 16) && (y_coord > 4 && y_coord < 20)) is_lit = 1'b1;
        end
        4'd4: begin
            if ((x_coord > 11 && x_coord < 16) && (y_coord > 1 && y_coord < 22)) is_lit = 1'b1;
            if ((x_coord > 1 && x_coord < 6) && (y_coord > 1 && y_coord < 11)) is_lit = 1'b1;
            if ((y_coord > 9 && y_coord < 14) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
        end
        4'd5: begin
            if ((y_coord > 1 && y_coord < 6) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 18 && y_coord < 22) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 9 && y_coord < 14) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((x_coord > 1 && x_coord < 6) && (y_coord > 4 && y_coord < 11)) is_lit = 1'b1;
            if ((x_coord > 11 && x_coord < 16) && (y_coord > 12 && y_coord < 20)) is_lit = 1'b1;
        end
        4'd6: begin
            if ((y_coord > 1 && y_coord < 6) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 18 && y_coord < 22) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 9 && y_coord < 14) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((x_coord > 1 && x_coord < 6) && (y_coord > 4 && y_coord < 20)) is_lit = 1'b1;
            if ((x_coord > 11 && x_coord < 16) && (y_coord > 12 && y_coord < 20)) is_lit = 1'b1;
        end
        4'd7: begin
            if ((y_coord > 1 && y_coord < 6) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((x_coord > 11 && x_coord < 16) && (y_coord > 4 && y_coord < 22)) is_lit = 1'b1;
        end
        4'd8: begin
            if ((y_coord > 1 && y_coord < 22) && (x_coord > 1 && x_coord < 16)) begin
               if (!(((y_coord > 5 && y_coord < 9) || (y_coord > 14 && y_coord < 18)) && (x_coord > 5 && x_coord < 12))) begin
                    is_lit = 1'b1;
                end
            end
        end
        4'd9: begin
            if ((y_coord > 1 && y_coord < 6) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 18 && y_coord < 22) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((y_coord > 9 && y_coord < 14) && (x_coord > 1 && x_coord < 16)) is_lit = 1'b1;
            if ((x_coord > 11 && x_coord < 16) && (y_coord > 4 && y_coord < 20)) is_lit = 1'b1;
            if ((x_coord > 1 && x_coord < 6) && (y_coord > 4 && y_coord < 11)) is_lit = 1'b1;
        end
        default: is_lit = 1'b0;
    endcase
end

endmodule
