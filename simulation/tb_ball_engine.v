`timescale 1ns/1ps

module tb_ball_engine;
    reg clk100 = 0;
    always #5 clk100 = !clk100;

    reg reset = 1, frame_tick = 0, game_active = 0;
    reg [8:0] p1_y = 0, p2_y = 0;
    wire signed [10:0] ball_x;
    wire signed [9:0] ball_y;
    wire [3:0] score1, score2;
    wire point1, point2, match_over, winner_p2;

    ball_engine dut (
        .clk100(clk100), .reset(reset), .frame_tick(frame_tick),
        .game_active(game_active), .p1_y(p1_y), .p2_y(p2_y),
        .ball_x(ball_x), .ball_y(ball_y), .score1(score1), .score2(score2),
        .point1(point1), .point2(point2),
        .match_over(match_over), .winner_p2(winner_p2)
    );

    task check_position;
        input signed [10:0] x, y;
        begin
            @(posedge clk100);
            @(negedge clk100);
            if (ball_x !== x || ball_y !== y)
                $fatal(1, "Expected (%0d, %0d), got (%0d, %0d)", x, y, ball_x, ball_y);
        end
    endtask

    task expect_x;
        input signed [10:0] x;
        begin
            if (ball_x !== x)
                $fatal(1, "Expected X=%0d, got %0d", x, ball_x);
        end
    endtask

    task check_y_after_frames;
        input integer frames;
        input signed [10:0] expected_y;
        begin
            repeat (frames) begin
                frame_tick = 1;
                @(negedge clk100);
                frame_tick = 0;
                @(negedge clk100);
            end
            if (ball_y !== expected_y)
                $fatal(1, "Expected Y=%0d, got %0d", expected_y, ball_y);
        end
    endtask

    task check_score;
        input [3:0] expected1, expected2;
        input [1:0] expected_points;
        begin
            if ({score1, score2, point1, point2} !== {expected1, expected2, expected_points})
                $fatal(1, "Expected score %0d:%0d and points %b, got %0d:%0d and %b",
                    expected1, expected2, expected_points, score1, score2, {point1, point2});
        end
    endtask

    task check_match;
        input expected_over, expected_p2;
        begin
            if ({match_over, winner_p2} !== {expected_over, expected_p2})
                $fatal(1, "Expected match_over=%b, winner_p2=%b, got %b, %b",
                    expected_over, expected_p2, match_over, winner_p2);
        end
    endtask

    integer point;

    initial begin
        check_position(316, 236);
        reset = 0;
        game_active = 1;
        check_position(316, 236);
        frame_tick = 1;
        check_position(320, 239);
        frame_tick = 0;
        check_position(320, 239);
        game_active = 0;
        frame_tick = 1;
        check_position(320, 239);
        game_active = 1;
        check_position(324, 242);
        reset = 1;
        check_position(316, 236);
        reset = 0;
        // Keep the ball in play long enough to reach both walls.
        p1_y = 64;
        p2_y = 400;
        check_y_after_frames(78, 470);
        check_y_after_frames(1, 472);
        expect_x(568);
        check_y_after_frames(1, 469);
        check_y_after_frames(156, 1);
        check_y_after_frames(1, 0);
        check_y_after_frames(1, 3);

        // Serve into the right paddle, then follow the return to the left paddle.
        reset = 1;
        check_position(316, 236);
        reset = 0;
        p1_y = 64;
        p2_y = 400;
        check_y_after_frames(71, 449);
        expect_x(600);
        check_y_after_frames(1, 452);
        expect_x(596);
        check_y_after_frames(141, 70);
        expect_x(32);
        check_y_after_frames(1, 67);
        expect_x(36);

        // These spans touch at Y=449 and share zero rows.
        reset = 1;
        check_position(316, 236);
        reset = 0;
        p2_y = 385;
        check_y_after_frames(71, 449);
        expect_x(600);
        check_y_after_frames(1, 452);
        expect_x(604);

        // The right side scores only after the last visible ball column leaves.
        check_y_after_frames(8, 469);
        expect_x(636);
        check_score(0, 0, 2'b00);
        game_active = 0;
        frame_tick = 1;
        check_position(636, 469);
        check_score(0, 0, 2'b00);
        game_active = 1;
        check_position(316, 236);
        check_score(1, 0, 2'b10);
        frame_tick = 0;
        check_position(316, 236);
        check_score(1, 0, 2'b00);
        check_y_after_frames(1, 239);
        expect_x(320);

        // On the next serve, return off the right paddle and miss the left.
        p2_y = 400;
        p1_y = 0;
        check_y_after_frames(221, 43);
        expect_x(-4);
        check_score(1, 0, 2'b00);
        frame_tick = 1;
        check_position(316, 236);
        check_score(1, 1, 2'b01);
        frame_tick = 0;
        check_position(316, 236);
        check_score(1, 1, 2'b00);
        check_y_after_frames(1, 239);
        expect_x(312);
        check_y_after_frames(80, 236);
        expect_x(316);
        check_score(1, 2, 2'b00);
        reset = 1;
        check_position(316, 236);
        check_score(0, 0, 2'b00);

        // Keep the right paddle clear of the serve and score five right exits.
        reset = 0;
        p2_y = 0;
        check_match(0, 0);
        for (point = 1; point <= 5; point = point + 1) begin
            check_y_after_frames(80, 469);
            expect_x(636);
            check_score(point[3:0] - 4'd1, 0, 2'b00);
            frame_tick = 1;
            check_position(316, 236);
            check_score(point[3:0], 0, 2'b10);
            check_match(point == 5, 0);
        end
        check_y_after_frames(100, 236);
        expect_x(316);
        check_score(5, 0, 2'b00);
        check_match(1, 0);

        // Start a new match. Bounce right once to set up the first left exit.
        reset = 1;
        check_position(316, 236);
        check_score(0, 0, 2'b00);
        check_match(0, 0);
        reset = 0;
        p1_y = 0;
        p2_y = 400;
        check_y_after_frames(222, 43);
        expect_x(-4);
        for (point = 1; point <= 5; point = point + 1) begin
            frame_tick = 1;
            check_position(316, 236);
            check_score(0, point[3:0], 2'b01);
            check_match(point == 5, point == 5);
            if (point < 5) begin
                check_y_after_frames(80, 469);
                expect_x(-4);
                check_score(0, point[3:0], 2'b00);
            end
        end
        check_y_after_frames(100, 236);
        expect_x(316);
        check_score(0, 5, 2'b00);
        check_match(1, 1);
        reset = 1;
        check_position(316, 236);
        check_score(0, 0, 2'b00);
        check_match(0, 0);

        $display("PASS: movement, collisions, scoring, both winners, match freeze, and restart");
        $finish;
    end
endmodule
