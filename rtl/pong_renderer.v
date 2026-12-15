// ============================================================================
// pong_renderer.v  -  decides the colour of the current VGA pixel (Member 2)
//
// Purely combinational: for the pixel (pixel_x, pixel_y) that vga_timing is
// currently scanning, look at the game-object positions and pick one colour.
// Because it has no clock, rgb lines up with hsync/vsync from vga_timing
// without any extra delay.
//
// The renderer only READS positions and scores. It never changes them.
//
// Interface matches Member 3's ball_engine:
//   ball_x : signed 11-bit, ball_y : signed 10-bit; top-left of an 8x8 ball
//                     (ball_x can be negative while the ball leaves the left side)
//   p1_y / p2_y     : 9-bit, top edge of each 8x64 paddle
//   score1 / score2 : 4-bit (0..15)
//
// rgb = {R[3:0], G[3:0], B[3:0]}
//
// TEST_PATTERN = 1 ignores the game inputs and draws 8 colour bars. Use it
// as the very first check on a real monitor.
// ============================================================================
`timescale 1ns / 1ps

module pong_renderer #(
    parameter integer TEST_PATTERN  = 0,
    parameter integer P1_X          = 24,    // left edge of player 1 paddle
    parameter integer P2_X          = 608,   // left edge of player 2 paddle
    parameter integer PADDLE_WIDTH  = 8,
    parameter integer PADDLE_HEIGHT = 64,
    parameter integer BALL_SIZE     = 8
) (
    input  wire              [9:0]  pixel_x,
    input  wire              [9:0]  pixel_y,
    input  wire                     video_on,
    input  wire              [8:0]  p1_y,
    input  wire              [8:0]  p2_y,
    input  wire signed       [10:0] ball_x,
    input  wire signed       [9:0]  ball_y,
    input  wire              [3:0]  score1,
    input  wire              [3:0]  score2,
    output reg               [11:0] rgb
);

    // ---------------- Colours (12-bit RGB) ----------------
    localparam [11:0] C_BLACK      = 12'h000;
    localparam [11:0] C_BACKGROUND = 12'h113;   // very dark blue
    localparam [11:0] C_LINE       = 12'h888;   // grey
    localparam [11:0] C_PADDLE1    = 12'h0FF;   // cyan
    localparam [11:0] C_PADDLE2    = 12'hF0F;   // magenta
    localparam [11:0] C_BALL       = 12'hFF0;   // yellow
    localparam [11:0] C_SCORE      = 12'hFFF;   // white

    // ---------------- Layout ----------------
    localparam integer LINE_X0   = 318;          // centre line: x 318..321 (4 px wide)
    localparam integer LINE_W    = 4;

    localparam integer DIGIT_SCALE = 8;          // each font dot = 8x8 pixels
    localparam integer DIGIT_W     = 3 * DIGIT_SCALE;   // 24
    localparam integer DIGIT_H     = 5 * DIGIT_SCALE;   // 40
    localparam integer SCORE_Y     = 16;

    localparam integer P1_ONES_X = 264;          // right-aligned to the left of the line
    localparam integer P1_TENS_X = 232;
    localparam integer P2_LEFT_X = 352;          // left-aligned to the right of the line
    localparam integer P2_NEXT_X = 384;

    // ---------------- 3x5 font for digits 0..9 ----------------
    // 15 bits = 5 rows of 3 dots, top row first, left dot = MSB of each row.
    function [14:0] font;
        input [3:0] d;
        begin
            case (d)
                4'd0: font = 15'b111_101_101_101_111;
                4'd1: font = 15'b010_110_010_010_111;
                4'd2: font = 15'b111_001_111_100_111;
                4'd3: font = 15'b111_001_111_001_111;
                4'd4: font = 15'b101_101_111_001_001;
                4'd5: font = 15'b111_100_111_001_111;
                4'd6: font = 15'b111_100_111_101_111;
                4'd7: font = 15'b111_001_001_001_001;
                4'd8: font = 15'b111_101_111_101_111;
                4'd9: font = 15'b111_101_111_001_111;
                default: font = 15'b000_000_000_000_000;
            endcase
        end
    endfunction

    // Is the current pixel a lit dot of digit d drawn with top-left (x0, y0)?
    function digit_on;
        input [3:0] d;
        input [9:0] px, py;
        input [9:0] x0, y0;
        reg   [9:0] dx, dy;
        reg   [1:0] col;
        reg   [2:0] row;
        reg  [14:0] bits;
        begin
            digit_on = 1'b0;
            if (px >= x0 && px < x0 + DIGIT_W && py >= y0 && py < y0 + DIGIT_H) begin
                dx   = px - x0;
                dy   = py - y0;
                col  = dx / DIGIT_SCALE;      // 0..2  (divide by 8 = shift right 3)
                row  = dy / DIGIT_SCALE;      // 0..4
                bits = font(d);
                digit_on = bits[14 - (row * 3 + col)];
            end
        end
    endfunction

    // ---------------- Which object is under this pixel? ----------------
    // Signed copies of the pixel position so they compare correctly with
    // the signed ball position (which may be negative).
    wire signed [10:0] sx = {1'b0, pixel_x};
    // Keep 11 signed bits here: pixel_y includes blanking up to 524.
    wire signed [10:0] sy = {1'b0, pixel_y};

    wire ball_on = (sx >= ball_x) && (sx < ball_x + BALL_SIZE) &&
                   (sy >= ball_y) && (sy < ball_y + BALL_SIZE);

    wire p1_on = (pixel_x >= P1_X) && (pixel_x < P1_X + PADDLE_WIDTH) &&
                 (pixel_y >= p1_y) && (pixel_y < p1_y + PADDLE_HEIGHT);

    wire p2_on = (pixel_x >= P2_X) && (pixel_x < P2_X + PADDLE_WIDTH) &&
                 (pixel_y >= p2_y) && (pixel_y < p2_y + PADDLE_HEIGHT);

    // Dashed line: 16 pixels on, 16 pixels off (pixel_y bit 4 toggles every 16 lines)
    wire line_on = (pixel_x >= LINE_X0) && (pixel_x < LINE_X0 + LINE_W) && (pixel_y[4] == 1'b0);

    // Scores: split into tens and ones so 10..15 also display correctly
    wire       s1_two  = (score1 >= 4'd10);
    wire       s2_two  = (score2 >= 4'd10);
    wire [3:0] s1_ones = s1_two ? score1 - 4'd10 : score1;
    wire [3:0] s2_ones = s2_two ? score2 - 4'd10 : score2;

    wire score1_on = digit_on(s1_ones, pixel_x, pixel_y, P1_ONES_X, SCORE_Y) ||
                     (s1_two && digit_on(4'd1, pixel_x, pixel_y, P1_TENS_X, SCORE_Y));

    wire score2_on = s2_two ?
                     (digit_on(4'd1,    pixel_x, pixel_y, P2_LEFT_X, SCORE_Y) ||
                      digit_on(s2_ones, pixel_x, pixel_y, P2_NEXT_X, SCORE_Y)) :
                      digit_on(s2_ones, pixel_x, pixel_y, P2_LEFT_X, SCORE_Y);

    // ---------------- Test pattern: 8 vertical bars, 80 px each ----------------
    reg [11:0] bar_colour;
    always @* begin
        case (pixel_x / 80)
            0: bar_colour = 12'hFFF;   // white
            1: bar_colour = 12'hFF0;   // yellow
            2: bar_colour = 12'h0FF;   // cyan
            3: bar_colour = 12'h0F0;   // green
            4: bar_colour = 12'hF0F;   // magenta
            5: bar_colour = 12'hF00;   // red
            6: bar_colour = 12'h00F;   // blue
            default: bar_colour = 12'h000;   // black
        endcase
    end

    // ---------------- Final colour (priority: top item wins) ----------------
    always @* begin
        if (!video_on)
            rgb = C_BLACK;                  // MUST be black during blanking
        else if (TEST_PATTERN != 0)
            rgb = bar_colour;
        else if (ball_on)
            rgb = C_BALL;
        else if (p1_on)
            rgb = C_PADDLE1;
        else if (p2_on)
            rgb = C_PADDLE2;
        else if (score1_on || score2_on)
            rgb = C_SCORE;
        else if (line_on)
            rgb = C_LINE;
        else
            rgb = C_BACKGROUND;
    end

endmodule
