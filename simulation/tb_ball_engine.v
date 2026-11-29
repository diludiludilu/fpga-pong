`timescale 1ns/1ps

module tb_ball_engine;
    reg clk100 = 0;
    always #5 clk100 = !clk100;

    reg reset = 1, frame_tick = 0, game_active = 0;
    reg [9:0] p1_y = 0, p2_y = 0;
    wire signed [10:0] ball_x, ball_y;

    ball_engine dut (
        .clk100(clk100), .reset(reset), .frame_tick(frame_tick),
        .game_active(game_active), .p1_y(p1_y), .p2_y(p2_y),
        .ball_x(ball_x), .ball_y(ball_y)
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
        // Reach each wall from the normal serve, then check the direction change.
        check_y_after_frames(78, 470);
        check_y_after_frames(1, 472);
        expect_x(632);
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

        $display("PASS: reset, frame gating, pause/resume, wall bounces, paddle hits and miss");
        $finish;
    end
endmodule
