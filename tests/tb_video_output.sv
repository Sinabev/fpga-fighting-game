`timescale 1ns/1ps
module tb_video_output;
    reg clock=0; always #10 clock=~clock;
    reg [3:0] key=4'hf;
    reg [9:0] sw=0;
    wire [35:0] gpio;
    assign gpio[5:3]=3'b111;
    wire [7:0] r,g,b;
    wire hs,vs,vc,blank,sync;
    EE314VGA #(.TICKS_PER_SECOND(100000),.RANDOM_ACTION_TICKS(100000)) dut(
        .CLOCK_50(clock),.KEY(key),.SW(sw),.GPIO(gpio),.VGA_R(r),.VGA_G(g),.VGA_B(b),
        .VGA_HS(hs),.VGA_VS(vs),.VGA_CLK(vc),.VGA_BLANK_N(blank),.VGA_SYNC_N(sync));
    reg [2:0] title_rom[0:62999], p1sel[0:9999],p2unsel[0:9999], idle1[0:15519],idle2[0:15519],hearts[0:8623],shields[0:8623];
    initial begin
        $readmemh("menu_sprites/menu_title.txt",title_rom);
        $readmemh("menu_sprites/P1selected.txt",p1sel);
        $readmemh("menu_sprites/P2_not_selected.txt",p2unsel);
        $readmemh("ss_images/ss_idle_1.txt",idle1);
        $readmemh("ss_images/ss_idle_2.txt",idle2);
        $readmemh("hearts_and_shields/heart_3.txt",hearts);
        $readmemh("hearts_and_shields/shield_3.txt",shields);
    end
    integer x1=0,y1=0,x2=0,y2=0;
    always @(posedge vc) begin
        x1<=dut.h_count; y1<=dut.v_count;
        x2<=x1; y2<=y1;
    end
    function [23:0] rgb(input [2:0] p);
        rgb = p==7 ? 24'he6fff7 : {{8{p[0]}},{8{p[1]}},{8{p[2]}}};
    endfunction
    task scan(input integer mode);
        integer i,x,y,vis,hlo,vlo,checked,ink;
        reg [23:0] expected;
        begin
            vis=0;hlo=0;vlo=0;checked=0;ink=0;
            // Start at the delayed output coordinate origin.
            @(negedge vc); while(x2!=0 || y2!=0) @(negedge vc);
            for(i=0;i<420000;i=i+1) begin
                x=x2;y=y2;
                if(x!==i%800 || y!==i/800) $fatal(1,"Delayed raster coordinate");
                if(blank!==((x<640)&&(y<480)) || hs!==!(x>=656 && x<752) || vs!==!(y>=490 && y<492)) $fatal(1,"Top output sync/blank at %d,%d",x,y);
                if(!hs)hlo=hlo+1;if(!vs)vlo=vlo+1;
                if(blank) begin
                    vis=vis+1;
                    if((^{r,g,b})===1'bx) $fatal(1,"Undefined RGB at %d,%d",x,y);
                    expected=24'he6fff7;
                    if(mode==0) begin
                        if(x>=170&&x<470&&y>=30&&y<240) expected=rgb(title_rom[(y-30)*300+x-170]);
                        else if(x>=170&&x<270&&y>=280&&y<380) expected=rgb(p1sel[(y-280)*100+x-170]);
                        else if(x>=370&&x<470&&y>=280&&y<380) expected=rgb(p2unsel[(y-280)*100+x-370]);
                    end else begin
                        if(x>=10&&x<107&&y>=320) expected=rgb(idle1[(y-320)*97+x-10]);
                        else if(x>=533&&x<630&&y>=320) expected=rgb(idle2[(y-320)*97+x-533]);
                        else if(x>=10&&x<206&&y>=5&&y<49) expected=rgb(hearts[(y-5)*196+x-10]);
                        else if(x>=400&&x<596&&y>=5&&y<49) expected=rgb(hearts[(y-5)*196+x-400]);
                        else if(x>=10&&x<206&&y>=60&&y<104) expected=rgb(shields[(y-60)*196+x-10]);
                        else if(x>=400&&x<596&&y>=60&&y<104) expected=rgb(shields[(y-60)*196+x-400]);
                    end
                    // The running timer changes during the scan; validate its known RGB separately.
                    if(mode!=0 && x>=300&&x<340&&y>=10&&y<34) begin
                        if({r,g,b}!==24'he6fff7 && {r,g,b}!==24'h000000) $fatal(1,"Timer color");
                    end else begin
                        if({r,g,b}!==expected) $fatal(1,"Frame %d RGB at %d,%d expected %h got %h",mode,x,y,expected,{r,g,b});
                        checked=checked+1;
                    end
                    if({r,g,b}!=24'he6fff7) ink=ink+1;
                end
                @(negedge vc);
            end
            if(vis!=307200||hlo!=50400||vlo!=1600||ink<1000) $fatal(1,"Top frame totals");
            $display("PASS: top-level frame %0d, 420000 raster positions, %0d exact ROM/background RGB comparisons, %0d visible non-background pixels",mode,checked,ink);
        end
    endtask
    initial begin
        repeat(10) @(negedge vc); scan(0);
        // Single-player manual mode: bot does not change until a step occurs.
        sw[1]=1; repeat(10) @(negedge vc);
        key[1]=0;repeat(8) @(negedge vc);key[1]=1;
        wait(dut.state==1);repeat(10) @(negedge vc); scan(1);
        if(dut.two_player!==0 || dut.hp1!==3 || dut.hp2!==3) $fatal(1,"Idle match changed");
        $finish;
    end
    initial begin #200000000;$fatal(1,"Video watchdog");end
endmodule
