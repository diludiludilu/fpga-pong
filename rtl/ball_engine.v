`timescale 1ns/1ps

module ball_engine #(
    parameter integer LEFT_PADDLE_X = 24,
    parameter integer RIGHT_PADDLE_X = 608,
    parameter integer PADDLE_WIDTH = 8,
    parameter integer PADDLE_HEIGHT = 64,
    parameter [3:0] WIN_SCORE = 4'd5
) (
    input wire clk100, reset, frame_tick, game_active,
    input wire [9:0] p1_y, p2_y,
    output reg signed [10:0] ball_x, ball_y,
    output reg [3:0] score1, score2,
    output reg point1, point2,
    output wire match_over, winner_p2
);
    localparam signed [10:0] START_X = 11'sd316;
    localparam signed [10:0] START_Y = 11'sd236;
    localparam signed [10:0] HORIZONTAL_SPEED = 11'sd4;
    localparam signed [10:0] VERTICAL_SPEED = 11'sd3;
    localparam signed [10:0] BALL_SIZE = 11'sd8;
    localparam signed [10:0] FIELD_WIDTH = 11'sd640;
    localparam signed [10:0] BOTTOM_Y = 11'sd480 - BALL_SIZE;
    localparam signed [10:0] LEFT_FACE = LEFT_PADDLE_X + PADDLE_WIDTH;
    localparam signed [10:0] RIGHT_FACE = RIGHT_PADDLE_X - BALL_SIZE;

    reg signed [10:0] velocity_x, velocity_y;
    wire signed [10:0] next_x = ball_x + velocity_x;
    wire signed [10:0] next_y = ball_y + velocity_y;
    wire hit_top = velocity_y < 0 && next_y <= 0;
    wire hit_bottom = velocity_y > 0 && next_y >= BOTTOM_Y;
    wire signed [10:0] bounded_y = hit_top ? 11'sd0 : hit_bottom ? BOTTOM_Y : next_y;
    wire signed [10:0] left_y = $signed({1'b0, p1_y});
    wire signed [10:0] right_y = $signed({1'b0, p2_y});

    // A bounce requires reaching the inner paddle face with overlapping rows.
    wire hit_left = velocity_x < 0 && ball_x >= LEFT_FACE && next_x <= LEFT_FACE
        && bounded_y < left_y + PADDLE_HEIGHT && bounded_y + BALL_SIZE > left_y;
    wire hit_right = velocity_x > 0 && ball_x <= RIGHT_FACE && next_x >= RIGHT_FACE
        && bounded_y < right_y + PADDLE_HEIGHT && bounded_y + BALL_SIZE > right_y;

    // Score once the ball no longer covers any column in the playfield.
    wire miss_left = next_x <= -BALL_SIZE;
    wire miss_right = next_x >= FIELD_WIDTH;

    assign winner_p2 = score2 == WIN_SCORE;
    assign match_over = (score1 == WIN_SCORE) || winner_p2;

    always @(posedge clk100) begin
        point1 <= 1'b0;
        point2 <= 1'b0;
        if (reset) begin
            ball_x <= START_X;
            ball_y <= START_Y;
            velocity_x <= HORIZONTAL_SPEED;
            velocity_y <= VERTICAL_SPEED;
            score1 <= 4'd0;
            score2 <= 4'd0;
        end else if (frame_tick && game_active && !match_over) begin
            if (miss_left || miss_right) begin
                ball_x <= START_X;
                ball_y <= START_Y;
                // Serve toward the player who missed.
                velocity_x <= miss_left ? -HORIZONTAL_SPEED : HORIZONTAL_SPEED;
                velocity_y <= VERTICAL_SPEED;
                if (miss_left) begin
                    score2 <= score2 + 4'd1;
                    point2 <= 1'b1;
                end else begin
                    score1 <= score1 + 4'd1;
                    point1 <= 1'b1;
                end
            end else begin
                if (hit_left || hit_right) begin
                    ball_x <= hit_left ? LEFT_FACE : RIGHT_FACE;
                    velocity_x <= -velocity_x;
                end else begin
                    ball_x <= next_x;
                end

                ball_y <= bounded_y;
                if (hit_top || hit_bottom)
                    velocity_y <= -velocity_y;
            end
        end
    end
endmodule
