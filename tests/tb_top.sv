`timescale 1ns/1ps
module tb_top;
    reg clock=0;always #5 clock=~clock;
    reg [3:0] key=4'hf;
    reg [9:0] sw=0;
    wire [35:0] gpio;
    reg [2:0] p2=3'b111;
    assign gpio[5:3]=p2;
    wire [9:0] led;
    wire [7:0] r,g,b;
    wire hs,vs,vc,blank,sync;
    wire [6:0] h0,h1,h2,h3,h4,h5;
    EE314VGA #(.TICKS_PER_SECOND(12),.RANDOM_ACTION_TICKS(4)) dut(
        .CLOCK_50(clock),.KEY(key),.SW(sw),.GPIO(gpio),.LEDR(led),.VGA_R(r),.VGA_G(g),.VGA_B(b),
        .VGA_HS(hs),.VGA_VS(vs),.VGA_CLK(vc),.VGA_BLANK_N(blank),.VGA_SYNC_N(sync),
        .HEX0(h0),.HEX1(h1),.HEX2(h2),.HEX3(h3),.HEX4(h4),.HEX5(h5));
    task cycles(input integer n);begin repeat(n) @(negedge vc);end endtask
    task press_start;begin key[1]=0;cycles(5);key[1]=1;cycles(5);end endtask
    task start_round(input bit mode);begin
        sw[0]=mode;cycles(10);press_start();
        wait(dut.state==1);@(negedge vc);
        if(dut.two_player!==mode || dut.seconds!==0 || dut.hp1!==3 || dut.hp2!==3 || led!==10'b1110000111) $fatal(1,"Start round %0d",mode);
        cycles(24);if(dut.seconds!==2) $fatal(1,"Elapsed timer");
    end endtask
    task end_round(input bit p1_wins);begin
        // Inject a terminal health value to isolate top-level mode routing.
        if(p1_wins) force dut.battle.hud_frame_sel_2h=0;
        else force dut.battle.hud_frame_sel_1h=0;
        wait(dut.state==2);@(negedge vc);
        if(dut.p1_won!==p1_wins || dut.p2_won===p1_wins || h5!==7'b0001100) $fatal(1,"Winner integration");
        cycles(30); if(dut.seconds!==dut.final_seconds) $fatal(1,"Final timer");
        if(p1_wins) release dut.battle.hud_frame_sel_2h;
        else release dut.battle.hud_frame_sel_1h;
        press_start();wait(dut.state==0);cycles(8);
        if(dut.hp1!==3 || dut.hp2!==3 || dut.ended!==0) $fatal(1,"Restart");
    end endtask
    integer x;
    initial begin
        sw[1]=1;cycles(10);
        start_round(1);
        p2[0]=0;cycles(5);key[0]=0;cycles(6);key[0]=1;cycles(6);p2=7;
        if(dut.battle.sprite_x_p2!==530) $fatal(1,"GPIO player 2 control");
        end_round(1);
        sw[1]=0;cycles(5);start_round(0);
        if(dut.opponent.lfsr===16'hace1) $fatal(1,"Random generator not running");
        p2=0;cycles(10);
        if(dut.battle.right_move_p2!==dut.random_right || dut.battle.left_move_p2!==dut.random_left || dut.battle.attack_move_p2!==dut.random_attack) $fatal(1,"GPIO must not override random player");
        p2=7;cycles(1300);
        if(dut.seconds!==99) $fatal(1,"Timer saturation");
        end_round(0);
        start_round(1);
        $display("PASS: menu, both control routes, elapsed timer, winner and rematch");$finish;
    end
    initial begin #2000000;$fatal(1,"Top watchdog");end
endmodule
