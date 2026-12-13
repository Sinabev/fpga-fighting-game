module random_opponent #(
    parameter ACTION_TICKS=5_000_000,
    parameter [15:0] SEED=16'hACE1
)(input clk, reset_round, enable, single_step, step_button,
  output reg left=0, right=0, attack=0);
reg [15:0] lfsr=SEED;
reg [31:0] ticks=0;
reg step_meta=0, step_sync=0, step_prev=0;
wire feedback=lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10];
wire step_event=step_sync && !step_prev;
// Hold the action between decisions. One manual step advances the action sequence.
always @(posedge clk) begin
    step_meta<=step_button; step_sync<=step_meta; step_prev<=step_sync;
    if(reset_round || !enable) begin
        ticks<=0; {left,right,attack}<=0;
        if(reset_round) lfsr<=SEED;
    end else if((single_step && step_event) || (!single_step && ticks==ACTION_TICKS-1)) begin
        ticks<=0;
        lfsr<={lfsr[14:0],feedback};
        case(lfsr[2:0])
            0,1,2: {left,right,attack}<=3'b100;
            3:     {left,right,attack}<=3'b010;
            4:     {left,right,attack}<=3'b001;
            5:     {left,right,attack}<=3'b101;
            6:     {left,right,attack}<=3'b011;
            7:     {left,right,attack}<=3'b000;
        endcase
    end else if(!single_step) ticks<=ticks+1'b1;
end
endmodule
