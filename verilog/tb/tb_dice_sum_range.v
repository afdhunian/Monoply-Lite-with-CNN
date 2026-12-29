`timescale 1ns/1ps

module tb_dice_sum_range;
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

    integer value1;
    integer value2;

    two_dice_top dut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .wr_en1(wr_en1), .wr_en2(wr_en2),
        .wr_addr(wr_addr), .pixel1(pixel1), .pixel2(pixel2),
        .busy(busy), .done(done),
        .dice1(dice1), .dice2(dice2), .dice_sum(dice_sum),
        .dice1_status(), .dice2_status()
    );

    initial begin
        rst_n = 0;
        #20;
        rst_n = 1;

        for (value1 = 1; value1 <= 6; value1 = value1 + 1) begin
            for (value2 = 1; value2 <= 6; value2 = value2 + 1) begin
                dut.dice1 = value1 - 1;
                dut.dice2 = value2 - 1;
                #1;
                if (dice_sum !== value1 + value2)
                    $fatal(1, "SUM FAIL: %0d + %0d = %0d, expected %0d",
                        value1, value2, dice_sum, value1 + value2);
            end
        end

        $display("DICE SUM RANGE PASSED: 36 combinations, sums 2 through 12");
        $finish;
    end
endmodule
