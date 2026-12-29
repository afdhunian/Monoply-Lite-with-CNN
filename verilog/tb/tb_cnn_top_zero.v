`timescale 1ns/1ps

module tb_cnn_top_zero;
    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg wr_en = 0;
    reg [9:0] wr_addr = 0;
    reg [7:0] pixel_in = 0;
    wire busy;
    wire done;
    wire [2:0] class_index;
    wire signed [31:0] logit0;
    wire signed [31:0] logit1;
    wire signed [31:0] logit2;
    wire signed [31:0] logit3;
    wire signed [31:0] logit4;
    wire signed [31:0] logit5;
    wire [31:0] margin;

    always #5 clk = ~clk;

    cnn_top dut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .wr_en(wr_en), .wr_addr(wr_addr), .pixel_in(pixel_in),
        .busy(busy), .done(done), .class_index(class_index),
        .logit0(logit0), .logit1(logit1), .logit2(logit2),
        .logit3(logit3), .logit4(logit4), .logit5(logit5),
        .margin(margin)
    );

    integer i;
    integer cycle_count;
    initial begin
        #20;
        rst_n = 1;

        for (i = 0; i < 1024; i = i + 1) begin
            @(negedge clk);
            wr_en = 1;
            wr_addr = i[9:0];
            pixel_in = 8'd0;
        end
        @(negedge clk);
        wr_en = 0;

        start = 1;
        @(negedge clk);
        start = 0;

        cycle_count = 0;
        repeat (3000000) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            if ((cycle_count % 100000) == 0)
                $display("DEBUG: cycle=%0d state=%0d busy=%0b", cycle_count, dut.state, busy);
            if (done) begin
                $display("PASS: cnn_top done; class_index=%0d logits=%0d,%0d,%0d,%0d,%0d,%0d margin=%0d",
                    class_index, logit0, logit1, logit2, logit3, logit4, logit5, margin);
                $display("DEBUG_DATA conv1[0]=%0d pool1[0]=%0d conv2[0]=%0d pool2[0]=%0d conv3[0]=%0d dense_feature=%0d dense_weight=%h dense_bias=%h dense0_acc=%0d dense_product=%0d",
                    dut.conv1_bank0[0], dut.pool1_mem[0], dut.conv2_bank0[0], dut.pool2_mem[0],
                    dut.conv3_mem[0], dut.conv3_q, dut.dense_weight_data,
                    dut.dense_bias_data, dut.dense0_acc, dut.dense_product);
                $display("DEBUG_C3 acc=%0d acc_next=%0d quant=%0d activation=%0d weight=%h",
                    dut.conv3_acc, dut.c3_acc_next, dut.c3_quant_result,
                    dut.c3_activation, dut.c3_weight_data);
                $display("DEBUG_C1 acc=%0d acc_next=%0d quant=%0d activation=%0d weight=%h bias=%h",
                    dut.conv1_acc, dut.c1_acc_next, dut.c1_quant_result,
                    dut.c1_activation, dut.c1_weight_data, dut.c1_bias_data);
                $finish;
            end
        end

        $fatal(1, "FAIL: cnn_top did not finish within timeout");
    end
endmodule
