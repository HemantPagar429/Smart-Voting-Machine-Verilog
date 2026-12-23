`timescale 1ns/1ps
module tb_smart_voting_machine;
    reg clk;
    reg rst;
    reg [3:0] candidate;
    reg [1:0] sel;
    reg en_global;
    wire [7:0] count;
    wire max_vote;

    smart_voting_machine DUT (
        .clk(clk), .rst(rst), .candidate(candidate), .sel(sel),
        .en_global(en_global), .count(count), .max_vote(max_vote)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Drive on falling clock edges; check the count and one-hot path.
    task cast_vote;
        input [1:0] choice;
        input [3:0] expected_code;
        input [7:0] expected_count;
        input expected_max;
        begin
            sel = choice;
            en_global = 1;
            #1;
            if (DUT.decoder_out !== expected_code)
                $fatal(1, "Decoder failed for sel=%b", choice);
            #5;
            if (DUT.register_out !== expected_code)
                $fatal(1, "Register failed for sel=%b", choice);
            #4;
            en_global = 0;
            #20;
            if (count !== expected_count || max_vote !== expected_max)
                $fatal(1, "Vote failed: sel=%b count=%d max=%b",
                       choice, count, max_vote);
            $display("PASS: sel=%b count=%0d max_vote=%b",
                     choice, count, max_vote);
        end
    endtask

    initial begin
        $dumpfile("voting.vcd");
        $dumpvars(0, tb_smart_voting_machine);
        $monitor("Time=%0t Sel=%b Enable=%b Count=%0d Max=%b",
                 $time, sel, en_global, count, max_vote);
        rst = 1;
        candidate = 4'b1111;
        sel = 2'b00;
        en_global = 0;
        #10;
        if (count !== 8'd0 || max_vote !== 1'b0)
            $fatal(1, "Initial reset failed");
        rst = 0;
        cast_vote(2'b00, 4'b0001, 8'd1, 1'b0);
        cast_vote(2'b01, 4'b0010, 8'd2, 1'b0);
        cast_vote(2'b10, 4'b0100, 8'd3, 1'b0);
        cast_vote(2'b11, 4'b1000, 8'd4, 1'b1);
        cast_vote(2'b00, 4'b0001, 8'd4, 1'b1);
        rst = 1;
        #10;
        rst = 0;
        #20;
        if (count !== 8'd0 || max_vote !== 1'b0)
            $fatal(1, "Reset test failed");
        $display("ALL SIX TEST CASES PASSED");
        $finish;
    end
endmodule
