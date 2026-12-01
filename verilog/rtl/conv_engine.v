`timescale 1ns/1ps

module conv_engine #(
    parameter integer TOTAL_TERMS = 9,
    parameter integer MULT        = 40577,
    parameter integer SHIFT       = 24
)(
    input wire clk,
    input wire rst_n,
    input wire start,

    input wire signed [31:0] bias,

    input wire data_valid,
    input wire [7:0] activation,
    input wire signed [7:0] weight,

    output reg busy,
    output reg done,

    output reg [7:0] result,
    output reg signed [63:0] accumulator
);

    // FSM states
    localparam IDLE = 2'd0;
    localparam RUN  = 2'd1;
    localparam DONE = 2'd2;

    reg [1:0] state;

    // Counter
    localparam integer COUNT_WIDTH =
        (TOTAL_TERMS <= 1) ? 1 : $clog2(TOTAL_TERMS);

    reg [COUNT_WIDTH-1:0] term_count;

    // Signed activation
    wire signed [8:0] activation_signed;
    assign activation_signed = {1'b0, activation};

    // Multiplication
    wire signed [17:0] product;
    assign product = activation_signed * weight;

    // Sign extension
    wire signed [63:0] product_extended;
    assign product_extended =
        {{46{product[17]}}, product};

    // Accumulation
    wire signed [63:0] accumulator_next;
    assign accumulator_next =
        accumulator + product_extended;

    // Requantization
    wire signed [127:0] scaled;
    assign scaled = accumulator_next * MULT;

    wire signed [127:0] rounded;
    assign rounded =
        (scaled + (128'sd1 << (SHIFT-1))) >>> SHIFT;

    // ReLU and saturation
    wire [7:0] quantized_result;

    assign quantized_result =
        (rounded < 0)   ? 8'd0   :
        (rounded > 255) ? 8'd255 :
                         rounded[7:0];

    // Main FSM
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            state       <= IDLE;
            busy        <= 1'b0;
            done        <= 1'b0;
            term_count  <= 0;
            accumulator <= 0;
            result      <= 0;
        end

        else begin

            done <= 1'b0;

            case (state)

                // Idle
                IDLE: begin
                    busy <= 1'b0;

                    if (start) begin
                        accumulator <=
                            {{32{bias[31]}}, bias};

                        term_count <= 0;
                        busy       <= 1'b1;
                        state      <= RUN;
                    end
                end

                // MAC operation
                RUN: begin
                    busy <= 1'b1;

                    if (data_valid) begin

                        accumulator <= accumulator_next;

                        if (term_count == TOTAL_TERMS-1) begin

                            result <= quantized_result;

                            busy <= 1'b0;
                            done <= 1'b1;

                            state <= DONE;
                        end

                        else begin
                            term_count <= term_count + 1'b1;
                        end
                    end
                end

                // Completion
                DONE: begin
                    busy  <= 1'b0;
                    state <= IDLE;
                end

                // Default recovery
                default: begin
                    state       <= IDLE;
                    busy        <= 1'b0;
                    done        <= 1'b0;
                    accumulator <= 0;
                    term_count  <= 0;
                end

            endcase
        end
    end

endmodule
