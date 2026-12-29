`timescale 1ns/1ps

module tb_cnn_top_img0;
    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg wr_en = 0;
    reg [9:0] wr_addr = 0;
    reg [7:0] pixel_in = 0;
    reg [7:0] test_images [0:16383];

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

    integer i;
    integer cycle_count;
    integer sum_index;
    integer rtl_conv1_sum;
    integer rtl_pool1_sum;
    integer rtl_conv2_sum;
    integer rtl_pool2_sum;
    integer rtl_conv3_sum;

    always #5 clk = ~clk;

    cnn_top dut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .wr_en(wr_en), .wr_addr(wr_addr), .pixel_in(pixel_in),
        .busy(busy), .done(done), .class_index(class_index),
        .logit0(logit0), .logit1(logit1), .logit2(logit2),
        .logit3(logit3), .logit4(logit4), .logit5(logit5),
        .margin(margin)
    );

    initial begin
        $readmemh("algorithm/exported_weight_ke2/test_images.mem", test_images);

        #20;
        rst_n = 1;

        for (i = 0; i < 1024; i = i + 1) begin
            @(negedge clk);
            wr_en = 1;
            wr_addr = i[9:0];
            pixel_in = test_images[i];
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
            if (done) begin
                $display("PASS_DONE img0 RTL class=%0d margin=%0d", class_index + 1, margin);
                $display("RTL_LOGITS %0d,%0d,%0d,%0d,%0d,%0d",
                    logit0, logit1, logit2, logit3, logit4, logit5);
                rtl_conv1_sum = 0;
                rtl_pool1_sum = 0;
                rtl_conv2_sum = 0;
                rtl_pool2_sum = 0;
                rtl_conv3_sum = 0;
                for (sum_index = 0; sum_index < 1800; sum_index = sum_index + 1)
                    rtl_conv1_sum = rtl_conv1_sum + dut.conv1_bank0[sum_index] + dut.conv1_bank1[sum_index]
                                  + dut.conv1_bank2[sum_index] + dut.conv1_bank3[sum_index];
                for (sum_index = 0; sum_index < 1800; sum_index = sum_index + 1)
                    rtl_pool1_sum = rtl_pool1_sum + dut.pool1_mem[sum_index];
                for (sum_index = 0; sum_index < 2704; sum_index = sum_index + 1) begin
                    // conv2 index = ch*169 + y*13 + x, stored in bank {y[0],x[0]} at ch*49 + (y>>1)*7 + (x>>1)
                    case ({((sum_index % 169) / 13) % 2 == 1, ((sum_index % 13) % 2) == 1})
                        2'b00: rtl_conv2_sum = rtl_conv2_sum + dut.conv2_bank0[(sum_index/169)*49 + ((sum_index%169)/13/2)*7 + (sum_index%13)/2];
                        2'b01: rtl_conv2_sum = rtl_conv2_sum + dut.conv2_bank1[(sum_index/169)*49 + ((sum_index%169)/13/2)*7 + (sum_index%13)/2];
                        2'b10: rtl_conv2_sum = rtl_conv2_sum + dut.conv2_bank2[(sum_index/169)*49 + ((sum_index%169)/13/2)*7 + (sum_index%13)/2];
                        default: rtl_conv2_sum = rtl_conv2_sum + dut.conv2_bank3[(sum_index/169)*49 + ((sum_index%169)/13/2)*7 + (sum_index%13)/2];
                    endcase
                end
                for (sum_index = 0; sum_index < 576; sum_index = sum_index + 1)
                    rtl_pool2_sum = rtl_pool2_sum + dut.pool2_mem[sum_index];
                for (sum_index = 0; sum_index < 512; sum_index = sum_index + 1)
                    rtl_conv3_sum = rtl_conv3_sum + dut.conv3_mem[sum_index];
                $display("RTL_CONV1_FIRST conv1[0,0,0]=%0d", dut.conv1_bank0[0]);
                $display("RTL_STAGE_SUM conv1=%0d pool1=%0d conv2=%0d pool2=%0d conv3=%0d",
                    rtl_conv1_sum, rtl_pool1_sum, rtl_conv2_sum, rtl_pool2_sum, rtl_conv3_sum);
                $display("REF_STAGE_SUM conv1=204418 pool1=59500 conv2=94002 pool2=32405 conv3=13359");
                $display("REF_LOGITS -204407,-99099,-52263,32271,40036,78798");
                $display("REF_CLASS=6 (zero-based index 5); LABEL=4 (zero-based index 3)");
                $finish;
            end
        end

        $fatal(1, "FAIL: img0 did not finish within timeout");
    end
endmodule
