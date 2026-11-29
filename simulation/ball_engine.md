# Member 3 milestone 2

The 8 by 8 ball starts at (316, 236) in the 640 by 480 playfield.
The signed 11-bit outputs represent the ball's top-left corner.
An active-high synchronous reset returns it to the centre.
While the game is active, each frame tick advances X by 4 and
moves Y by 3 in the current vertical direction.

At the top (Y = 0) or bottom (Y = 472), the ball position stops at the
wall and vertical velocity reverses for the next frame. The bottom
limit leaves all 8 rows of the ball inside the playfield.

Run from the repository root.

```powershell
iverilog -g2012 -Wall -s tb_ball_engine -o ball_test.vvp rtl/ball_engine.v simulation/tb_ball_engine.v
vvp ball_test.vvp
```

The testbench checks centre reset, frame gating, pause/resume, and
that the ball reverses Y direction at both walls. Paddle collisions
and horizontal boundaries are pending.
