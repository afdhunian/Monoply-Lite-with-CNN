`timescale 1ns/1ps

module tb_conv_engine;

    reg clk;
    reg rst_n;
    reg start;

    reg signed [31:0] bias;

    reg data_valid;
    reg [7:0] activation;
    reg signed [7:0] weight;

    wire busy;
    wire done;
    wire [7:0] result;
    wire signed [63:0] accumulator;

    integer test_count;
    integer error_count;

    // ========================================================
    // DUT
    // ========================================================

    conv_engine #(
        .TOTAL_TERMS(1),
        .MULT(2),
        .SHIFT(1)
    ) DUT (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .bias(bias),
        .data_valid(data_valid),
        .activation(activation),
        .weight(weight),
        .busy(busy),
        .done(done),
        .result(result),
        .accumulator(accumulator)
    );

    // ========================================================
    // CLOCK
    // ========================================================

    always #5 clk = ~clk;

    // ========================================================
    // TASK: RESET
    // ========================================================

    task reset_dut;
    begin

        rst_n = 0;

        start = 0;
        data_valid = 0;

        activation = 0;
        weight = 0;
        bias = 0;

        repeat (3) @(posedge clk);

        rst_n = 1;

        @(posedge clk);

    end
    endtask

    // ========================================================
    // TASK: RUN TEST
    // ========================================================

    task run_test;

        input [7:0] test_activation;
        input signed [7:0] test_weight;
        input signed [31:0] test_bias;
        input [7:0] expected_result;

        begin

            test_count = test_count + 1;

            @(negedge clk);

            activation = test_activation;
            weight = test_weight;
            bias = test_bias;

            start = 1;

            @(negedge clk);

            start = 0;

            // Wait until engine enters RUN
            wait (busy == 1);

            @(negedge clk);

            data_valid = 1;

            @(negedge clk);

            data_valid = 0;

            // Wait for computation completion
            wait (done == 1);

            #1;

            if (result === expected_result) begin

                $display(
                    "[PASS] Test %0d | Activation=%0d Weight=%0d Bias=%0d Result=%0d",
                    test_count,
                    test_activation,
                    test_weight,
                    test_bias,
                    result
                );

            end

            else begin

                $display(
                    "[FAIL] Test %0d | Expected=%0d Got=%0d",
                    test_count,
                    expected_result,
                    result
                );

                error_count = error_count + 1;

            end

            @(negedge clk);

        end

    endtask

    // ========================================================
    // MAIN TEST
    // ========================================================

    initial begin

        clk = 0;

        rst_n = 0;
        start = 0;

        bias = 0;

        data_valid = 0;

        activation = 0;
        weight = 0;

        test_count = 0;
        error_count = 0;

        $display("----------------------------------------");
        $display(" CONV ENGINE TESTBENCH");
        $display("----------------------------------------");

        reset_dut();

        // ----------------------------------------------------
        // TEST 1
        // Positive MAC + bias
        //
        // 10 * 3 + 2 = 32
        // MULT=2, SHIFT=1 => 32
        // ----------------------------------------------------

        run_test(
            8'd10,
            8'sd3,
            32'sd2,
            8'd32
        );

        // ----------------------------------------------------
        // TEST 2
        // Negative value -> ReLU
        //
        // 10 * (-3) + 0 = -30
        // ReLU => 0
        // ----------------------------------------------------

        run_test(
            8'd10,
            -8'sd3,
            32'sd0,
            8'd0
        );

        // ----------------------------------------------------
        // TEST 3
        // Saturation
        //
        // 255 * 127 + 100000
        // Result >255
        // Clip => 255
        // ----------------------------------------------------

        run_test(
            8'd255,
            8'sd127,
            32'sd100000,
            8'd255
        );

        // ----------------------------------------------------
        // SUMMARY
        // ----------------------------------------------------

        $display("----------------------------------------");
        $display(" TEST SUMMARY");
        $display(" Total tests : %0d", test_count);
        $display(" Errors      : %0d", error_count);
        $display("----------------------------------------");

        if (error_count == 0)
            $display(" ALL TESTS PASSED!");
        else
            $display(" TEST FAILED!");

        $finish;

    end

endmodule
