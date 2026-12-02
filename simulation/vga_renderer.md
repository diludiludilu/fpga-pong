# Member 2: VGA timing and renderer test results

## Interface

`vga_timing` (rtl/vga_timing.v)

| Port | Dir | Width | Notes |
|---|---|---|---|
| clk100 | in | 1 | 100 MHz board clock |
| reset | in | 1 | active-high, synchronous |
| pixel_ce | out | 1 | 1-cycle pulse every 4 clocks (25 MHz) |
| pixel_x, pixel_y | out | 10 | 0..799, 0..524 |
| video_on | out | 1 | high when x < 640 and y < 480 |
| hsync, vsync | out | 1 | active low (x 656..751, y 490..491) |
| frame_tick | out | 1 | 1-cycle pulse at the last pixel of each frame |

`pong_renderer` (rtl/pong_renderer.v) is combinational, so rgb lines up with hsync/vsync.

| Port | Dir | Width | Notes |
|---|---|---|---|
| pixel_x, pixel_y, video_on | in | 10, 10, 1 | from vga_timing |
| p1_y, p2_y | in | 10 | top edge of each 8x64 paddle |
| ball_x, ball_y | in | signed 11 | top-left of the 8x8 ball (matches ball_engine) |
| score1, score2 | in | 4 | 0..15, drawn as 1 or 2 digits |
| rgb | out | 12 | {R[3:0], G[3:0], B[3:0]}, 0 when video_on = 0 |

The paddle x positions (24, 608) and sizes match Member 3's ball_engine parameters.
`TEST_PATTERN = 1` draws 8 colour bars for the first monitor test.

## How to run

```powershell
iverilog -Wall -o simulation/tb_vga_timing.vvp simulation/tb_vga_timing.v rtl/vga_timing.v
vvp simulation/tb_vga_timing.vvp          # add +dump for a short VCD

iverilog -Wall -o simulation/tb_pong_renderer.vvp simulation/tb_pong_renderer.v rtl/pong_renderer.v
vvp simulation/tb_pong_renderer.vvp       # also writes two .ppm frames
```

## Results (Icarus Verilog)

| Test | Expected | Actual |
|---|---|---|
| pixel_ce spacing | every 4 clocks | pass |
| pixel_x / pixel_y wrap | 799 -> 0, 524 -> 0 | pass |
| hsync low | x 656..751 (96 px) | pass |
| vsync low | y 490..491 | pass |
| active pixels per frame | 307200 | 307200 |
| frame_tick | once per 1,680,000 clocks (16.8 ms, ~59.5 Hz) | pass |
| Renderer blanking | rgb = 0 when video_on = 0 | pass |
| Paddle, ball, line, score edges | 57 pixel checks | 57/57 pass |

Rendered frames from the testbench:

![Test pattern](../docs/images/render_test_pattern.png)
![Game frame](../docs/images/render_game.png)

## Known limitations

- Not yet tested on the real monitor. 25 MHz is slightly below the 25.175 MHz standard, and most monitors accept it.
- Reset polarity and board variant (50T or 100T) still need confirmation from Member 1.
- No XDC pin assignments yet.
