# FPGA constraints

[nexys_a7.xdc](nexys_a7.xdc) defines the board-level ports for the implemented Nexys A7-100T (`xc7a100tcsg324-1`) design. The XDC assigns 21 I/O bits using LVCMOS33, sets the 100 MHz clock constraint (10 ns), and configures the FPGA configuration-bank voltage.

| Board signal | Package pin | Function |
|---|---|---|
| CLK100MHZ | E3 | System clock |
| SW0 | J15 | Active-high system reset |
| BTNL | P17 | Player 1 up |
| BTND | P18 | Player 1 down |
| BTNU | M18 | Player 2 up |
| BTNR | M17 | Player 2 down |
| BTNC | N17 | Game control |
| VGA HSYNC / VSYNC | B11 / B12 | Sync outputs |

See the XDC for all 12 RGB pin assignments. The final button remapping is in `rtl/pong_top.v`, not in the physical constraints. Verify the board model before programming; do not reuse these pins for an unrelated board.
