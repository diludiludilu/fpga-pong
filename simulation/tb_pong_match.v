
`timescale 1ns / 1ps

module tb_pong_match;

    reg clk100 = 0;
    reg reset = 1;

    reg btn_up = 0;
    reg btn_down = 0;
    reg btn_left = 0;
    reg btn_right = 0;
    reg btn_center = 0;

    wire vga_hsync, vga_vsync;
    wire [3:0] vga_red, vga_green, vga_blue;

    integer frame;

    always #5 clk100 = ~clk100;

    pong_top #(
        .DEBOUNCE_CYCLES(4),
        .TEST_PATTERN(0)
    ) dut (
        .clk100(clk100),
        .reset(reset),
        .btn_up(btn_up),
        .btn_down(btn_down),
        .btn_left(btn_left),
        .btn_right(btn_right),
        .btn_center(btn_center),
        .vga_hsync(vga_hsync),
        .vga_vsync(vga_vsync),
        .vga_red(vga_red),
        .vga_green(vga_green),
        .vga_blue(vga_blue)
    );

    // Simulate a physical centre button press
    task press_center;
        begin
            @(negedge clk100);
            btn_center = 1;
            repeat (12) @(negedge clk100);

            btn_center = 0;
            repeat (12) @(negedge clk100);
        end
    endtask

    // Accelerated frame update for simulation only
    task tick;
        begin
            @(negedge clk100);
            force dut.frame_tick = 1'b1;

            @(posedge clk100);
            #1;

            @(negedge clk100);
            force dut.frame_tick = 1'b0;
        end
    endtask

    initial begin

        force dut.frame_tick = 1'b0;

        // TEST 1: Initial reset
        repeat (5) @(posedge clk100);
        @(negedge clk100);
        reset = 0;

        if (dut.state !== 2'd0)
            $fatal(1, "FAIL: Initial READY state");

        // TEST 2: Start match
        press_center();

        if (dut.game_active !== 1'b1)
            $fatal(1, "FAIL: Start match");

        $display("PASS: Match started");

        // Move both paddles once
        @(negedge clk100);
        btn_up = 1;
        btn_left = 1;

        repeat (12) @(negedge clk100);
        tick();

        if (dut.p1_y !== 10'd204 ||
            dut.p2_y !== 10'd204)
            $fatal(1, "FAIL: Paddle movement");

        btn_up = 0;
        btn_left = 0;

        repeat (12) @(negedge clk100);

        // TEST 3: Play until Player 1 scores 5
        // First frame already completed above.
        for (frame = 2; frame <= 405;
             frame = frame + 1) begin

            tick();

            if (dut.score1 !== (frame / 81) ||
                dut.score2 !== 4'd0)
                $fatal(1, "FAIL: Incorrect score");

            if (frame % 81 == 0) begin
                if (dut.point1 !== 1'b1)
                    $fatal(1, "FAIL: Point pulse");

                $display(
                    "PASS: Player 1 score = %0d",
                    dut.score1
                );
            end
        end

        repeat (2) @(posedge clk100);
        #1;

        // TEST 4: Winner and game over
        if (dut.score1 !== 4'd5 ||
            dut.match_over !== 1'b1 ||
            dut.winner_p2 !== 1'b0 ||
            dut.game_over !== 1'b1 ||
            dut.game_active !== 1'b0 ||
            dut.state !== 2'd3)
            $fatal(1, "FAIL: Winner detection");

        $display("PASS: Player 1 wins");
        $display("PASS: GAME_OVER state");

        // TEST 5: Freeze after winning
        repeat (10) tick();

        if (dut.score1 !== 4'd5 ||
            dut.ball_x !== 11'sd316 ||
            dut.ball_y !== 11'sd236)
            $fatal(1, "FAIL: Game over freeze");

        $display("PASS: Match freeze");

        // TEST 6: Restart using centre button
        press_center();

        if (dut.state !== 2'd0 ||
            dut.score1 !== 4'd0 ||
            dut.score2 !== 4'd0 ||
            dut.match_over !== 1'b0 ||
            dut.ball_x !== 11'sd316 ||
            dut.ball_y !== 11'sd236 ||
            dut.p1_y !== 10'd208 ||
            dut.p2_y !== 10'd208)
            $fatal(1, "FAIL: Match restart");

        $display("PASS: Centre button restart");
        $display("PASS: Scores reset");
        $display("PASS: Ball and paddles reset");

        // TEST 7: Start another match
        press_center();
        tick();

        if (dut.state !== 2'd1 ||
            dut.ball_x !== 11'sd320 ||
            dut.ball_y !== 11'sd239)
            $fatal(1, "FAIL: Second match");

        $display("PASS: Second match started");



// TEST 8: Player 2 winning scenario

$display("Starting Player 2 winning test");

// Move Player 2 paddle to bottom
@(negedge clk100);
btn_right = 1;

repeat (12) @(negedge clk100);
repeat (52) tick();

if (dut.p2_y !== 10'd416)
    $fatal(1, "FAIL: Player 2 positioning");

btn_right = 0;
repeat (12) @(negedge clk100);

// Play until match ends
for (frame = 0;
     frame < 600 && !dut.match_over;
     frame = frame + 1) begin

    tick();

    if (dut.point2)
        $display("PASS: Player 2 score = %0d",
                 dut.score2);
end

repeat (2) @(posedge clk100);
#1;

// Verify Player 2 winner
if (dut.score2 !== 4'd5 ||
    dut.score1 !== 4'd0 ||
    dut.winner_p2 !== 1'b1 ||
    dut.match_over !== 1'b1 ||
    dut.state !== 2'd3 ||
    dut.game_active !== 1'b0)
    $fatal(1, "FAIL: Player 2 winner");

$display("PASS: Player 2 wins");

// Restart again
press_center();

if (dut.score1 !== 4'd0 ||
    dut.score2 !== 4'd0 ||
    dut.winner_p2 !== 1'b0 ||
    dut.match_over !== 1'b0 ||
    dut.state !== 2'd0)
    $fatal(1, "FAIL: Player 2 match restart");

$display("PASS: Player 2 match restart");


        release dut.frame_tick;

        $display("--------------------------------");
        $display("ALL MATCH INTEGRATION TESTS PASSED");
        $display("--------------------------------");

        $finish;
    end

    initial begin
        #1_000_000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
