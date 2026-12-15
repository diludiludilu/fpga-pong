# FPGA-Based VGA Pong Game

EC5202 – Digital System Design with HDL | Group 30  
Department of Computer Engineering, University of Ruhuna

A two-player Pong game implemented in Verilog HDL on a Digilent Nexys A7-100T FPGA. The design generates VGA video, reads onboard pushbuttons, moves the paddles and ball, detects collisions, keeps score, and controls match state.

## Hardware and tools

| Item | Value |
|---|---|
| Board | Digilent Nexys A7-100T (Artix-7) |
| FPGA part | `xc7a100tcsg324-1` |
| HDL / tool | Verilog / Vivado 2026.1 |
| System clock | 100 MHz (10 ns) |
| Pixel enable rate | 25 MHz |
| VGA | 640 × 480 active, 800 × 525 total, approximately 59.52 Hz |
| RGB | 12 bits (4 bits per channel) |
| Winning score | 5 |

## Game controls

| Onboard control | Function |
|---|---|
| LEFT | Player 1 up |
| DOWN | Player 1 down |
| UP | Player 2 up |
| RIGHT | Player 2 down |
| CENTER | Start, pause, resume or restart |
| SW0 | Active-high system reset |

After game over, press CENTER once to reset the match to READY and again to start. Turn SW0 off after resetting. The winner is determined by the score; the current renderer does not draw a separate winner message.

## Architecture and contributions

<img width="2884" height="5832" alt="diludiludilu-fpga-pong-diagram" src="https://github.com/user-attachments/assets/762b3484-09c6-4c67-ae2c-3f1b291e9428" />


| Member | Modules / responsibility | Task |
|---|---|---|
| Dilsan P. | `pong_top`, constraints, integration, FPGA implementation | [#1](https://github.com/diludiludilu/fpga-pong/issues/1) |
| Kumaranayaka K.I.S | `vga_timing`, `pong_renderer` | [#2](https://github.com/diludiludilu/fpga-pong/issues/2) |
| Hirukshanan L. | `ball_engine`, collisions and scoring | [#3](https://github.com/diludiludilu/fpga-pong/issues/3) |
| Yapa Y.M.S.N. | `input_conditioner`, `paddle_controller`, `game_controller` | [#4](https://github.com/diludiludilu/fpga-pong/issues/4) |

The sequential logic uses one 100 MHz clock. Pixel and frame enables control updates; ball and paddle positions update once per frame while gameplay is active. Graphics are generated combinationally without a framebuffer.

## Build and run

1. Clone this repository and open Vivado 2026.1.
2. Create an RTL project for `xc7a100tcsg324-1`.
3. Add all seven Verilog files from [rtl/](rtl/) and set `pong_top` as the design top.
4. Add [constraints/nexys_a7.xdc](constraints/nexys_a7.xdc). Add [simulation/](simulation/) testbenches as simulation sources and select the desired simulation top.
5. Run behavioral simulation, synthesis, implementation and bitstream generation.
6. Connect the Nexys A7-100T via USB-JTAG and attach a VGA monitor. In Hardware Manager, open the target and program the generated bitstream.
7. Reset with SW0, release reset, and press CENTER to start.

See [setup instructions](docs/GETTING_STARTED.md) and [architecture](docs/ARCHITECTURE.md).

## Bit-width optimization candidate

This branch narrows paddle Y to 9 unsigned bits (0–416), ball Y to 10 signed bits (including wall-crossing calculations), and the velocity registers to widths derived from their speed constants (4 and 3 signed bits at the default speeds). Score storage is sized from `WIN_SCORE` (3 bits for five points), with the existing 4-bit external score interface retained for thresholds up to 15. The VGA counters remain 10 bits and the ball X coordinate remains 11 signed bits. These changes target the existing 640 × 480 design; changes to resolution or maximum speed require renewed range analysis. The results below refer to the original hardware-tested implementation, not this optimization candidate. Fresh simulation, synthesis, implementation and board tests are required before promotion to `main`.

## Verification and implementation results (baseline)

The uploaded Vivado hardware project was built and programmed successfully. The team reported 10/10 physical tests passed, covering both paddle controls, wall/paddle collisions, both players scoring and winning, pause/resume, restart and reset.

| Metric | Archived result |
|---|---|
| Setup slack (WNS) | +0.652 ns |
| Hold slack (WHS) | +0.152 ns |
| LUTs | 375 synthesized / 374 placed (approximately 0.59%) |
| Registers | 206 |
| BRAM / DSP | 0 / 0 |
| Estimated on-chip power | 0.102 W (tool estimate, not measured) |

The internal timing requirements were met; external I/O delay methodology warnings were noted. Six module testbenches and two integration testbenches are included. Earlier integration simulations passed, but the archived full-match regression reported `FAIL: Paddle movement` at 450 ns. The top-level testbench stimuli have been updated to the final mapping; fresh passing integration and full-match logs have not been supplied. See [simulation status](simulation/README.md).

[Hardware demonstration videos](https://drive.google.com/drive/folders/1z5YC36GuKotLDgcLKBq7HurftmK0Oh6o) (access depends on Drive permissions).

## Repository structure

- [rtl/](rtl/): seven synthesizable Verilog modules
- [constraints/](constraints/): board pin and clock constraints
- [simulation/](simulation/): eight testbenches and verification notes
- [docs/](docs/): architecture, setup and original project plan

The original [project plan](docs/PROJECT_PLAN.md) records the planning-stage targets. See [CONTRIBUTING.md](CONTRIBUTING.md) for the team's contribution workflow. Generated Vivado files and licenses are not tracked.
