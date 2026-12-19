`timescale 1ns/1ps
module write_fsm (
    input            clk,
    input            reset,
    input            full,
    input            empty_a,
    output           wr_en,
    output reg [7:0] wr_data
);

    parameter IDLE       = 2'd0;
    parameter WRITE      = 2'd1;
    parameter WAIT_EMPTY = 2'd2;

    reg [1:0] state;
    reg [1:0] next_state;

    always @(posedge clk or posedge reset) begin
        if (reset)
            state <= IDLE;
        else
            state <= next_state;
    end

    always @(*) begin
        case (state)
            IDLE       : next_state = WRITE;

            WRITE      : if (full)    next_state = WAIT_EMPTY;
                         else         next_state = WRITE;

            WAIT_EMPTY : if (empty_a) next_state = WRITE;
                         else         next_state = WAIT_EMPTY;

            default    : next_state = IDLE;
        endcase
    end

    assign wr_en = (state == WRITE) && (full == 0);

    always @(posedge clk or posedge reset) begin
        if (reset)
            wr_data <= 8'd0;
        else if (wr_en) begin
            if (wr_data == 8'd3)
                wr_data <= 8'd0;
            else
                wr_data <= wr_data + 1;
        end
    end

endmodule
