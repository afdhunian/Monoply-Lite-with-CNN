`timescale 1ns/1ps

module tb_two_dice_zero;
    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg wr_en1 = 0;
    reg wr_en2 = 0;
    reg [9:0] wr_addr = 0;
    reg [7:0] pixel1 = 0;
    reg [7:0] pixel2 = 0;
    wire busy;
    wire done;
    wire [2:0] dice1;
    wire [2:0] dice2;
    wire [3:0] dice_sum;

    always #5 clk = ~clk;

    two_dice_top dut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .wr_en1(wr_en1), .wr_en2(wr_en2), .wr_addr(wr_addr),
        .pixel1(pixel1), .pixel2(pixel2),
        .busy(busy), .done(done),
        .dice1(dice1), .dice2(dice2), .dice_sum(dice_sum),
        .dice1_status(), .dice2_status()
    );

    integer i;
    integer cycle_count;
    initial begin
        #20;
        rst_n = 1;

        for (i = 0; i < 1024; i = i + 1) begin
            @(negedge clk);
            wr_en1 = 1;
            wr_en2 = 1;
            wr_addr = i[9:0];
            pixel1 = 8'd0;
            pixel2 = 8'd0;
        end
        @(negedge clk);
        wr_en1 = 0;
        wr_en2 = 0;

        start = 1;
        @(negedge clk);
        start = 0;

        cycle_count = 0;
        repeat (6000000) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            if (done) begin
                $display("PASS: two_dice done; dice1=%0d dice2=%0d sum=%0d",
                    dice1 + 1, dice2 + 1, dice_sum);
                $finish;
            end
        end
        $fatal(1, "FAIL: two_dice_top did not finish within timeout");
    end
endmodule
