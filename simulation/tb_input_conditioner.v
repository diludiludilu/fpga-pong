
`timescale 1ns/1ps

module tb_input_conditioner;

    reg clk100 = 0;
    reg reset = 1;

    reg btn_up = 0;
    reg btn_down = 0;
    reg btn_left = 0;
    reg btn_right = 0;
    reg btn_center = 0;

    wire up_level, down_level;
    wire left_level, right_level, center_level;

    wire up_press, down_press;
    wire left_press, right_press, center_press;

    integer pulse_count = 0;

    // 100 MHz clock: 10 ns period
    always #5 clk100 = ~clk100;

    // Small debounce value for simulation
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

    // Count button press pulses
    always @(posedge clk100) begin
        if (up_press)
            pulse_count <= pulse_count + 1;
    end

    initial begin
        $dumpfile("input_conditioner.vcd");
        $dumpvars(0, tb_input_conditioner);

        // Reset
        repeat (3) @(posedge clk100);
        @(negedge clk100);
        reset = 0;

        // Simulate button bounce
        btn_up = 1;
        repeat (2) @(posedge clk100);

        btn_up = 0;
        repeat (2) @(posedge clk100);

        // Stable button press
        btn_up = 1;
        repeat (15) @(posedge clk100);

        @(negedge clk100);

        if (up_level !== 1'b1)
            $fatal(1, "FAIL: Button level was not detected");

        if (pulse_count != 1)
            $fatal(1, "FAIL: Expected one press pulse, got %0d",
                   pulse_count);

        // Keep button pressed: no repeated pulses
        repeat (10) @(posedge clk100);
        @(negedge clk100);

        if (pulse_count != 1)
            $fatal(1, "FAIL: Multiple pulses detected");

        // Release button
        btn_up = 0;
        repeat (15) @(posedge clk100);
        @(negedge clk100);

        if (up_level !== 1'b0)
            $fatal(1, "FAIL: Button release was not detected");

        $display("PASS: Input Conditioner test completed");
        $display("PASS: One press generated one pulse");

        $finish;
    end

endmodule
