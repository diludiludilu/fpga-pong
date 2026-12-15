# Simulation files

Add these as Vivado simulation sources; select one testbench as the simulation top at a time.

| Testbench | Scope |
|---|---|
| tb_vga_timing.v | Pixel enable, counters, sync and blanking |
| tb_pong_renderer.v | Object and score rendering |
| tb_input_conditioner.v | Button synchronization, debounce and press pulses |
| tb_paddle_controller.v | Paddle movement and boundaries |
| tb_ball_engine.v | Ball movement, collisions, scoring |
| tb_game_controller.v | State transitions and game enables |
| tb_pong_top.v | Complete system integration, using real frame timing |
| tb_pong_match.v | Accelerated full-match verification for both winners and restart |

## Verification status

The bit-width optimization candidate updates the affected testbench interfaces and expected-value literals. No new Vivado simulation, synthesis, or hardware result has been recorded for this candidate. Retest all eight benches and compare utilization/timing against the baseline before merging.

Earlier module and integration testing was recorded by the team. The hardware team reported ten successful physical test cases on the Nexys A7-100T.

The archived full-match simulator log reported `PASS: Match started`, followed by `FAIL: Paddle movement` at 450 ns (tb_pong_match.v, line 96). The final top-level mapping was changed to LEFT/DOWN for Player 1 and UP/RIGHT for Player 2. The system integration testbench now uses LEFT and RIGHT to exercise independent paddle movement. The full-match test already uses UP and LEFT together; its failure is not established to be caused by the remapping.

Run both integration testbenches again in Vivado and save the actual logs before marking final regression verification complete. No fresh passing regression result has been supplied. The physical tests and timing reports do not replace simulation results.

See [ball engine notes](ball_engine.md) and [VGA/renderer notes](vga_renderer.md) for earlier module evidence.
