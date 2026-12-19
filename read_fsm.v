`timescale 1ns/1ps
module read_fsm (
    input             clk,
    input             reset,
    input             empty,
    input             full_b,
    input      [7:0]  data_out,
    output            rd_en,
    output reg [7:0]  rx_data,
    output reg [31:0] error_count
);

    parameter IDLE      = 2'd0;
    parameter WAIT_FULL = 2'd1;
    parameter READ      = 2'd2;

    reg [1:0] state;
    reg [1:0] next_state;
    reg [7:0] expected;

    always @(posedge clk or posedge reset) begin
        if (reset)
            state <= IDLE;
        else
            state <= next_state;
    end

    always @(*) begin
        case (state)
            IDLE      : next_state = WAIT_FULL;

            WAIT_FULL : if (full_b) next_state = READ;
                        else        next_state = WAIT_FULL;

            READ      : if (empty)  next_state = WAIT_FULL;
                        else        next_state = READ;

            default   : next_state = IDLE;
        endcase
    end

    assign rd_en = (state == READ) && (empty == 0);

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            rx_data     <= 8'd0;
            expected    <= 8'd0;
            error_count <= 0;
        end
        else if (rd_en) begin
            rx_data <= data_out;

            if (data_out != expected)
                error_count <= error_count + 1;

            if (expected == 8'd3)
                expected <= 8'd0;
            else
                expected <= expected + 1;
        end
    end

endmodule
