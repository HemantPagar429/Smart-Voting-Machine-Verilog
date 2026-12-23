`timescale 1ns/1ps
module smart_voting_machine (
    input clk,
    input rst,
    input [3:0] candidate,
    input [1:0] sel,
    input en_global,
    output [7:0] count,
    output max_vote
);
    wire mux_out;
    wire [3:0] decoder_out;
    wire [3:0] register_out;

    mux4to1 M1 (.d(candidate), .sel(sel), .y(mux_out));
    decoder2to4 D1 (.sel(sel), .en(mux_out & en_global), .y(decoder_out));
    vote_register R1 (.clk(clk), .rst(rst), .d(decoder_out), .q(register_out));
    vote_counter C1 (.clk(clk), .rst(rst), .vote(register_out),
                     .count(count), .max_vote(max_vote));
endmodule
