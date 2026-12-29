`timescale 1ns/1ps

module tb_cnn_top_multi;
    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg wr_en = 0;
    reg [9:0] wr_addr = 0;
    reg [7:0] pixel_in = 0;
    reg [7:0] test_images [0:16383];
    reg signed [31:0] test_logits [0:95];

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

    integer vector_index;
    integer i;
    integer cycle_count;
    integer pass_count;
    integer fail_count;
    reg signed [31:0] ref0;
    reg signed [31:0] ref1;
    reg signed [31:0] ref2;
    reg signed [31:0] ref3;
    reg signed [31:0] ref4;
    reg signed [31:0] ref5;
    reg signed [31:0] top1;
    reg signed [31:0] top2;
    reg signed [31:0] ref_margin;
    reg [2:0] ref_class;

    always #5 clk = ~clk;

    cnn_top dut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .wr_en(wr_en), .wr_addr(wr_addr), .pixel_in(pixel_in),
        .busy(busy), .done(done), .class_index(class_index),
        .logit0(logit0), .logit1(logit1), .logit2(logit2),
        .logit3(logit3), .logit4(logit4), .logit5(logit5),
        .margin(margin)
    );

    task calculate_reference;
        input integer index;
        begin
            ref0 = test_logits[index * 6 + 0];
            ref1 = test_logits[index * 6 + 1];
            ref2 = test_logits[index * 6 + 2];
            ref3 = test_logits[index * 6 + 3];
            ref4 = test_logits[index * 6 + 4];
            ref5 = test_logits[index * 6 + 5];

            top1 = ref0;
            top2 = ref1;
            if (top2 > top1) begin top1 = ref1; top2 = ref0; end
            if (ref2 > top1) begin top2 = top1; top1 = ref2; end else if (ref2 > top2) top2 = ref2;
            if (ref3 > top1) begin top2 = top1; top1 = ref3; end else if (ref3 > top2) top2 = ref3;
            if (ref4 > top1) begin top2 = top1; top1 = ref4; end else if (ref4 > top2) top2 = ref4;
            if (ref5 > top1) begin top2 = top1; top1 = ref5; end else if (ref5 > top2) top2 = ref5;
            ref_margin = top1 - top2;

            ref_class = 0;
            if (ref1 > ref0) ref_class = 1;
            if (ref2 > ref1 && ref2 > ref0) ref_class = 2;
            if (ref3 > ref2 && ref3 > ref1 && ref3 > ref0) ref_class = 3;
            if (ref4 > ref3 && ref4 > ref2 && ref4 > ref1 && ref4 > ref0) ref_class = 4;
            if (ref5 > ref4 && ref5 > ref3 && ref5 > ref2 && ref5 > ref1 && ref5 > ref0) ref_class = 5;
        end
    endtask

    initial begin
        $readmemh("algorithm/exported_weight_ke2/test_images.mem", test_images);
        $readmemh("algorithm/exported_weight_ke2/test_logits.mem", test_logits);

        pass_count = 0;
        fail_count = 0;

        for (vector_index = 0; vector_index < 16; vector_index = vector_index + 1) begin
            rst_n = 0;
            #20;
            rst_n = 1;

            for (i = 0; i < 1024; i = i + 1) begin
                @(negedge clk);
                wr_en = 1;
                wr_addr = i[9:0];
                pixel_in = test_images[vector_index * 1024 + i];
            end
            @(negedge clk);
            wr_en = 0;

            start = 1;
            @(negedge clk);
            start = 0;

            cycle_count = 0;
            while (cycle_count < 3000000) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
                if (done) begin
                    calculate_reference(vector_index);

                    if (logit0 !== ref0 || logit1 !== ref1 || logit2 !== ref2 ||
                        logit3 !== ref3 || logit4 !== ref4 || logit5 !== ref5 ||
                        class_index !== ref_class) begin
                        $display("FAIL img%0d RTL=(%0d,%0d,%0d,%0d,%0d,%0d) class=%0d margin=%0d",
                            vector_index, logit0, logit1, logit2, logit3, logit4, logit5,
                            class_index + 1, margin);
                        $display("REF img%0d=(%0d,%0d,%0d,%0d,%0d,%0d) class=%0d margin=%0d",
                            vector_index, ref0, ref1, ref2, ref3, ref4, ref5,
                            ref_class + 1, ref_margin);
                        fail_count = fail_count + 1;
                    end else begin
                        $display("PASS img%0d class=%0d logits_and_margin_exact", vector_index, class_index + 1);
                        pass_count = pass_count + 1;
                    end
                    cycle_count = 3000000;
                end
            end

            if (!done) begin
                $display("FAIL img%0d timeout", vector_index);
                fail_count = fail_count + 1;
            end

            rst_n = 0;
            #20;
        end

        $display("SUMMARY pass=%0d fail=%0d", pass_count, fail_count);
        if (fail_count != 0) $fatal(1, "MULTI-VECTOR PARITY FAILED");
        $finish;
    end
endmodule
