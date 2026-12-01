`timescale 1ns/1ps

module image_buffer (
    input wire clk,
    input wire rst_n,

    input wire wr_en,
    input wire [9:0] wr_addr,
    input wire [7:0] wr_data,

    input wire [9:0] rd_addr,
    output reg [7:0] rd_data
);

    // 32 x 32 grayscale image
    // Total pixels = 1024
    reg [7:0] memory [0:1023];

    // Write pixel data
    always @(posedge clk) begin
        if (wr_en) begin
            memory[wr_addr] <= wr_data;
        end
    end

    // Read pixel data
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_data <= 8'd0;
        end
        else begin
            rd_data <= memory[rd_addr];
        end
    end

endmodule
