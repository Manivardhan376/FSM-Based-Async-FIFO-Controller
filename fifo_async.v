`timescale 1ns/1ps
module fifo_async (
    input        wr_clk,
    input        rd_clk,
    input        reset,
    input        wr_en,
    input        rd_en,
    input  [7:0] data_in,
    output [7:0] data_out,
    output       full,
    output       empty
);

    reg [7:0] mem [0:63];

    reg [6:0] wr_ptr, rd_ptr;
    reg [6:0] wr_gray, rd_gray;

    wire [6:0] wr_ptr_next = wr_ptr + 7'd1;
    wire [6:0] rd_ptr_next = rd_ptr + 7'd1;

    reg [6:0] rd_gray_s1, rd_gray_s2;
    reg [6:0] wr_gray_s1, wr_gray_s2;

    always @(posedge wr_clk or posedge reset) begin
        if (reset) begin
            wr_ptr  <= 0;
            wr_gray <= 0;
        end
        else if (wr_en && !full) begin
            mem[wr_ptr[5:0]] <= data_in;
            wr_ptr  <= wr_ptr_next;
            wr_gray <= (wr_ptr_next >> 1) ^ wr_ptr_next;
        end
    end

    always @(posedge rd_clk or posedge reset) begin
        if (reset) begin
            rd_ptr  <= 0;
            rd_gray <= 0;
        end
        else if (rd_en && !empty) begin
            rd_ptr  <= rd_ptr_next;
            rd_gray <= (rd_ptr_next >> 1) ^ rd_ptr_next;
        end
    end

    assign data_out = mem[rd_ptr[5:0]];

    always @(posedge wr_clk or posedge reset) begin
        if (reset) begin
            rd_gray_s1 <= 0;
            rd_gray_s2 <= 0;
        end
        else begin
            rd_gray_s1 <= rd_gray;
            rd_gray_s2 <= rd_gray_s1;
        end
    end

    always @(posedge rd_clk or posedge reset) begin
        if (reset) begin
            wr_gray_s1 <= 0;
            wr_gray_s2 <= 0;
        end
        else begin
            wr_gray_s1 <= wr_gray;
            wr_gray_s2 <= wr_gray_s1;
        end
    end

    assign empty = (rd_gray == wr_gray_s2);
    assign full  = (wr_gray == {~rd_gray_s2[6:5], rd_gray_s2[4:0]});

endmodule
