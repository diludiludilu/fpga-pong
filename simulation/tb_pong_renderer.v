// ============================================================================
// tb_pong_renderer.v  -  self-checking testbench for pong_renderer.v
//
// Run (Icarus Verilog, from the repository root):
//   iverilog -Wall -o simulation/tb_pong_renderer.vvp simulation/tb_pong_renderer.v rtl/pong_renderer.v
//   vvp simulation/tb_pong_renderer.vvp
//
// The renderer is combinational, so the test sets pixel_x / pixel_y directly
// and checks rgb. No clock is needed.
//
// Also writes two 640x480 images (PPM format, open with GIMP/IrfanView or
// convert to PNG) so the whole screen can be inspected:
//   simulation/render_test_pattern.ppm
//   simulation/render_game.ppm
// ============================================================================
`timescale 1ns / 1ps

module tb_pong_renderer;

    reg         [9:0]  pixel_x, pixel_y;
    reg                video_on;
    reg         [8:0]  p1_y, p2_y;
    reg  signed [10:0] ball_x;
    reg  signed [9:0]  ball_y;
    reg         [3:0]  score1, score2;

    wire [11:0] rgb_game, rgb_bars;

    // Normal game picture
    pong_renderer #(.TEST_PATTERN(0)) dut_game (
        .pixel_x(pixel_x), .pixel_y(pixel_y), .video_on(video_on),
        .p1_y(p1_y), .p2_y(p2_y), .ball_x(ball_x), .ball_y(ball_y),
        .score1(score1), .score2(score2), .rgb(rgb_game)
    );

    // Static colour-bar test pattern
    pong_renderer #(.TEST_PATTERN(1)) dut_bars (
        .pixel_x(pixel_x), .pixel_y(pixel_y), .video_on(video_on),
        .p1_y(p1_y), .p2_y(p2_y), .ball_x(ball_x), .ball_y(ball_y),
        .score1(score1), .score2(score2), .rgb(rgb_bars)
    );

    // Expected colours (must match the renderer)
    localparam [11:0] BLACK = 12'h000, BG = 12'h113, LINE = 12'h888,
                      PAD1  = 12'h0FF, PAD2 = 12'hF0F, BALL = 12'hFF0, SCORE = 12'hFFF;

    integer errors = 0;
    integer checks = 0;

    // Set a pixel, wait for the combinational logic, compare.
    task check;
        input [9:0]  x, y;
        input        von;
        input [11:0] got_sel;      // 0 = game picture, 1 = bars
        input [11:0] expected;
        input [8*40-1:0] label;
        reg   [11:0] got;
        begin
            pixel_x = x; pixel_y = y; video_on = von;
            #1;
            got = (got_sel == 0) ? rgb_game : rgb_bars;
            checks = checks + 1;
            if (got !== expected) begin
                errors = errors + 1;
                $display("ERROR %0s: (x=%0d,y=%0d) rgb=%h expected %h", label, x, y, got, expected);
            end
        end
    endtask

    // Write the whole 640x480 frame to a binary PPM (P6) file
    task dump_frame;
        input integer sel;
        input [8*40-1:0] filename;
        integer fd, x, y;
        reg [11:0] c;
        begin
            fd = $fopen(filename, "wb");
            $fwrite(fd, "P6\n640 480\n255\n");
            for (y = 0; y < 480; y = y + 1)
                for (x = 0; x < 640; x = x + 1) begin
                    pixel_x = x; pixel_y = y; video_on = 1'b1;
                    #1;
                    c = (sel == 0) ? rgb_game : rgb_bars;
                    // expand 4-bit channel to 8-bit: 0xA -> 0xAA
                    $fwrite(fd, "%c%c%c", {c[11:8], c[11:8]}, {c[7:4], c[7:4]}, {c[3:0], c[3:0]});
                end
            $fclose(fd);
            $display("wrote %0s", filename);
        end
    endtask

    initial begin
        // Known game state
        p1_y   = 9'd100;    // paddle 1 covers y 100..163, x 24..31
        p2_y   = 9'd300;    // paddle 2 covers y 300..363, x 608..615
        ball_x = 11'sd200;   // ball covers x 200..207
        ball_y = 10'sd240;   //          y 240..247
        score1 = 4'd3;
        score2 = 4'd7;

        // ---------- 1. Static test pattern ----------
        check(  0,  0, 1, 1, 12'hFFF, "bar 0 white");
        check( 79, 10, 1, 1, 12'hFFF, "bar 0 right edge");
        check( 80, 10, 1, 1, 12'hFF0, "bar 1 yellow");
        check(200, 10, 1, 1, 12'h0FF, "bar 2 cyan");
        check(240, 10, 1, 1, 12'h0F0, "bar 3 green");
        check(320, 10, 1, 1, 12'hF0F, "bar 4 magenta");
        check(400, 10, 1, 1, 12'hF00, "bar 5 red");
        check(480, 10, 1, 1, 12'h00F, "bar 6 blue");
        check(639,479, 1, 1, 12'h000, "bar 7 black");

        // ---------- 2. Blanking: outside 640x480 rgb must be 0 ----------
        check(640,  10, 0, 0, BLACK, "blank right of screen");
        check(700, 200, 0, 0, BLACK, "blank in h-sync area");
        check( 10, 480, 0, 0, BLACK, "blank below screen");
        check(204, 244, 0, 0, BLACK, "blank even on ball");
        check(  0,   0, 0, 1, BLACK, "blank in test pattern");

        // ---------- 3. Background ----------
        check(100, 400, 1, 0, BG, "background");

        // ---------- 4. Centre line (x 318..321, dashed every 16 lines) ----------
        check(318, 100, 1, 0, LINE, "line dash y=100 (bit4=0)");  // 100 = 0b1100100
        check(318, 112, 1, 0, BG,   "line gap y=112 (bit4=1)");   // 112 = 0b1110000
        check(318,   0, 1, 0, LINE, "line dash y=0");
        check(321,  15, 1, 0, LINE, "line dash y=15 right edge");
        check(318,  16, 1, 0, BG,   "line gap y=16");
        check(317,   0, 1, 0, BG,   "left of line");
        check(322,   0, 1, 0, BG,   "right of line");

        // ---------- 5. Paddle 1 (x 24..31, y 100..163) ----------
        check( 24, 100, 1, 0, PAD1, "P1 top-left");
        check( 31, 163, 1, 0, PAD1, "P1 bottom-right");
        check( 23, 120, 1, 0, BG,   "P1 left outside");
        check( 32, 120, 1, 0, BG,   "P1 right outside");
        check( 28,  99, 1, 0, BG,   "P1 above");
        check( 28, 164, 1, 0, BG,   "P1 below");

        // ---------- 6. Paddle 2 (x 608..615, y 300..363) ----------
        check(608, 300, 1, 0, PAD2, "P2 top-left");
        check(615, 363, 1, 0, PAD2, "P2 bottom-right");
        check(607, 330, 1, 0, BG,   "P2 left outside");
        check(616, 330, 1, 0, BG,   "P2 right outside");
        check(610, 299, 1, 0, BG,   "P2 above");
        check(610, 364, 1, 0, BG,   "P2 below");

        // ---------- 7. Ball (x 200..207, y 240..247) ----------
        check(200, 240, 1, 0, BALL, "ball top-left");
        check(207, 247, 1, 0, BALL, "ball bottom-right");
        check(199, 244, 1, 0, BG,   "ball left outside");
        check(208, 244, 1, 0, BG,   "ball right outside");
        check(204, 239, 1, 0, BG,   "ball above");
        check(204, 248, 1, 0, BG,   "ball below");

        // Ball partly off the left side (signed x = -4): x 0..3 visible
        ball_x = -11'sd4;
        check(  0, 244, 1, 0, BALL, "ball at x=-4, pixel 0");
        check(  3, 244, 1, 0, BALL, "ball at x=-4, pixel 3");
        check(  4, 244, 1, 0, BG,   "ball at x=-4, pixel 4");
        // Ball overlapping paddle 1: ball must win (drawn on top)
        ball_x = 11'sd26; ball_y = 10'sd120;
        check( 28, 122, 1, 0, BALL, "ball drawn over paddle");
        ball_x = 11'sd200; ball_y = 10'sd240;

        // ---------- 8. Scores (digit box 24x40 at y 16..55) ----------
        // score1 = 3 at x 264..287. Font "3" row 0 = 111, row 1 = 001
        check(264,  16, 1, 0, SCORE, "score1 '3' top-left dot");
        check(264,  24, 1, 0, BG,    "score1 '3' row1 left dot off");
        check(280,  24, 1, 0, SCORE, "score1 '3' row1 right dot");
        check(288,  16, 1, 0, BG,    "right of score1 box");
        // score2 = 7 at x 352..375. Font "7" row 2 = 001
        check(352,  16, 1, 0, SCORE, "score2 '7' top-left dot");
        check(352,  32, 1, 0, BG,    "score2 '7' row2 left dot off");
        check(368,  32, 1, 0, SCORE, "score2 '7' row2 right dot");
        // two digits: score1 = 12 -> "1" at 232, "2" at 264
        score1 = 4'd12;
        check(240,  16, 1, 0, SCORE, "score1=12 tens '1' top middle");
        check(232,  16, 1, 0, BG,    "score1=12 tens '1' top left off");
        check(264,  40, 1, 0, SCORE, "score1=12 ones '2' row3 left");
        score1 = 4'd0;
        check(232,  16, 1, 0, BG,    "score1=0 no tens digit");
        check(272,  32, 1, 0, BG,    "score1 '0' centre is hollow");
        check(264,  32, 1, 0, SCORE, "score1 '0' left side");
        score1 = 4'd3;

        // ---------- 9. Full-frame pictures ----------
        dump_frame(1, "simulation/render_test_pattern.ppm");
        dump_frame(0, "simulation/render_game.ppm");

        $display("--------------------------------------------");
        if (errors == 0)
            $display("TEST PASSED: %0d pixel checks", checks);
        else
            $display("TEST FAILED: %0d of %0d checks wrong", errors, checks);
        $display("--------------------------------------------");
        $finish;
    end

endmodule
