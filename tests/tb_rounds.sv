`timescale 1ns/1ps
module tb_rounds;
    reg clock=0; always #5 clock=~clock;
    reg [3:0] key=4'hf;
    reg [9:0] sw=0;
    reg [2:0] p2=3'b111;
    wire [35:0] gpio;
    assign gpio[5:3]=p2;
    wire [9:0] led;
    wire [7:0] r,g,b;
    wire hs,vs,vc,blank,sync;
    wire [6:0] h0,h1,h2,h3,h4,h5;
    EE314VGA #(.TICKS_PER_SECOND(12),.RANDOM_ACTION_TICKS(4)) dut(
        .CLOCK_50(clock),.KEY(key),.SW(sw),.GPIO(gpio),.LEDR(led),.VGA_R(r),.VGA_G(g),.VGA_B(b),
        .VGA_HS(hs),.VGA_VS(vs),.VGA_CLK(vc),.VGA_BLANK_N(blank),.VGA_SYNC_N(sync),
        .HEX0(h0),.HEX1(h1),.HEX2(h2),.HEX3(h3),.HEX4(h4),.HEX5(h5));
    task cycles(input integer n); begin repeat(n) @(negedge vc); end endtask
    task press_start; begin key[1]=0;cycles(5);key[1]=1;cycles(5);end endtask
    task step; begin cycles(4);key[0]=0;cycles(5);key[0]=1;cycles(5);end endtask
    task start_round(input bit mode); begin
        sw[0]=mode;sw[1]=1;key=4'hf;p2=7;cycles(10);press_start();
        wait(dut.state==1);cycles(5);
        if(dut.two_player!==mode || dut.hp1!==3 || dut.hp2!==3) $fatal(1,"Initial health/mode");
    end endtask
    task finish_round; begin
        if(dut.state!==2 || !(dut.p1_won ^ dut.p2_won)) $fatal(1,"Missing winner");
        if(dut.p1_won && dut.hp2!==0 || dut.p2_won && dut.hp1!==0) $fatal(1,"Winner health");
        key=4'hf;cycles(5);press_start();wait(dut.state==0);cycles(8);
        if(dut.hp1!==3 || dut.hp2!==3 || dut.ended!==0) $fatal(1,"Round did not reset");
    end endtask
    integer i,steps;
    integer bot_actions;
    initial begin
        cycles(10); start_round(1);
        // Both players move towards the centre using only their public inputs.
        key[2]=0;p2[0]=0;
        repeat(75) step();
        key[2]=1;p2=7;
        key[1]=0;
        for(i=0;i<200 && dut.state==1;i=i+1) step();
        if(dut.p1_won!==1) $fatal(1,"Two-player match did not finish");
        $display("PASS: human-controlled match completed through KEY/GPIO (%0d attack steps)",i);
        finish_round();
        start_round(0);
        bot_actions=0;
        for(steps=0;steps<2000 && dut.state==1;steps=steps+1) begin
            // Move towards the opponent until within normal-attack range.
            if(dut.battle.sprite_x1+130<dut.battle.sprite_x_p2) begin key[2]=0;key[1]=1;end
            else begin key[2]=1;key[1]=0;end
            step();
            if(dut.random_attack)bot_actions=bot_actions+1;
        end
        if(bot_actions==0) $fatal(1,"No random attacks");
        $display("PASS: random-opponent match completed through KEY/LFSR (%0d steps, %0d random attack commands, P1/P2 health %0d/%0d)",steps,bot_actions,dut.hp1,dut.hp2);
        finish_round();$finish;
    end
    initial begin #2000000;$fatal(1,"Round watchdog");end
endmodule
