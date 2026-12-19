`timescale 1ns/1ps
`include "sync_2ff.v"
`include "write_fsm.v"
`include "fifo_async.v"
`include "read_fsm.v"

module top_async_fifo (
    input         clkA,
    input         clkB,
    input         reset,
    output        wr_en,
    output [7:0]  wr_data,
    output        full,
    output        rd_en,
    output [7:0]  rd_data,
    output        empty,
    output [7:0]  rx_data,
    output [31:0] error_count
);

    wire empty_a;
    wire full_b;

    sync_2ff U_SYNC_E (.clk(clkA), .reset(reset), .d_in(empty), .d_out(empty_a));
    sync_2ff U_SYNC_F (.clk(clkB), .reset(reset), .d_in(full),  .d_out(full_b));

    write_fsm U_WRITE (
        .clk(clkA), .reset(reset), .full(full), .empty_a(empty_a),
        .wr_en(wr_en), .wr_data(wr_data)
    );

    fifo_async U_FIFO (
        .wr_clk(clkA), .rd_clk(clkB), .reset(reset),
        .wr_en(wr_en), .rd_en(rd_en), .data_in(wr_data),
        .data_out(rd_data), .full(full), .empty(empty)
    );

    read_fsm U_READ (
        .clk(clkB), .reset(reset), .empty(empty), .full_b(full_b),
        .data_out(rd_data), .rd_en(rd_en), .rx_data(rx_data),
        .error_count(error_count)
    );

endmodule
