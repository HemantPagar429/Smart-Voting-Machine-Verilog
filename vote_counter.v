`timescale 1ns/1ps
module vote_counter (
    input clk,
    input rst,
    input [3:0] vote,
    output reg [7:0] count,
    output max_vote
);
    always @(posedge clk or posedge rst) begin
        if (rst)
            count <= 8'd0;
        else if ((|vote) && !max_vote)
            count <= count + 8'd1;
    end
    assign max_vote = (count == 8'd4);
endmodule
