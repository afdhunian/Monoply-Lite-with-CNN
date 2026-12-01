`timescale 1ns/1ps

module tb_image_buffer;

    reg clk;
    reg rst_n;
    reg wr_en;
    reg [9:0] wr_addr;
    reg [7:0] wr_data;
    reg [9:0] rd_addr;
    wire [7:0] rd_data;

    image_buffer uut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .rd_addr(rd_addr),
        .rd_data(rd_data)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst_n = 0;
        wr_en = 0;
        wr_addr = 0;
        wr_data = 0;
        rd_addr = 0;

        #10;
        rst_n = 1;

        // Write data to address 0
        @(posedge clk);
        wr_en = 1;
        wr_addr = 0;
        wr_data = 8'd100;

        // Write data to address 1
        @(posedge clk);
        wr_addr = 1;
        wr_data = 8'd150;

        // Stop writing
        @(posedge clk);
        wr_en = 0;

        // Read address 0
        rd_addr = 0;
        @(posedge clk);
        #1;
        if (rd_data == 8'd100)
            $display("PASS: Address 0");
        else
            $display("FAIL: Address 0, data=%d", rd_data);

        // Read address 1
        rd_addr = 1;
        @(posedge clk);
        #1;
        if (rd_data == 8'd150)
            $display("PASS: Address 1");
        else
            $display("FAIL: Address 1, data=%d", rd_data);

        $display("Testbench image_buffer selesai.");
        $finish;
    end

endmodule
