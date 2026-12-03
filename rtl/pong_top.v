
`timescale 1ns / 1ps

module pong_top #(
    parameter integer DEBOUNCE_CYCLES = 1_000_000,
    parameter integer TEST_PATTERN = 0
)(
    input wire clk100,
    input wire reset,

    input wire btn_up,
    input wire btn_down,
    input wire btn_left,
    input wire btn_right,
    input wire btn_center,

    output wire vga_hsync,
    output wire vga_vsync,
    output wire [3:0] vga_red,
    output wire [3:0] vga_green,
    output wire [3:0] vga_blue
);

    // =========================================
    // 1. Internal VGA signals
    // =========================================

    wire pixel_ce;
    wire [9:0] pixel_x;
    wire [9:0] pixel_y;
    wire video_on;
    wire frame_tick;

    // =========================================
    // 2. Conditioned button signals
    // =========================================

    wire up_level;
    wire down_level;
    wire left_level;
    wire right_level;
    wire center_press;

    // =========================================
    // 3. Game controller signals
    // =========================================

    wire game_active;
    wire paused;
    wire game_over;
    wire game_reset;
    wire [1:0] state;

    wire start_pause_press;
    wire restart_press;
    wire gameplay_reset;

    // =========================================
    // 4. Paddle positions
    // =========================================

    wire [9:0] p1_y;
    wire [9:0] p2_y;

    // =========================================
    // 5. Ball and scoring signals
    // =========================================

    wire signed [10:0] ball_x;
    wire signed [10:0] ball_y;

    wire [3:0] score1;
    wire [3:0] score2;

    wire point1;
    wire point2;
    wire match_over;
    wire winner_p2;

    // =========================================
    // 6. Renderer output
    // =========================================

    wire [11:0] rgb;

    // =========================================
    // 7. Centre button routing and reset
    // =========================================

    assign start_pause_press =
        center_press && (state != 2'd3);

    assign restart_press =
        center_press && (state == 2'd3);

    // Reset ball and paddles on restart
    assign gameplay_reset = reset | game_reset;

    // =========================================
    // 8. VGA Timing Controller
    // Member 2 - Ishani
    // =========================================

    vga_timing u_vga (
        .clk100(clk100),
        .reset(reset),
        .pixel_ce(pixel_ce),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .video_on(video_on),
        .hsync(vga_hsync),
        .vsync(vga_vsync),
        .frame_tick(frame_tick)
    );

    // =========================================
    // 9. Input Conditioner
    // Member 4 - Subhani
    // =========================================

    input_conditioner #(
        .DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)
    ) u_input (
        .clk100(clk100),
        .reset(reset),

        .btn_up(btn_up),
        .btn_down(btn_down),
        .btn_left(btn_left),
        .btn_right(btn_right),
        .btn_center(btn_center),

        .up_level(up_level),
        .down_level(down_level),
        .left_level(left_level),
        .right_level(right_level),
        .center_level(),

        .up_press(),
        .down_press(),
        .left_press(),
        .right_press(),
        .center_press(center_press)
    );

    // =========================================
    // 10. Game State Controller
    // Member 4 - Subhani
    // =========================================

    game_controller u_game (
        .clk100(clk100),
        .reset(reset),

        .start_pause_press(start_pause_press),
        .restart_press(restart_press),

        .match_over(match_over),
        .winner_p2(winner_p2),

        .game_active(game_active),
        .paused(paused),
        .game_over(game_over),
        .game_reset(game_reset),
        .state(state)
    );

    // =========================================
    // 11. Paddle Controller
    // Member 4 - Subhani
    // =========================================

    paddle_controller u_paddle (
        .clk100(clk100),
        .reset(gameplay_reset),
        .frame_tick(frame_tick),
        .game_active(game_active),

        .p1_up(up_level),
        .p1_down(down_level),
        .p2_up(left_level),
        .p2_down(right_level),

        .p1_y(p1_y),
        .p2_y(p2_y)
    );

    // =========================================
    // 12. Ball Engine
    // Member 3 - Hirukshanan
    // =========================================

    ball_engine u_ball (
        .clk100(clk100),
        .reset(gameplay_reset),
        .frame_tick(frame_tick),
        .game_active(game_active),

        .p1_y(p1_y),
        .p2_y(p2_y),

        .ball_x(ball_x),
        .ball_y(ball_y),

        .score1(score1),
        .score2(score2),

        .point1(point1),
        .point2(point2),

        .match_over(match_over),
        .winner_p2(winner_p2)
    );

    // =========================================
    // 13. Pong Graphics Renderer
    // Member 2 - Ishani
    // =========================================

    pong_renderer #(
        .TEST_PATTERN(TEST_PATTERN)
    ) u_renderer (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .video_on(video_on),

        .p1_y(p1_y),
        .p2_y(p2_y),

        .ball_x(ball_x),
        .ball_y(ball_y),

        .score1(score1),
        .score2(score2),

        .rgb(rgb)
    );

    // =========================================
    // 14. Split RGB into VGA colour channels
    // =========================================

    assign vga_red   = rgb[11:8];
    assign vga_green = rgb[7:4];
    assign vga_blue  = rgb[3:0];

endmodule
