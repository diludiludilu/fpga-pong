`timescale 1ns/1ps
module game_controller (
    input wire clk100, reset,
    input wire start_pause_press, restart_press,
    input wire match_over, winner_p2,
    output reg game_active, paused, game_over,
    output reg game_reset,
    output reg [1:0] state
);
    localparam [1:0] READY=2'd0, PLAYING=2'd1, PAUSED=2'd2, GAME_OVER=2'd3;
    // game_reset is a one-clock pulse. Connect it to ball_engine.reset
    // together with the board reset (e.g. reset | game_reset).
    always @(posedge clk100) begin
        if (reset) begin
            state <= READY; game_reset <= 1'b0;
        end else begin
            game_reset <= 1'b0;
            case (state)
                READY: if (start_pause_press) state <= PLAYING;
                PLAYING: begin
                    if (match_over) state <= GAME_OVER;
                    else if (start_pause_press) state <= PAUSED;
                end
                PAUSED: begin
                    if (match_over) state <= GAME_OVER;
                    else if (start_pause_press) state <= PLAYING;
                end
                GAME_OVER: if (restart_press) begin
                    state <= READY;
                    game_reset <= 1'b1;
                end
                default: state <= READY;
            endcase
        end
    end
    always @* begin
        game_active = (state == PLAYING) && !match_over;
        paused = (state == PAUSED);
        game_over = (state == GAME_OVER) || match_over;
    end
endmodule
