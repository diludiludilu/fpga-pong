`timescale 1ns/1ps
module tb_game_controller;
 reg clk100=0, reset=1, start_pause_press=0, restart_press=0;
 reg match_over=0, winner_p2=0;
 wire game_active,paused,game_over,game_reset;
 wire [1:0] state;
 always #5 clk100=~clk100;
 game_controller dut (
    .clk100(clk100),
    .reset(reset),
    .start_pause_press(start_pause_press),
    .restart_press(restart_press),
    .match_over(match_over),
    .winner_p2(winner_p2),
    .game_active(game_active),
    .paused(paused),
    .game_over(game_over),
    .game_reset(game_reset),
    .state(state)
);
 task press_start;
 begin start_pause_press=1; @(posedge clk100); #1; start_pause_press=0; @(posedge clk100); #1; end
 endtask
 initial begin
  repeat(2) @(posedge clk100); #1; reset=0;
  if(state!==0 || game_active) $fatal(1,"READY");
  press_start(); if(state!==1 || !game_active) $fatal(1,"start");
  press_start(); if(state!==2 || game_active || !paused) $fatal(1,"pause");
  press_start(); if(state!==1 || !game_active) $fatal(1,"resume");
  match_over=1; @(posedge clk100); #1;
  if(state!==3 || !game_over || game_active) $fatal(1,"game over");
  match_over=0; restart_press=1; @(posedge clk100); #1; restart_press=0;
  if(state!==0 || !game_reset) $fatal(1,"restart pulse");
  @(posedge clk100); #1; if(game_reset) $fatal(1,"reset must be one cycle");
  $display("PASS game controller states"); $finish;
 end
endmodule
