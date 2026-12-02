
`timescale 1ns/1ps

module tb_input_conditioner;

    reg clk100 = 0;
    reg reset = 1;

    reg btn_up = 0;
    reg btn_down = 0;
    reg btn_left = 0;
    reg btn_right = 0;
    reg btn_center = 0;

    wire up_level, down_level, left_level, right_level, center_level;
    wire up_press, down_press, left_press, right_press, center_press;

    integer press_count [0:4];
    integer i;

    always #5 clk100 = ~clk100;

    input_conditioner #(
        .DEBOUNCE_CYCLES(4)
    ) dut (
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
        .center_level(center_level),
        .up_press(up_press),
        .down_press(down_press),
        .left_press(left_press),
        .right_press(right_press),
        .center_press(center_press)
    );

    // Count how many press pulses each button generates.
    always @(posedge clk100) begin
        if (up_press)     press_count[0] = press_count[0] + 1;
        if (down_press)   press_count[1] = press_count[1] + 1;
        if (left_press)   press_count[2] = press_count[2] + 1;
        if (right_press)  press_count[3] = press_count[3] + 1;
        if (center_press) press_count[4] = press_count[4] + 1;
    end

    task test_button;
        input integer button_id;
        begin
            // Press one button.
            case (button_id)
                0: btn_up = 1;
                1: btn_down = 1;
                2: btn_left = 1;
                3: btn_right = 1;
                4: btn_center = 1;
            endcase

            repeat (12) @(posedge clk100);
            #1;

            case (button_id)
                0: if (!up_level) $fatal(1, "Up level failed");
                1: if (!down_level) $fatal(1, "Down level failed");
                2: if (!left_level) $fatal(1, "Left level failed");
                3: if (!right_level) $fatal(1, "Right level failed");
                4: if (!center_level) $fatal(1, "Center level failed");
            endcase

            if (press_count[button_id] != 1)
                $fatal(1, "Button %0d press pulse count = %0d",
                       button_id, press_count[button_id]);

            // Release the button.
            case (button_id)
                0: btn_up = 0;
                1: btn_down = 0;
                2: btn_left = 0;
                3: btn_right = 0;
                4: btn_center = 0;
            endcase

            repeat (12) @(posedge clk100);
            #1;

            case (button_id)
                0: if (up_level) $fatal(1, "Up release failed");
                1: if (down_level) $fatal(1, "Down release failed");
                2: if (left_level) $fatal(1, "Left release failed");
                3: if (right_level) $fatal(1, "Right release failed");
                4: if (center_level) $fatal(1, "Center release failed");
            endcase

            if (press_count[button_id] != 1)
                $fatal(1, "Button %0d generated extra press pulses",
                       button_id);
        end
    endtask

    initial begin
        for (i = 0; i < 5; i = i + 1)
            press_count[i] = 0;

        repeat (3) @(posedge clk100);
        #1 reset = 0;

        test_button(0); // Up
        test_button(1); // Down
        test_button(2); // Left
        test_button(3); // Right
        test_button(4); // Center

        $display("PASS: All five buttons tested");
        $display("PASS: Each button generated exactly one press pulse");
        $finish;
    end

endmodule
