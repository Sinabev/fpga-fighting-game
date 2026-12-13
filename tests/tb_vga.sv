`timescale 1ns/1ps
module tb_vga;
    reg clock=0;always #5 clock=~clock;
    wire div,vc,hs,vs,blank,sync;
    wire [9:0] h,v;
    vga_timing dut(clock,div,vc,hs,vs,blank,sync,h,v);
    integer i,h0,v0,low_h=0,low_v=0,visible=0;
    initial begin
        @(negedge vc);
        for(i=0;i<800*525;i=i+1) begin
            h0=h;v0=v; if(blank) visible=visible+1;
            @(negedge vc);
            if(h!==(h0==799?0:h0+1) || v!==(h0==799?(v0==524?0:v0+1):v0)) $fatal(1,"Counter rollover");
            if(hs!==!(h0>=656 && h0<752) || vs!==!(v0>=490 && v0<492)) $fatal(1,"Sync interval");
            if(!hs)low_h=low_h+1;if(!vs)low_v=low_v+1;
            if(blank!==((h<640)&&(v<480)))$fatal(1,"Blanking");
        end
        if(low_h!==50400 || low_v!==1600 || visible!==307200) $fatal(1,"VGA totals");
        $display("PASS: 420,000 pixels, sync pulse widths and visible area");$finish;
    end
endmodule
