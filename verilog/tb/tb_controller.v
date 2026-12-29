
`timescale 1ns/1ps

module tb_controller;

    reg clk;
    reg rst_n;
    reg start;
    reg datapath_done;

    wire busy;
    wire done;

    controller dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .datapath_done(datapath_done),
        .busy(busy),
        .done(done)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst_n = 0;
        start = 0;
        datapath_done = 0;

        $display("================================");
        $display("     CONTROLLER TEST START");
        $display("================================");

        // Reset
        #10;
        rst_n = 1;

        // Start proses
        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        // Tunggu datapath selesai
        repeat (3) @(negedge clk);
        datapath_done = 1;

        @(negedge clk);
        datapath_done = 0;

        // FINISH state memberi sinyal done pada posedge berikutnya
        @(posedge clk);
        #1;

        // Periksa hasil
        if (done === 1'b1)
            $display("CONTROLLER TEST PASSED");
        else
            $display("CONTROLLER TEST CHECK: done is not high");

        $display("================================");
        $finish;
    end

endmodule
