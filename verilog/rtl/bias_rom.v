`timescale 1ns/1ps

// Synchronous-read ROM for CNN biases
// Bias values use signed 32-bit two's-complement format.

module bias_rom #(
    parameter integer ADDR_WIDTH = 6,
    parameter integer DEPTH = 32,
    parameter MEM_FILE = "conv3_b.mem"
)(
    input wire clk,
    input wire [ADDR_WIDTH-1:0] address,
    output reg signed [31:0] data
);

    // Signed bias storage
    reg signed [31:0] memory [0:DEPTH-1];

    // Load bias values
    initial begin
        $readmemh(MEM_FILE, memory);
    end

    // Synchronous read
    always @(posedge clk) begin
        data <= memory[address];
    end

endmodule
