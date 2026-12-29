`timescale 1ns/1ps

// Sequential CNN inference for one 32x32 grayscale dice crop.
// The top-level schedules conv1/pool1/conv2/pool2/conv3/dense/argmax
// and exposes the six dense logits for simulation and hardware integration.
module cnn_top (
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire wr_en,
    input wire [9:0] wr_addr,
    input wire [7:0] pixel_in,
    output wire busy,
    output reg done,
    output wire [2:0] class_index,
    output reg signed [31:0] logit0,
    output reg signed [31:0] logit1,
    output reg signed [31:0] logit2,
    output reg signed [31:0] logit3,
    output reg signed [31:0] logit4,
    output reg signed [31:0] logit5,
    output wire [31:0] margin
);

    `include "../weights/params.vh"

    localparam IDLE = 0;
    localparam C1_BIAS = 1;
    localparam C1_BIAS_WAIT = 2;
    localparam C1_WEIGHT_WAIT = 3;
    localparam C1_MAC = 4;
    localparam C1_ADVANCE = 5;
    localparam C1_POOL = 6;
    localparam C2_BIAS = 7;
    localparam C2_BIAS_WAIT = 8;
    localparam C2_WEIGHT_WAIT = 9;
    localparam C2_MAC = 10;
    localparam C2_ADVANCE = 11;
    localparam C2_POOL = 12;
    localparam C3_BIAS = 13;
    localparam C3_BIAS_WAIT = 14;
    localparam C3_WEIGHT_WAIT = 15;
    localparam C3_MAC = 16;
    localparam C3_ADVANCE = 17;
    localparam DENSE_BIAS = 18;
    localparam DENSE_BIAS_WAIT = 19;
    localparam DENSE_WEIGHT_WAIT = 20;
    localparam DENSE_MAC = 21;
    localparam DENSE_ADVANCE = 22;
    localparam C1_BIAS_CAPTURE = 23;
    localparam C1_WEIGHT_READ = 24;
    localparam C2_BIAS_CAPTURE = 25;
    localparam C2_WEIGHT_READ = 26;
    localparam C3_BIAS_CAPTURE = 27;
    localparam C3_WEIGHT_READ = 28;
    localparam DENSE_BIAS_CAPTURE = 29;
    localparam DENSE_WEIGHT_READ = 30;
    localparam C1_POOL_READ = 31;
    localparam C2_POOL_READ = 32;

    reg [5:0] state;
    reg running;

    // All feature maps use synchronous-read memories so Quartus can map them
    // to M10K blocks. Conv1/Conv2 outputs are split into four banks by
    // (row parity, column parity) so one 2x2 pool window reads all four
    // neighbours in a single cycle.
    reg [7:0] image_mem [0:1023];
    reg [7:0] conv1_bank0 [0:1799];
    reg [7:0] conv1_bank1 [0:1799];
    reg [7:0] conv1_bank2 [0:1799];
    reg [7:0] conv1_bank3 [0:1799];
    reg [7:0] pool1_mem [0:1799];
    reg [7:0] conv2_bank0 [0:783];
    reg [7:0] conv2_bank1 [0:783];
    reg [7:0] conv2_bank2 [0:783];
    reg [7:0] conv2_bank3 [0:783];
    reg [7:0] pool2_mem [0:575];
    reg [7:0] conv3_mem [0:511];

    reg signed [63:0] conv1_acc;
    reg signed [63:0] conv2_acc;
    reg signed [63:0] conv3_acc;
    reg signed [63:0] dense0_acc;
    reg signed [63:0] dense1_acc;
    reg signed [63:0] dense2_acc;
    reg signed [63:0] dense3_acc;
    reg signed [63:0] dense4_acc;
    reg signed [63:0] dense5_acc;

    reg [3:0] c1_ch;
    reg [4:0] c1_x;
    reg [4:0] c1_y;
    reg [4:0] c1_term;
    reg [10:0] c1_pool_index;

    reg [4:0] c2_ch;
    reg [3:0] c2_x;
    reg [3:0] c2_y;
    reg [6:0] c2_term;
    reg [9:0] c2_pool_index;

    reg [5:0] c3_ch;
    reg [2:0] c3_x;
    reg [2:0] c3_y;
    reg [7:0] c3_term;

    reg [2:0] dense_ch;
    reg [9:0] dense_flat;

    wire signed [31:0] c1_bias_data;
    wire signed [31:0] c2_bias_data;
    wire signed [31:0] c3_bias_data;
    wire signed [31:0] dense_bias_data;

    reg [3:0] c1_bias_addr;
    reg [4:0] c2_bias_addr;
    reg [5:0] c3_bias_addr;
    reg [2:0] dense_bias_addr;

    wire signed [7:0] c1_weight_data;
    wire signed [7:0] c2_weight_data;
    wire signed [7:0] c3_weight_data;
    wire signed [7:0] dense_weight_data;

    reg [6:0] c1_weight_addr;
    reg [10:0] c2_weight_addr;
    reg [12:0] c3_weight_addr;
    reg [11:0] dense_weight_addr;

    bias_rom #(.ADDR_WIDTH(4), .DEPTH(8), .MEM_FILE("weights/conv1_b.mem")) u_c1_bias (
        .clk(clk), .address(c1_bias_addr), .data(c1_bias_data)
    );
    bias_rom #(.ADDR_WIDTH(5), .DEPTH(16), .MEM_FILE("weights/conv2_b.mem")) u_c2_bias (
        .clk(clk), .address(c2_bias_addr), .data(c2_bias_data)
    );
    bias_rom #(.ADDR_WIDTH(6), .DEPTH(32), .MEM_FILE("weights/conv3_b.mem")) u_c3_bias (
        .clk(clk), .address(c3_bias_addr), .data(c3_bias_data)
    );
    bias_rom #(.ADDR_WIDTH(3), .DEPTH(8), .MEM_FILE("weights/dense_b.mem")) u_dense_bias (
        .clk(clk), .address(dense_bias_addr), .data(dense_bias_data)
    );

    weight_rom #(.ADDR_WIDTH(7), .DEPTH(128), .MEM_FILE("weights/conv1_w.mem"), .DATA_WIDTH(8)) u_c1_weight (
        .clk(clk), .address(c1_weight_addr), .data(c1_weight_data)
    );
    weight_rom #(.ADDR_WIDTH(11), .DEPTH(2048), .MEM_FILE("weights/conv2_w.mem"), .DATA_WIDTH(8)) u_c2_weight (
        .clk(clk), .address(c2_weight_addr), .data(c2_weight_data)
    );
    weight_rom #(.ADDR_WIDTH(13), .DEPTH(8192), .MEM_FILE("weights/conv3_w.mem"), .DATA_WIDTH(8)) u_c3_weight (
        .clk(clk), .address(c3_weight_addr), .data(c3_weight_data)
    );
    weight_rom #(.ADDR_WIDTH(12), .DEPTH(4096), .MEM_FILE("weights/dense_w.mem"), .DATA_WIDTH(8)) u_dense_weight (
        .clk(clk), .address(dense_weight_addr), .data(dense_weight_data)
    );

    wire [7:0] c1_activation;
    wire [7:0] c2_activation;
    wire [7:0] c3_activation;

    integer c1_kx;
    integer c1_ky;
    integer c1_ci;
    integer c2_kx;
    integer c2_ky;
    integer c2_ci;
    integer c3_kx;
    integer c3_ky;
    integer c3_ci;

    // Read addresses. Each address is held stable for at least one cycle
    // before the MAC/POOL state consumes the registered read data.
    wire [9:0]  image_rd_addr = ((c1_y + c1_term/3) * 32) + c1_x + (c1_term%3);
    wire [10:0] pool1_rd_addr = ((c2_term%8) * 225) + ((c2_y + (c2_term/24)) * 15) + c2_x + ((c2_term/8)%3);
    wire [9:0]  pool2_rd_addr = ((c3_term%16) * 36) + ((c3_y + (c3_term/48)) * 6) + c3_x + ((c3_term/16)%3);
    wire [8:0]  conv3_rd_addr = dense_flat[8:0];
    wire [10:0] conv1_bank_rd_addr = c1_pool_index;
    wire [9:0]  conv2_bank_rd_addr = ((c2_pool_index/36) * 49) + (((c2_pool_index%36)/6) * 7) + (c2_pool_index%6);

    // Write controls (same clock edge as the original in-FSM writes).
    wire        conv1_we = (state == C1_MAC) && (c1_term == 8);
    wire [1:0]  conv1_wr_bank = {c1_y[0], c1_x[0]};
    wire [10:0] conv1_wr_addr = (c1_ch * 225) + (c1_y[4:1] * 15) + c1_x[4:1];
    wire        pool1_we = (state == C1_POOL);
    wire        conv2_we = (state == C2_MAC) && (c2_term == 71);
    wire [1:0]  conv2_wr_bank = {c2_y[0], c2_x[0]};
    wire [9:0]  conv2_wr_addr = (c2_ch * 49) + (c2_y[3:1] * 7) + c2_x[3:1];
    wire        pool2_we = (state == C2_POOL);
    wire        conv3_we = (state == C3_MAC) && (c3_term == 143);
    wire [8:0]  conv3_wr_addr = (c3_y * 128) + (c3_x * 32) + c3_ch;

    reg [7:0] image_q;
    reg [7:0] pool1_q;
    reg [7:0] pool2_q;
    reg [7:0] conv3_q;
    reg [7:0] conv1_q0, conv1_q1, conv1_q2, conv1_q3;
    reg [7:0] conv2_q0, conv2_q1, conv2_q2, conv2_q3;

    always @(posedge clk) begin
        if (wr_en) image_mem[wr_addr] <= pixel_in;
        image_q <= image_mem[image_rd_addr];
    end

    always @(posedge clk) begin
        if (conv1_we && conv1_wr_bank == 2'd0) conv1_bank0[conv1_wr_addr] <= c1_quant_result;
        conv1_q0 <= conv1_bank0[conv1_bank_rd_addr];
    end
    always @(posedge clk) begin
        if (conv1_we && conv1_wr_bank == 2'd1) conv1_bank1[conv1_wr_addr] <= c1_quant_result;
        conv1_q1 <= conv1_bank1[conv1_bank_rd_addr];
    end
    always @(posedge clk) begin
        if (conv1_we && conv1_wr_bank == 2'd2) conv1_bank2[conv1_wr_addr] <= c1_quant_result;
        conv1_q2 <= conv1_bank2[conv1_bank_rd_addr];
    end
    always @(posedge clk) begin
        if (conv1_we && conv1_wr_bank == 2'd3) conv1_bank3[conv1_wr_addr] <= c1_quant_result;
        conv1_q3 <= conv1_bank3[conv1_bank_rd_addr];
    end

    always @(posedge clk) begin
        if (pool1_we) pool1_mem[c1_pool_index] <= c1_pool_value;
        pool1_q <= pool1_mem[pool1_rd_addr];
    end

    always @(posedge clk) begin
        if (conv2_we && conv2_wr_bank == 2'd0) conv2_bank0[conv2_wr_addr] <= c2_quant_result;
        conv2_q0 <= conv2_bank0[conv2_bank_rd_addr];
    end
    always @(posedge clk) begin
        if (conv2_we && conv2_wr_bank == 2'd1) conv2_bank1[conv2_wr_addr] <= c2_quant_result;
        conv2_q1 <= conv2_bank1[conv2_bank_rd_addr];
    end
    always @(posedge clk) begin
        if (conv2_we && conv2_wr_bank == 2'd2) conv2_bank2[conv2_wr_addr] <= c2_quant_result;
        conv2_q2 <= conv2_bank2[conv2_bank_rd_addr];
    end
    always @(posedge clk) begin
        if (conv2_we && conv2_wr_bank == 2'd3) conv2_bank3[conv2_wr_addr] <= c2_quant_result;
        conv2_q3 <= conv2_bank3[conv2_bank_rd_addr];
    end

    always @(posedge clk) begin
        if (pool2_we) pool2_mem[c2_pool_index] <= c2_pool_value;
        pool2_q <= pool2_mem[pool2_rd_addr];
    end

    always @(posedge clk) begin
        if (conv3_we) conv3_mem[conv3_wr_addr] <= c3_quant_result;
        conv3_q <= conv3_mem[conv3_rd_addr];
    end

    assign c1_activation = image_q;
    assign c2_activation = pool1_q;
    assign c3_activation = pool2_q;

    wire [7:0] c1_pool_value;
    wire [7:0] c2_pool_value;
    maxpool u_c1_pool (
        .p00(conv1_q0), .p01(conv1_q1),
        .p10(conv1_q2), .p11(conv1_q3),
        .pooled(c1_pool_value)
    );

    maxpool u_c2_pool (
        .p00(conv2_q0), .p01(conv2_q1),
        .p10(conv2_q2), .p11(conv2_q3),
        .pooled(c2_pool_value)
    );

    wire [7:0] c1_quant_result;
    wire [7:0] c2_quant_result;
    wire [7:0] c3_quant_result;

    wire signed [63:0] c1_acc_next;
    wire signed [63:0] c2_acc_next;
    wire signed [63:0] c3_acc_next;

    wire signed [8:0] c1_activation_signed;
    wire signed [8:0] c2_activation_signed;
    wire signed [8:0] c3_activation_signed;
    assign c1_activation_signed = {1'b0, c1_activation};
    assign c2_activation_signed = {1'b0, c2_activation};
    assign c3_activation_signed = {1'b0, c3_activation};

    wire signed [17:0] c1_product;
    wire signed [17:0] c2_product;
    wire signed [17:0] c3_product;
    assign c1_product = c1_activation_signed * c1_weight_data;
    assign c2_product = c2_activation_signed * c2_weight_data;
    assign c3_product = c3_activation_signed * c3_weight_data;

    assign c1_acc_next = (c1_weight_data === 8'bxxxxxxxx) ? conv1_acc :
                         conv1_acc + {{46{c1_product[17]}}, c1_product};
    assign c2_acc_next = (c2_weight_data === 8'bxxxxxxxx) ? conv2_acc :
                         conv2_acc + {{46{c2_product[17]}}, c2_product};
    assign c3_acc_next = (c3_weight_data === 8'bxxxxxxxx) ? conv3_acc :
                         conv3_acc + {{46{c3_product[17]}}, c3_product};

    relu_quant #(.MULT(CONV1_MULT), .SHIFT(CONV1_SHIFT)) u_c1_quant (
        .acc(c1_acc_next), .result(c1_quant_result)
    );
    relu_quant #(.MULT(CONV2_MULT), .SHIFT(CONV2_SHIFT)) u_c2_quant (
        .acc(c2_acc_next), .result(c2_quant_result)
    );
    relu_quant #(.MULT(CONV3_MULT), .SHIFT(CONV3_SHIFT)) u_c3_quant (
        .acc(c3_acc_next), .result(c3_quant_result)
    );

    wire signed [17:0] dense_product;
    assign dense_product = $signed({1'b0, conv3_q}) * dense_weight_data;

    reg signed [31:0] top1_value;
    reg signed [31:0] top2_value;
    assign busy = running;

    always @* begin
        top1_value = logit0;
        top2_value = logit1;
        if (top2_value > top1_value) begin
            top1_value = logit1;
            top2_value = logit0;
        end
        if (logit2 > top1_value) begin
            top2_value = top1_value;
            top1_value = logit2;
        end else if (logit2 > top2_value) begin
            top2_value = logit2;
        end
        if (logit3 > top1_value) begin
            top2_value = top1_value;
            top1_value = logit3;
        end else if (logit3 > top2_value) begin
            top2_value = logit3;
        end
        if (logit4 > top1_value) begin
            top2_value = top1_value;
            top1_value = logit4;
        end else if (logit4 > top2_value) begin
            top2_value = logit4;
        end
        if (logit5 > top1_value) begin
            top2_value = top1_value;
            top1_value = logit5;
        end else if (logit5 > top2_value) begin
            top2_value = logit5;
        end
    end
    assign margin = (top1_value >= top2_value) ? (top1_value - top2_value) : 32'd0;

    argmax u_argmax (
        .s0(logit0), .s1(logit1), .s2(logit2),
        .s3(logit3), .s4(logit4), .s5(logit5),
        .class_index(class_index)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            running <= 0;
            done <= 0;
            state <= IDLE;
            logit0 <= 0; logit1 <= 0; logit2 <= 0;
            logit3 <= 0; logit4 <= 0; logit5 <= 0;
            dense0_acc <= 0;
            dense1_acc <= 0;
            dense2_acc <= 0;
            dense3_acc <= 0;
            dense4_acc <= 0;
            dense5_acc <= 0;
            c1_ch <= 0; c1_x <= 0; c1_y <= 0; c1_term <= 0; c1_pool_index <= 0;
            c2_ch <= 0; c2_x <= 0; c2_y <= 0; c2_term <= 0; c2_pool_index <= 0;
            c3_ch <= 0; c3_x <= 0; c3_y <= 0; c3_term <= 0;
            dense_ch <= 0; dense_flat <= 0;
        end else begin
            done <= 0;

            case (state)
                IDLE: begin
                    running <= 0;
                    if (start) begin
                        running <= 1;
                        c1_ch <= 0; c1_x <= 0; c1_y <= 0; c1_term <= 0;
                        state <= C1_BIAS;
                    end
                end

                C1_BIAS: begin
                    c1_bias_addr <= c1_ch;
                    state <= C1_BIAS_WAIT;
                end
                C1_BIAS_WAIT: begin
                    state <= C1_BIAS_CAPTURE;
                end
                C1_BIAS_CAPTURE: begin
                    conv1_acc <= {{32{c1_bias_data[31]}}, c1_bias_data};
                    c1_term <= 0;
                    c1_weight_addr <= c1_ch * 9;
                    state <= C1_WEIGHT_WAIT;
                end
                C1_WEIGHT_WAIT: begin
                    c1_weight_addr <= c1_ch * 9 + c1_term;
                    state <= C1_WEIGHT_READ;
                end
                C1_WEIGHT_READ: begin
                    state <= C1_MAC;
                end
                C1_MAC: begin
                    conv1_acc <= c1_acc_next;
                    if (c1_term == 8) begin
                        state <= C1_ADVANCE;
                    end else begin
                        c1_term <= c1_term + 1;
                        state <= C1_WEIGHT_WAIT;
                    end
                end
                C1_ADVANCE: begin
                    c1_term <= 0;
                    if (c1_x < 29) begin
                        c1_x <= c1_x + 1;
                        state <= C1_BIAS;
                    end else begin
                        c1_x <= 0;
                        if (c1_y < 29) begin
                            c1_y <= c1_y + 1;
                            state <= C1_BIAS;
                        end else begin
                            c1_y <= 0;
                            if (c1_ch < 7) begin
                                c1_ch <= c1_ch + 1;
                                state <= C1_BIAS;
                            end else begin
                                c1_ch <= 0;
                                c1_pool_index <= 0;
                                state <= C1_POOL_READ;
                            end
                        end
                    end
                end

                C1_POOL_READ: begin
                    state <= C1_POOL;
                end
                C1_POOL: begin
                    if (c1_pool_index == 1799) begin
                        c1_pool_index <= 0;
                        c2_ch <= 0; c2_x <= 0; c2_y <= 0; c2_term <= 0;
                        state <= C2_BIAS;
                    end else begin
                        c1_pool_index <= c1_pool_index + 1;
                        state <= C1_POOL_READ;
                    end
                end

                C2_BIAS: begin
                    c2_bias_addr <= c2_ch;
                    state <= C2_BIAS_WAIT;
                end
                C2_BIAS_WAIT: begin
                    state <= C2_BIAS_CAPTURE;
                end
                C2_BIAS_CAPTURE: begin
                    conv2_acc <= {{32{c2_bias_data[31]}}, c2_bias_data};
                    c2_term <= 0;
                    c2_weight_addr <= c2_ch * 72;
                    state <= C2_WEIGHT_WAIT;
                end
                C2_WEIGHT_WAIT: begin
                    c2_weight_addr <= c2_ch * 72 + c2_term;
                    state <= C2_WEIGHT_READ;
                end
                C2_WEIGHT_READ: begin
                    state <= C2_MAC;
                end
                C2_MAC: begin
                    conv2_acc <= c2_acc_next;
                    if (c2_term == 71) begin
                        state <= C2_ADVANCE;
                    end else begin
                        c2_term <= c2_term + 1;
                        state <= C2_WEIGHT_WAIT;
                    end
                end
                C2_ADVANCE: begin
                    c2_term <= 0;
                    if (c2_x < 12) begin
                        c2_x <= c2_x + 1;
                        state <= C2_BIAS;
                    end else begin
                        c2_x <= 0;
                        if (c2_y < 12) begin
                            c2_y <= c2_y + 1;
                            state <= C2_BIAS;
                        end else begin
                            c2_y <= 0;
                            if (c2_ch < 15) begin
                                c2_ch <= c2_ch + 1;
                                state <= C2_BIAS;
                            end else begin
                                c2_ch <= 0;
                                c2_pool_index <= 0;
                                state <= C2_POOL_READ;
                            end
                        end
                    end
                end

                C2_POOL_READ: begin
                    state <= C2_POOL;
                end
                C2_POOL: begin
                    if (c2_pool_index == 575) begin
                        c2_pool_index <= 0;
                        c3_ch <= 0; c3_x <= 0; c3_y <= 0; c3_term <= 0;
                        state <= C3_BIAS;
                    end else begin
                        c2_pool_index <= c2_pool_index + 1;
                        state <= C2_POOL_READ;
                    end
                end

                C3_BIAS: begin
                    c3_bias_addr <= c3_ch;
                    state <= C3_BIAS_WAIT;
                end
                C3_BIAS_WAIT: begin
                    state <= C3_BIAS_CAPTURE;
                end
                C3_BIAS_CAPTURE: begin
                    conv3_acc <= {{32{c3_bias_data[31]}}, c3_bias_data};
                    c3_term <= 0;
                    c3_weight_addr <= c3_ch * 144;
                    state <= C3_WEIGHT_WAIT;
                end
                C3_WEIGHT_WAIT: begin
                    c3_weight_addr <= c3_ch * 144 + c3_term;
                    state <= C3_WEIGHT_READ;
                end
                C3_WEIGHT_READ: begin
                    state <= C3_MAC;
                end
                C3_MAC: begin
                    conv3_acc <= c3_acc_next;
                    if (c3_term == 143) begin
                        state <= C3_ADVANCE;
                    end else begin
                        c3_term <= c3_term + 1;
                        state <= C3_WEIGHT_WAIT;
                    end
                end
                C3_ADVANCE: begin
                    c3_term <= 0;
                    if (c3_x < 3) begin
                        c3_x <= c3_x + 1;
                        state <= C3_BIAS;
                    end else begin
                        c3_x <= 0;
                        if (c3_y < 3) begin
                            c3_y <= c3_y + 1;
                            state <= C3_BIAS;
                        end else begin
                            c3_y <= 0;
                            if (c3_ch < 31) begin
                                c3_ch <= c3_ch + 1;
                                state <= C3_BIAS;
                            end else begin
                                c3_ch <= 0;
                                dense_ch <= 0;
                                dense_flat <= 0;
                                state <= DENSE_BIAS;
                            end
                        end
                    end
                end

                DENSE_BIAS: begin
                    dense_bias_addr <= dense_ch;
                    state <= DENSE_BIAS_WAIT;
                end
                DENSE_BIAS_WAIT: begin
                    state <= DENSE_BIAS_CAPTURE;
                end
                DENSE_BIAS_CAPTURE: begin
                    case (dense_ch)
                        0: dense0_acc <= {{32{dense_bias_data[31]}}, dense_bias_data};
                        1: dense1_acc <= {{32{dense_bias_data[31]}}, dense_bias_data};
                        2: dense2_acc <= {{32{dense_bias_data[31]}}, dense_bias_data};
                        3: dense3_acc <= {{32{dense_bias_data[31]}}, dense_bias_data};
                        4: dense4_acc <= {{32{dense_bias_data[31]}}, dense_bias_data};
                        5: dense5_acc <= {{32{dense_bias_data[31]}}, dense_bias_data};
                    endcase
                    dense_flat <= 0;
                    dense_weight_addr <= dense_ch * 512;
                    state <= DENSE_WEIGHT_WAIT;
                end
                DENSE_WEIGHT_WAIT: begin
                    dense_weight_addr <= dense_ch * 512 + dense_flat;
                    state <= DENSE_WEIGHT_READ;
                end
                DENSE_WEIGHT_READ: begin
                    state <= DENSE_MAC;
                end
                DENSE_MAC: begin
                    case (dense_ch)
                        0: dense0_acc <= dense0_acc + dense_product;
                        1: dense1_acc <= dense1_acc + dense_product;
                        2: dense2_acc <= dense2_acc + dense_product;
                        3: dense3_acc <= dense3_acc + dense_product;
                        4: dense4_acc <= dense4_acc + dense_product;
                        5: dense5_acc <= dense5_acc + dense_product;
                    endcase
                    if (dense_flat == 511) begin
                        state <= DENSE_ADVANCE;
                    end else begin
                        dense_flat <= dense_flat + 1;
                        state <= DENSE_WEIGHT_WAIT;
                    end
                end
                DENSE_ADVANCE: begin
                    case (dense_ch)
                        0: logit0 <= dense0_acc[31:0];
                        1: logit1 <= dense1_acc[31:0];
                        2: logit2 <= dense2_acc[31:0];
                        3: logit3 <= dense3_acc[31:0];
                        4: logit4 <= dense4_acc[31:0];
                        5: logit5 <= dense5_acc[31:0];
                    endcase
                    if (dense_ch < 5) begin
                        dense_ch <= dense_ch + 1;
                        dense_flat <= 0;
                        state <= DENSE_BIAS;
                    end else begin
                        running <= 0;
                        done <= 1;
                        state <= IDLE;
                    end
                end

                default: begin
                    state <= IDLE;
                    running <= 0;
                end
            endcase
        end
    end

endmodule
