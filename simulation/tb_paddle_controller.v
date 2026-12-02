`timescale 1ns/1ps
module tb_paddle_controller;
 reg clk100=0, reset=1, frame_tick=0, game_active=0;
 reg p1_up=0,p1_down=0,p2_up=0,p2_down=0;
 wire [9:0] p1_y,p2_y;
 always #5 clk100=~clk100;
 paddle_controller dut (
    .clk100(clk100),
    .reset(reset),
    .frame_tick(frame_tick),
    .game_active(game_active),
    .p1_up(p1_up),
    .p1_down(p1_down),
    .p2_up(p2_up),
    .p2_down(p2_down),
    .p1_y(p1_y),
    .p2_y(p2_y)
);
 task tick;
 begin frame_tick=1; @(posedge clk100); #1; frame_tick=0; @(posedge clk100); #1; end
 endtask
 initial begin
   repeat(2) @(posedge clk100); #1; reset=0;
   if(p1_y!==208 || p2_y!==208) $fatal(1,"reset position");
   game_active=1; p1_up=1; p2_down=1; tick();
   if(p1_y!==204 || p2_y!==212) $fatal(1,"independent movement");
   p1_up=0; p2_down=0;
   // clamp top
   p1_up=1; repeat(60) tick(); p1_up=0;
   if(p1_y!==0) $fatal(1,"top boundary");
   // clamp bottom
   p1_down=1; repeat(120) tick(); p1_down=0;
   if(p1_y!==416) $fatal(1,"bottom boundary got %d",p1_y);
   game_active=0; p2_up=1; tick();
   if(p2_y!==212) $fatal(1,"must freeze inactive");
   $display("PASS paddle movement and limits"); $finish;
 end
endmodule
