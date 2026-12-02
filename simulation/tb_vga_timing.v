// ============================================================================
// tb_vga_timing.v  -  self-checking testbench for vga_timing.v
//
// Run (Icarus Verilog):
//   iverilog -o simulation/tb_vga_timing.vvp simulation/tb_vga_timing.v rtl/vga_timing.v
//   vvp simulation/tb_vga_timing.vvp            (checks only)
//   vvp simulation/tb_vga_timing.vvp +dump      (also writes a short VCD for GTKWave)
//
// What is checked (over 2 full frames):
//   1. pixel_ce is high exactly once every 4 clk100 cycles
//   2. pixel_x counts 0..799 then wraps to 0
//   3. pixel_y increments only when pixel_x wraps, counts 0..524 then wraps
//   4. hsync is low exactly for pixel_x 656..751 (96 pixels)
//   5. vsync is low exactly for pixel_y 490..491 (2 lines)
//   6. video_on is high exactly for x<640 and y<480 (640*480 pixels per frame)
//   7. frame_tick pulses once per frame, 800*525*4 clocks apart
// ============================================================================
`timescale 1ns / 1ps

module tb_vga_timing;

    // 100 MHz clock -> 10 ns period
    reg clk100 = 1'b0;
    always #5 clk100 = ~clk100;

    reg reset = 1'b1;

    wire       pixel_ce;
    wire [9:0] pixel_x, pixel_y;
    wire       video_on, hsync, vsync, frame_tick;

    vga_timing dut (
        .clk100     (clk100),
        .reset      (reset),
        .pixel_ce   (pixel_ce),
        .pixel_x    (pixel_x),
        .pixel_y    (pixel_y),
        .video_on   (video_on),
        .hsync      (hsync),
        .vsync      (vsync),
        .frame_tick (frame_tick)
    );

    localparam CLKS_PER_FRAME = 800 * 525 * 4;   // 1,680,000

    integer errors = 0;
    integer clk_since_ce = 0;
    integer clk_count = 0;
    integer last_tick_clk = -1;
    integer tick_count = 0;
    integer video_pixels = 0;      // video_on pixels counted in current frame
    integer hsync_low_pixels = 0;  // hsync-low pixels counted in current line
    integer max_x = 0, max_y = 0;

    reg [9:0] prev_x, prev_y;
    reg       first_ce = 1'b1;

    // Print only the first few errors so the log stays readable
    task report_error(input [8*64-1:0] msg);
        begin
            errors = errors + 1;
            if (errors <= 20)
                $display("ERROR @%0t ns: %0s  (x=%0d y=%0d)", $time, msg, pixel_x, pixel_y);
        end
    endtask

    // ---------------- Checks, sampled on every rising edge ----------------
    always @(posedge clk100) begin
        if (!reset) begin
            clk_count = clk_count + 1;

            // (1) pixel_ce spacing
            clk_since_ce = clk_since_ce + 1;
            if (pixel_ce) begin
                if (!first_ce && clk_since_ce != 4)
                    report_error("pixel_ce spacing is not 4 clocks");
                clk_since_ce = 0;
            end

            if (pixel_ce) begin
                // (2)(3) counter sequence, compared with the previous pixel
                if (!first_ce) begin
                    if (prev_x == 799) begin
                        if (pixel_x != 0)           report_error("pixel_x did not wrap 799->0");
                        if (prev_y == 524) begin
                            if (pixel_y != 0)       report_error("pixel_y did not wrap 524->0");
                        end else if (pixel_y != prev_y + 1)
                                                    report_error("pixel_y did not increment at line end");
                    end else begin
                        if (pixel_x != prev_x + 1)  report_error("pixel_x did not increment by 1");
                        if (pixel_y != prev_y)      report_error("pixel_y changed in the middle of a line");
                    end
                end
                if (pixel_x > max_x) max_x = pixel_x;
                if (pixel_y > max_y) max_y = pixel_y;

                // (4) hsync window
                if (hsync !== ~(pixel_x >= 656 && pixel_x <= 751))
                    report_error("hsync wrong for this pixel_x");
                if (!hsync) hsync_low_pixels = hsync_low_pixels + 1;
                if (pixel_x == 799) begin
                    if (hsync_low_pixels != 96) report_error("hsync low width is not 96 pixels");
                    hsync_low_pixels = 0;
                end

                // (5) vsync window
                if (vsync !== ~(pixel_y == 490 || pixel_y == 491))
                    report_error("vsync wrong for this pixel_y");

                // (6) active video area
                if (video_on !== (pixel_x < 640 && pixel_y < 480))
                    report_error("video_on wrong for this pixel");
                if (video_on) video_pixels = video_pixels + 1;

                prev_x   = pixel_x;
                prev_y   = pixel_y;
                first_ce = 1'b0;
            end

            // (7) frame tick: only at the last pixel, once per frame
            if (frame_tick) begin
                if (!(pixel_ce && pixel_x == 799 && pixel_y == 524))
                    report_error("frame_tick not at end of frame");
                if (last_tick_clk >= 0 && (clk_count - last_tick_clk) != CLKS_PER_FRAME)
                    report_error("frame_tick spacing is not one frame");
                if (video_pixels != 640 * 480)
                    report_error("video_on pixel count per frame is not 307200");
                $display("frame_tick #%0d at %0t ns, video pixels this frame = %0d",
                         tick_count + 1, $time, video_pixels);
                last_tick_clk = clk_count;
                tick_count    = tick_count + 1;
                video_pixels  = 0;
            end
        end
    end

    // ---------------- Stimulus ----------------
    initial begin
        if ($test$plusargs("dump")) begin
            // Dump only the first ~3 lines so the VCD stays small
            $dumpfile("simulation/tb_vga_timing.vcd");
            $dumpvars(0, tb_vga_timing);
            #(800 * 4 * 10 * 3 + 200) $dumpoff;
        end
    end

    initial begin
        repeat (5) @(posedge clk100);
        #1 reset = 1'b0;

        // Reset check: counters must start from 0
        if (pixel_x !== 0 || pixel_y !== 0) begin
            $display("ERROR: counters not 0 after reset");
            errors = errors + 1;
        end

        // Run 2 complete frames plus a little extra
        repeat (2 * CLKS_PER_FRAME + 100) @(posedge clk100);

        if (tick_count != 2) begin
            $display("ERROR: expected 2 frame_ticks, got %0d", tick_count);
            errors = errors + 1;
        end
        if (max_x != 799 || max_y != 524) begin
            $display("ERROR: max counter values were x=%0d y=%0d (expected 799, 524)", max_x, max_y);
            errors = errors + 1;
        end

        $display("--------------------------------------------");
        $display("max pixel_x = %0d, max pixel_y = %0d, frame_ticks = %0d", max_x, max_y, tick_count);
        if (errors == 0)
            $display("TEST PASSED: vga_timing matches 640x480 @ 800x525 timing");
        else
            $display("TEST FAILED: %0d error(s)", errors);
        $display("--------------------------------------------");
        $finish;
    end

endmodule
