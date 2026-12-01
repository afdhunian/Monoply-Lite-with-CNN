`timescale 1ns/1ps

// Synchronous-read ROM for CNN weights
module weight_rom #(
    parameter integer ADDR_WIDTH = 12,
    parameter integer DEPTH = 3072,
    parameter MEM_FILE = "dense_w.mem",
    parameter integer DATA_WIDTH = 8
)(
    input wire clk,
    input wire [ADDR_WIDTH-1:0] address,
    output reg signed [DATA_WIDTH-1:0] data
);

    // Signed weight storage
    reg signed [DATA_WIDTH-1:0] memory [0:DEPTH-1];

    // Load weights from memory file
    initial begin
        $readmemh(MEM_FILE, memory);
    end

    // Synchronous read
    always @(posedge clk) begin
        data <= memory[address];
    end

endmodule
