`timescale 1ns/1ps

// Sequential two-dice inference interface.
// Each physical die is classified independently by cnn_top; this module
// does not add a 36-class output.
module two_dice_top (
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire wr_en1,
    input wire wr_en2,
    input wire [9:0] wr_addr,
    input wire [7:0] pixel1,
    input wire [7:0] pixel2,
    output wire busy,
    output reg done,
    output reg [2:0] dice1,
    output reg [2:0] dice2,
    output wire [3:0] dice_sum,
    output wire [2:0] dice1_status,
    output wire [2:0] dice2_status
);

    localparam IDLE = 2'd0;
    localparam RUN1 = 2'd1;
    localparam RUN2 = 2'd2;

    reg [1:0] state;
    reg start_die1;
    reg start_die2;
    wire die1_busy;
    wire die2_busy;
    wire die1_done;
    wire die2_done;
    wire [2:0] die1_class;
    wire [2:0] die2_class;

    cnn_top u_die1 (
        .clk(clk), .rst_n(rst_n), .start(start_die1),
        .wr_en(wr_en1), .wr_addr(wr_addr), .pixel_in(pixel1),
        .busy(die1_busy), .done(die1_done), .class_index(die1_class),
        .logit0(), .logit1(), .logit2(),
        .logit3(), .logit4(), .logit5(), .margin()
    );

    cnn_top u_die2 (
        .clk(clk), .rst_n(rst_n), .start(start_die2),
        .wr_en(wr_en2), .wr_addr(wr_addr), .pixel_in(pixel2),
        .busy(die2_busy), .done(die2_done), .class_index(die2_class),
        .logit0(), .logit1(), .logit2(),
        .logit3(), .logit4(), .logit5(), .margin()
    );

    assign dice_sum = (dice1 + 1) + (dice2 + 1);
    assign dice1_status = dice1;
    assign dice2_status = dice2;
    assign busy = (state != IDLE);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            start_die1 <= 0;
            start_die2 <= 0;
            done <= 0;
            dice1 <= 0;
            dice2 <= 0;
        end else begin
            done <= 0;
            start_die1 <= 0;
            start_die2 <= 0;

            case (state)
                IDLE: begin
                    if (start) begin
                        start_die1 <= 1;
                        state <= RUN1;
                    end
                end

                RUN1: begin
                    if (die1_done) begin
                        dice1 <= die1_class;
                        start_die2 <= 1;
                        state <= RUN2;
                    end
                end

                RUN2: begin
                    if (die2_done) begin
                        dice2 <= die2_class;
                        done <= 1;
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
