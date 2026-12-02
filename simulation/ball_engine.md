# Member 3 milestone 5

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

The first player to reach `WIN_SCORE` (default 5, supported range 1 to 15)
wins. The final point still emits its pulse and centres the ball.
`match_over` then stays high and holds the position and scores until
the synchronous `reset`. While `match_over` is high, `winner_p2` is 0 for
Player 1 and 1 for Player 2. The game controller can use these outputs
for its game-over state and reset the engine to begin a new match.

Run from the repository root.

```powershell
iverilog -g2012 -Wall -s tb_ball_engine -o ball_test.vvp rtl/ball_engine.v simulation/tb_ball_engine.v
vvp ball_test.vvp
```

The testbench covers frame gating, pause and resume, wall and paddle
bounces, an edge-touch miss, both scoring boundaries, one-clock point
pulses, and the serve after a point. It also checks that either player
can win, that the scores and ball stay frozen through further frame
ticks, and that reset clears match state. Integration with the
display and game controller remains to be verified.
