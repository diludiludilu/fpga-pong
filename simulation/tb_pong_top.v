
`timescale 1ns / 1ps

module tb_pong_top;

    // 1. Clock and input signals
    reg clk100 = 0;
    reg reset = 1;

    reg btn_up = 0;
    reg btn_down = 0;
    reg btn_left = 0;
    reg btn_right = 0;
    reg btn_center = 0;

    // 2. VGA output signals
    wire vga_hsync;
    wire vga_vsync;
    wire [3:0] vga_red;
    wire [3:0] vga_green;
    wire [3:0] vga_blue;

    // 3. Generate 100 MHz clock
    always #5 clk100 = ~clk100;

    // 4. Instantiate complete Pong system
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

    wire [11:0] rgb = {
        vga_red, vga_green, vga_blue
    };

    // 5. Simulate a centre button press
    task press_center;
        begin
            @(negedge clk100);
            btn_center = 1;

            repeat (12) @(negedge clk100);

            btn_center = 0;

            repeat (12) @(negedge clk100);
        end
    endtask

    // 6. Wait for a real VGA frame update
    task wait_frame;
        begin
            @(posedge clk100);

            while (dut.frame_tick !== 1'b1)
                @(posedge clk100);

            #1;
        end
    endtask

    // 7. Integration test sequence
    initial begin

        $display("Starting Pong integration test");

        // TEST 1: System reset
        repeat (5) @(posedge clk100);
        @(negedge clk100);
        reset = 0;

        if (dut.state !== 2'd0 ||
            dut.ball_x !== 11'sd316 ||
            dut.ball_y !== 11'sd236 ||
            dut.p1_y !== 10'd208 ||
            dut.p2_y !== 10'd208 ||
            dut.score1 !== 4'd0 ||
            dut.score2 !== 4'd0)
            $fatal(1, "FAIL: Initial reset");

        $display("PASS: Initial system reset");

        // TEST 2: VGA blanking
        wait (dut.pixel_x == 640 &&
              dut.pixel_y == 0);
        #1;

        if (rgb !== 12'h000)
            $fatal(1, "FAIL: VGA blanking");

        $display("PASS: VGA blanking");

        // TEST 3: Player 1 paddle rendering
        wait (dut.pixel_x == 24 &&
              dut.pixel_y == 208);
        #1;

        if (rgb !== 12'h0FF)
            $fatal(1, "FAIL: Paddle rendering");

        $display("PASS: Paddle rendering");

        // TEST 4: Game remains stationary in READY
        wait_frame();

        if (dut.ball_x !== 11'sd316 ||
            dut.ball_y !== 11'sd236)
            $fatal(1, "FAIL: READY state movement");

        $display("PASS: READY state");

        // TEST 5: Start game
        press_center();

        if (dut.state !== 2'd1 ||
            dut.game_active !== 1'b1)
            $fatal(1, "FAIL: Start game");

        $display("PASS: Start game");

        // TEST 6: Independent paddle movement
        @(negedge clk100);
        btn_left = 1;
        btn_right = 1;

        repeat (12) @(negedge clk100);

        wait_frame();

        if (dut.p1_y !== 10'd204 ||
            dut.p2_y !== 10'd212)
            $fatal(1, "FAIL: Paddle movement");

        $display("PASS: Both paddle controls");

        // TEST 7: Ball movement
        if (dut.ball_x !== 11'sd320 ||
            dut.ball_y !== 11'sd239)
            $fatal(1, "FAIL: Ball movement");

        $display("PASS: Frame-based ball movement");

        @(negedge clk100);
        btn_left = 0;
        btn_right = 0;

        repeat (12) @(negedge clk100);

        // TEST 8: Pause game
        press_center();

        if (dut.state !== 2'd2 ||
            dut.game_active !== 1'b0)
            $fatal(1, "FAIL: Pause");

        wait_frame();

        if (dut.ball_x !== 11'sd320 ||
            dut.ball_y !== 11'sd239 ||
            dut.p1_y !== 10'd204 ||
            dut.p2_y !== 10'd212)
            $fatal(1, "FAIL: Movement while paused");

        $display("PASS: Pause and freeze");

        // TEST 9: Resume game
        press_center();

        if (dut.state !== 2'd1 ||
            dut.game_active !== 1'b1)
            $fatal(1, "FAIL: Resume");

        wait_frame();

        if (dut.ball_x !== 11'sd324 ||
            dut.ball_y !== 11'sd242)
            $fatal(1, "FAIL: Resume movement");

        $display("PASS: Resume game");

        // TEST 10: Complete board reset
        @(negedge clk100);
        reset = 1;

        repeat (5) @(posedge clk100);
        #1;

        if (dut.state !== 2'd0 ||
            dut.ball_x !== 11'sd316 ||
            dut.ball_y !== 11'sd236 ||
            dut.p1_y !== 10'd208 ||
            dut.p2_y !== 10'd208 ||
            dut.score1 !== 4'd0 ||
            dut.score2 !== 4'd0)
            $fatal(1, "FAIL: Final system reset");

        $display("PASS: Final system reset");

        $display("--------------------------------");
        $display("ALL INTEGRATION TESTS PASSED");
        $display("--------------------------------");

        $finish;

    end

    // 8. Safety timeout for simulation
    initial begin
        #100_000_000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
