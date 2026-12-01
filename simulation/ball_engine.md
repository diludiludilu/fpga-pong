# Member 3 milestone 4

The 8 by 8 ball starts at (316, 236) in the 640 by 480 playfield.
The signed 11-bit outputs represent the ball's top-left corner.
An active-high synchronous reset returns it to the centre.
While the game is active, each frame tick moves X by 4 and Y by 3
in their current directions.

At the top (Y = 0) or bottom (Y = 472), the ball stops at the wall
and vertical velocity reverses for the next frame.

The proposed paddles are 8 by 64 pixels, with left-edge X positions 24
and 608. The 10-bit inputs `p1_y` and `p2_y` give their top edges.
Confirm these dimensions and positions with the renderer and paddle
owners before integration.

When the ball reaches or crosses an inward paddle face and its next
vertical span overlaps the paddle, the ball stops at that face and
horizontal velocity reverses. If the spans only touch, the ball
continues past the paddle.

A point is awarded when the ball has fully exited the playfield.
Player 2 scores at X = -8 or lower, and Player 1 scores at X = 640
or higher. X is signed so the ball can be partly visible on the left
before it scores. The 4-bit score outputs update on the scoring frame.
The corresponding point output is high for one system clock cycle.
On that frame the ball returns to (316, 236) and prepares to serve
downward toward the player who missed. Reset clears both scores.

Run from the repository root.

```powershell
iverilog -g2012 -Wall -s tb_ball_engine -o ball_test.vvp rtl/ball_engine.v simulation/tb_ball_engine.v
vvp ball_test.vvp
```

The testbench covers frame gating, pause and resume, wall and paddle
bounces, an edge-touch miss, both scoring boundaries, a one-clock point
pulse, and the serve after a point. Winning score, match-over, and
display integration are pending.
