# RTL source files

All seven synthesizable Verilog design modules are present:

| File | Responsibility |
|---|---|
| pong_top.v | Top-level integration and final button routing (Member 1) |
| vga_timing.v | VGA counters, pixel enable, sync and frame tick (Member 2) |
| pong_renderer.v | Combinational pixel colour and graphics (Member 2) |
| ball_engine.v | Ball movement, collisions, scoring and winner detection (Member 3) |
| input_conditioner.v | Button synchronization and debounce (Member 4) |
| paddle_controller.v | Paddle movement and boundaries (Member 4) |
| game_controller.v | Game state machine (Member 4) |

Set `pong_top` as the Vivado design top. All sequential modules use `clk100` and active-high synchronous reset. See [architecture](../docs/ARCHITECTURE.md) for the data flow, and keep testbenches in [simulation/](../simulation/).
