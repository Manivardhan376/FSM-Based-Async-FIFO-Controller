`timescale 1ns/1ps
module sync_2ff (
    input  clk,
    input  reset,
    input  d_in,
    output d_out
);
    reg ff1, ff2;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            ff1 <= 0;
            ff2 <= 0;
        end
        else begin
            ff1 <= d_in;
            ff2 <= ff1;
        end
    end

    assign d_out = ff2;
endmodule
