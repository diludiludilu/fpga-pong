`timescale 1ns/1ps

module ball_engine (
    input wire clk100, reset, frame_tick, game_active,
    output reg signed [10:0] ball_x, ball_y
);
    localparam signed [10:0] START_X = 11'sd316;
    localparam signed [10:0] START_Y = 11'sd236;
    localparam signed [10:0] VELOCITY_X = 11'sd4;
    localparam signed [10:0] VERTICAL_SPEED = 11'sd3;
    localparam signed [10:0] BOTTOM_Y = 11'sd472; // 480 rows minus 8 ball rows

    reg signed [10:0] velocity_y;
    wire signed [10:0] next_y = ball_y + velocity_y;

    always @(posedge clk100) begin
        if (reset) begin
            ball_x <= START_X;
            ball_y <= START_Y;
            velocity_y <= VERTICAL_SPEED;
        end else if (frame_tick && game_active) begin
            ball_x <= ball_x + VELOCITY_X;
            if (velocity_y < 0 && next_y <= 0) begin
                ball_y <= 0;
                velocity_y <= VERTICAL_SPEED;
            end else if (velocity_y > 0 && next_y >= BOTTOM_Y) begin
                ball_y <= BOTTOM_Y;
                velocity_y <= -VERTICAL_SPEED;
            end else begin
                ball_y <= next_y;
            end
        end
    end
endmodule
