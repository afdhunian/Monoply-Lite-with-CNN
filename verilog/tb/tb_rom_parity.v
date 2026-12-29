`timescale 1ns/1ps

module tb_rom_parity;
    reg clk = 0;
    reg [11:0] dense_addr = 0;
    reg [2:0] dense_bias_addr = 0;
    wire signed [7:0] dense_weight;
    wire signed [31:0] dense_bias;

    always #5 clk = ~clk;

    weight_rom #(
        .ADDR_WIDTH(12), .DEPTH(3072),
        .MEM_FILE("weights/dense_w.mem"), .DATA_WIDTH(8)
    ) dense_w_rom (
        .clk(clk), .address(dense_addr), .data(dense_weight)
    );

    bias_rom #(
        .ADDR_WIDTH(3), .DEPTH(6),
        .MEM_FILE("weights/dense_b.mem")
    ) dense_b_rom (
        .clk(clk), .address(dense_bias_addr), .data(dense_bias)
    );

    initial begin
        @(posedge clk);
        #1;
        $display("dense_w[0]=%h dense_b[0]=%h", dense_weight, dense_bias);
        if (dense_weight !== 8'h27) $fatal(1, "dense_w[0] mismatch");
        if (dense_bias !== 32'h00000075) $fatal(1, "dense_b[0] mismatch");

        dense_addr = 1;
        dense_bias_addr = 1;
        @(posedge clk);
        #1;
        $display("dense_w[1]=%h dense_b[1]=%h", dense_weight, dense_bias);
        if (dense_weight !== 8'h25) $fatal(1, "dense_w[1] mismatch");
        if (dense_bias !== 32'h000003c7) $fatal(1, "dense_b[1] mismatch");

        $display("ROM PARITY PASSED");
        $finish;
    end
endmodule
