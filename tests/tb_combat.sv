`timescale 1ns/1ps
module tb_combat;
    reg clk=0; always #5 clk=~clk;
    reg reset=1, play=1, step_mode=1, step_key=0;
    reg r1=0,l1=0,a1=0,r2=0,l2=0,a2=0,hurt=0,hit=0;
    reg [9:0] h=0,v=0;
    wire [7:0] red,green,blue;
    wire [2:0] hp1,hp2;
    wire ended,w1,w2;
    image_2player #(.start_x_P1_initial(100),.start_x_P2_initial(240),.MOVE_SPEED_DIVIDER(4)) dut(
        .clk(clk),.reset_round(reset),.play_enable(play),.single_step_mode(step_mode),.key_step_trigger(step_key),
        .right_move_p1(r1),.left_move_p1(l1),.attack_move_p1(a1),.right_move_p2(r2),.left_move_p2(l2),.attack_move_p2(a2),
        .hurt_box_en(hurt),.hit_box_en(hit),.h_count(h),.v_count(v),.o_red(red),.o_green(green),.o_blue(blue),
        .player_1_health(hp1),.player_2_health(hp2),.game_ended(ended),.p1_has_won(w1),.p2_has_won(w2));
    task wait_cycles(input integer n); begin repeat(n) @(negedge clk); end endtask
    task advance; begin
        wait_cycles(4); step_key=1; wait_cycles(5); step_key=0; wait_cycles(5);
    end endtask
    task round_reset; begin
        reset=1; play=1; r1=0;l1=0;a1=0;r2=0;l2=0;a2=0;step_key=0;step_mode=1;
        wait_cycles(5); reset=0; wait_cycles(5);
        if(hp1!==3 || hp2!==3 || ended!==0 || dut.hud_frame_sel_1s!==7 || dut.hud_frame_sel_2s!==7) $fatal(1,"Round reset");
    end endtask
    task normal1(input bit blocking);
        integer j;
        begin
            a1=1;advance();a1=0;
            if(dut.fsm_state_p1!==1) $fatal(1,"Normal startup");
            for(j=0;j<5;j=j+1) advance();
            if(dut.fsm_state_p1!==2) $fatal(1,"Normal active");
            r2=blocking; advance(); r2=0;
            if(dut.fsm_state_p1!==2) $fatal(1,"Active duration");
            advance();
            if(!ended && dut.fsm_state_p1!==3) $fatal(1,"Recovery");
            for(j=0;j<18;j=j+1) advance();
        end
    endtask
    integer j;
    initial begin
        round_reset();
        r1=1;wait_cycles(20);
        if(dut.sprite_x1!==100) $fatal(1,"Manual mode advanced without a button");
        advance();r1=0;
        if(dut.sprite_x1!==103) $fatal(1,"Manual movement");
        round_reset();
        // Debug overlay at the edge of the idle hurtbox.
        hurt=1;h=100;v=320;wait_cycles(6);
        if({red,green,blue}!==24'h808080) $fatal(1,"Hurtbox overlay");
        hurt=0;h=0;v=0;wait_cycles(5);
        // The attacking rectangle ends exactly at x=277; touching is not a hit.
        dut.right_anchor_p2=374;
        normal1(0);
        if(hp2!==3) $fatal(1,"Touching edge must miss");
        round_reset();
        // Test contact at an arbitrary raster coordinate (not in either sprite).
        h=0;v=0;normal1(0);
        if(hp2!==2 || hp1!==3) $fatal(1,"Normal attack damage / repeated damage");
        normal1(0);if(hp2!==1) $fatal(1,"Second attack");
        normal1(0);if(hp2!==0 || ended!==1 || w1!==1 || w2!==0) $fatal(1,"P1 win");
        round_reset();
        // Shields absorb exactly one attack until exhausted.
        for(j=0;j<3;j=j+1) begin
            normal1(1);
            if(hp2!==3 || dut.hud_frame_sel_2s!==(6-j)) $fatal(1,"Shield %0d",j);
        end
        normal1(1);if(hp2!==2 || dut.hud_frame_sel_2s!==4) $fatal(1,"Exhausted shields");
        round_reset();
        // Directional attack at close range and a red hitbox pixel.
        r1=1;repeat(10) advance();r1=0;
        a1=1;r1=1;advance();a1=0;r1=0;
        if(dut.fsm_state_p1!==5) $fatal(1,"Directional startup");
        repeat(4) advance();
        if(dut.fsm_state_p1!==6) $fatal(1,"Directional active");
        hit=1;h=151;v=378;wait_cycles(5);
        if({red,green,blue}!==24'hff0000) $fatal(1,"Hitbox overlay");
        hit=0;advance();
        if(hp2!==2) $fatal(1,"Directional hit");
        round_reset();
        // Mirrored Player 2 normal attack.
        a2=1;advance();a2=0;repeat(5) advance();advance();
        if(hp1!==2 || hp2!==3) $fatal(1,"P2 damage");
        round_reset();
        // Free-running movement uses the divider; pause prevents motion.
        step_mode=0;r1=1;wait_cycles(20);
        if(dut.sprite_x1<=100) $fatal(1,"Smooth movement");
        play=0;wait_cycles(10);j=dut.sprite_x1;wait_cycles(20);
        if(dut.sprite_x1!==j) $fatal(1,"Pause gating");
        $display("PASS: combat, movement, timing, hit/miss, shields, win, reset and debug pixels"); $finish;
    end
    initial begin #2000000; $fatal(1,"Combat watchdog"); end
endmodule
