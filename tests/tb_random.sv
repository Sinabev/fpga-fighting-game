`timescale 1ns/1ps
module tb_random;
    reg clk=0;always #5 clk=~clk;
    reg reset=1,en=1,manual=0,key=0;
    wire l,r,a;
    random_opponent #(.ACTION_TICKS(1)) dut(clk,reset,en,manual,key,l,r,a);
    reg [65535:0] seen=0;
    reg [7:0] actions=0;
    reg [15:0] held;
    integer i;
    initial begin
        repeat(3) @(negedge clk);reset=0;
        for(i=0;i<65535;i=i+1) begin
            if(dut.lfsr==0 || seen[dut.lfsr]) $fatal(1,"LFSR period");
            seen[dut.lfsr]=1;
            @(negedge clk);
            if(l && r) $fatal(1,"Contradictory inputs");
            actions[{l,r,a}]=1;
        end
        if(dut.lfsr!==16'hace1 || actions!==8'b00111111) $fatal(1,"LFSR coverage: %b",actions);
        manual=1;held=dut.lfsr;repeat(10) @(negedge clk);
        if(dut.lfsr!==held) $fatal(1,"Manual hold");
        key=1;repeat(10) @(negedge clk);if(dut.lfsr===held) $fatal(1,"Manual decision");
        held=dut.lfsr;repeat(10) @(negedge clk);if(dut.lfsr!==held) $fatal(1,"Repeated held key");
        en=0;repeat(2) @(negedge clk);if({l,r,a}!==0) $fatal(1,"Disable controls");
        reset=1;repeat(2) @(negedge clk);if(dut.lfsr!==16'hace1) $fatal(1,"Reset seed");
        $display("PASS: 65,535 unique LFSR states and all six command combinations");$finish;
    end
endmodule
