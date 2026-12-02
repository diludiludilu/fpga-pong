`timescale 1ns/1ps
// Active-high raw buttons. Each button is synchronized and debounced.
// *_level remains high while pressed; *_press is a one-clock pulse on press.
module input_conditioner #(
    parameter integer DEBOUNCE_CYCLES = 1_000_000 // 10 ms at 100 MHz
) (
    input wire clk100, input wire reset,
    input wire btn_up, btn_down, btn_left, btn_right, btn_center,
    output reg up_level, down_level, left_level, right_level, center_level,
    output reg up_press, down_press, left_press, right_press, center_press
);
    localparam integer CW = (DEBOUNCE_CYCLES < 2) ? 1 : $clog2(DEBOUNCE_CYCLES+1);
    reg [4:0] sync1, sync2;
    reg [CW-1:0] count [0:4];
    reg [4:0] stable;
    wire [4:0] raw = {btn_center,btn_right,btn_left,btn_down,btn_up};
    integer i;
    reg [4:0] old_stable;

    always @(posedge clk100) begin
        if (reset) begin
            sync1 <= 0; sync2 <= 0; stable <= 0; old_stable <= 0;
            up_level<=0; down_level<=0; left_level<=0; right_level<=0; center_level<=0;
            up_press<=0; down_press<=0; left_press<=0; right_press<=0; center_press<=0;
            for (i=0;i<5;i=i+1) count[i] <= 0;
        end else begin
            sync1 <= raw;
            sync2 <= sync1;
            old_stable <= stable;
            for (i=0;i<5;i=i+1) begin
                if (sync2[i] == stable[i]) count[i] <= 0;
                else if (count[i] == DEBOUNCE_CYCLES-1) begin
                    stable[i] <= sync2[i];
                    count[i] <= 0;
                end else count[i] <= count[i] + 1'b1;
            end
            up_level<=stable[0]; down_level<=stable[1]; left_level<=stable[2];
            right_level<=stable[3]; center_level<=stable[4];
            up_press<=stable[0] & ~old_stable[0];
            down_press<=stable[1] & ~old_stable[1];
            left_press<=stable[2] & ~old_stable[2];
            right_press<=stable[3] & ~old_stable[3];
            center_press<=stable[4] & ~old_stable[4];
        end
    end
endmodule
