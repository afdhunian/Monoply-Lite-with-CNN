`timescale 1ns/1ps
// Combinational 2x2 max-pool primitive. Feed four neighboring UINT8 values.
module maxpool (
    input [7:0] p00, input [7:0] p01,
    input [7:0] p10, input [7:0] p11,
    output [7:0] pooled
);
    wire [7:0] safe_p00 = (p00 === 8'bxxxxxxxx) ? 8'd0 : p00;
    wire [7:0] safe_p01 = (p01 === 8'bxxxxxxxx) ? 8'd0 : p01;
    wire [7:0] safe_p10 = (p10 === 8'bxxxxxxxx) ? 8'd0 : p10;
    wire [7:0] safe_p11 = (p11 === 8'bxxxxxxxx) ? 8'd0 : p11;
    wire [7:0] m0 = (safe_p00 > safe_p01) ? safe_p00 : safe_p01;
    wire [7:0] m1 = (safe_p10 > safe_p11) ? safe_p10 : safe_p11;
    assign pooled = (m0 > m1) ? m0 : m1;
endmodule
