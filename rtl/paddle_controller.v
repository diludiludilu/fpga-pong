`timescale 1ns/1ps
module paddle_controller #(
    parameter integer PADDLE_HEIGHT = 64,
    parameter integer FIELD_HEIGHT = 480,
    parameter integer PADDLE_STEP = 4,
    parameter integer START_Y = 208
) (
    input wire clk100, reset, frame_tick, game_active,
    input wire p1_up, p1_down, p2_up, p2_down,
    output reg [8:0] p1_y, p2_y
);
    // 9-bit positions cover the 640x480 playfield (Y = 0..416).
    localparam integer MAX_Y = FIELD_HEIGHT-PADDLE_HEIGHT;
    always @(posedge clk100) begin
        if (reset) begin
            p1_y <= START_Y; p2_y <= START_Y;
        end else if (frame_tick && game_active) begin
            // Opposite directions pressed together cancel.
            if (p1_up && !p1_down) begin
                if (p1_y >= PADDLE_STEP) p1_y <= p1_y-PADDLE_STEP;
                else p1_y <= 0;
            end else if (p1_down && !p1_up) begin
                if (p1_y + PADDLE_STEP <= MAX_Y) p1_y <= p1_y+PADDLE_STEP;
                else p1_y <= MAX_Y;
            end
            if (p2_up && !p2_down) begin
                if (p2_y >= PADDLE_STEP) p2_y <= p2_y-PADDLE_STEP;
                else p2_y <= 0;
            end else if (p2_down && !p2_up) begin
                if (p2_y + PADDLE_STEP <= MAX_Y) p2_y <= p2_y+PADDLE_STEP;
                else p2_y <= MAX_Y;
            end
        end
    end
endmodule
