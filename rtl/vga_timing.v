// ============================================================================
// vga_timing.v  -  640 x 480 VGA timing generator (Member 2)
//
// Clock  : clk100 (100 MHz board clock). Everything runs on this one clock.
// Pixel  : pixel_ce is a one-clk100-cycle enable pulse every 4 clocks
//          (100 MHz / 4 = 25 MHz pixel rate). The counters only move when
//          pixel_ce is high, so we never create a second clock.
// Reset  : active-high, synchronous (to be confirmed with the team).
//
// Counter convention: h_count / v_count start at 0 at the first visible pixel.
//
//   Horizontal (pixels)               Vertical (lines)
//   0   .. 639 : active (640)         0   .. 479 : active (480)
//   640 .. 655 : front porch (16)     480 .. 489 : front porch (10)
//   656 .. 751 : sync pulse (96)      490 .. 491 : sync pulse (2)
//   752 .. 799 : back porch (48)      492 .. 524 : back porch (33)
//   total      : 800                  total      : 525
//
// Sync pulses are active LOW for this mode.
// ============================================================================
`timescale 1ns / 1ps

module vga_timing (
    input  wire       clk100,
    input  wire       reset,       // active-high, synchronous

    output wire       pixel_ce,    // 1-cycle pulse, 25 MHz rate
    output wire [9:0] pixel_x,     // 0..799 (visible when < 640)
    output wire [9:0] pixel_y,     // 0..524 (visible when < 480)
    output wire       video_on,    // 1 inside the 640x480 area
    output wire       hsync,       // active low
    output wire       vsync,       // active low
    output wire       frame_tick   // 1-cycle pulse at the end of each frame
);

    // ---------------- Timing parameters ----------------
    localparam H_ACTIVE = 640;
    localparam H_FP     = 16;
    localparam H_SYNC   = 96;
    localparam H_BP     = 48;
    localparam H_TOTAL  = H_ACTIVE + H_FP + H_SYNC + H_BP;   // 800

    localparam V_ACTIVE = 480;
    localparam V_FP     = 10;
    localparam V_SYNC   = 2;
    localparam V_BP     = 33;
    localparam V_TOTAL  = V_ACTIVE + V_FP + V_SYNC + V_BP;   // 525

    // Sync pulse start / end (end is exclusive)
    localparam H_SYNC_START = H_ACTIVE + H_FP;               // 656
    localparam H_SYNC_END   = H_SYNC_START + H_SYNC;         // 752
    localparam V_SYNC_START = V_ACTIVE + V_FP;               // 490
    localparam V_SYNC_END   = V_SYNC_START + V_SYNC;         // 492

    // ---------------- 1) Pixel enable: divide 100 MHz by 4 ----------------
    reg [1:0] ce_count;

    always @(posedge clk100) begin
        if (reset)
            ce_count <= 2'd0;
        else
            ce_count <= ce_count + 2'd1;    // 0,1,2,3,0,1,... (wraps naturally)
    end

    assign pixel_ce = (ce_count == 2'd3);

    // ---------------- 2) Horizontal and vertical counters ----------------
    reg [9:0] h_count;
    reg [9:0] v_count;

    wire h_end = (h_count == H_TOTAL - 1);   // last pixel of a line (799)
    wire v_end = (v_count == V_TOTAL - 1);   // last line of a frame (524)

    always @(posedge clk100) begin
        if (reset) begin
            h_count <= 10'd0;
            v_count <= 10'd0;
        end else if (pixel_ce) begin
            if (h_end) begin
                h_count <= 10'd0;                         // new line
                if (v_end)
                    v_count <= 10'd0;                     // new frame
                else
                    v_count <= v_count + 10'd1;
            end else begin
                h_count <= h_count + 10'd1;
            end
        end
    end

    // ---------------- 3) Decode outputs from the counters ----------------
    assign pixel_x  = h_count;
    assign pixel_y  = v_count;

    assign video_on = (h_count < H_ACTIVE) && (v_count < V_ACTIVE);

    // Active-low sync: 0 inside the sync window, 1 otherwise
    assign hsync = ~((h_count >= H_SYNC_START) && (h_count < H_SYNC_END));
    assign vsync = ~((v_count >= V_SYNC_START) && (v_count < V_SYNC_END));

    // One clk100 pulse when the very last pixel of the frame is finishing.
    // Game logic can use this to update positions while the screen is blank.
    assign frame_tick = pixel_ce && h_end && v_end;

endmodule
