`timescale 1ns/1ps

module monitor (
    input clkA,
    input clkB,
    input wr_en,
    input full,
    input rd_en,
    input empty
);
    integer writes, reads;
    integer write_when_full;
    integer read_when_empty;
    integer overlap;
    integer full_events;
    integer empty_events;
    integer full_cycles, empty_cycles;
    real    t_first_full, t_first_empty;
    reg     prev_full, prev_empty;
    reg     was_not_empty;

    initial begin
        writes = 0; reads = 0;
        write_when_full = 0; read_when_empty = 0; overlap = 0;
        full_events = 0; empty_events = 0;
        full_cycles = 0; empty_cycles = 0;
        t_first_full = 0; t_first_empty = 0;
        prev_full = 0; prev_empty = 1; was_not_empty = 0;
    end

    always @(posedge clkA) begin
        if (wr_en)          writes = writes + 1;
        if (wr_en && full)  write_when_full = write_when_full + 1;
        if (full)           full_cycles = full_cycles + 1;
        if (full && !prev_full) begin
            full_events = full_events + 1;
            if (full_events == 1) t_first_full = $realtime;
        end
        prev_full = full;
    end

    always @(posedge clkB) begin
        if (rd_en)          reads = reads + 1;
        if (rd_en && empty) read_when_empty = read_when_empty + 1;
        if (empty)          empty_cycles = empty_cycles + 1;
        if (!empty)         was_not_empty = 1;
        if (empty && !prev_empty && was_not_empty) begin
            empty_events = empty_events + 1;
            if (empty_events == 1) t_first_empty = $realtime;
        end
        prev_empty = empty;
    end

    always @(wr_en or rd_en) begin
        if (wr_en && rd_en) overlap = overlap + 1;
    end
endmodule

module tb_async_fifo;

    reg reset;

    reg  c1_clkA, c1_clkB;
    wire c1_wr_en, c1_full, c1_rd_en, c1_empty;
    wire [7:0] c1_wr_data, c1_rd_data, c1_rx_data;
    wire [31:0] c1_err;

    reg  c2_clkA, c2_clkB;
    wire c2_wr_en, c2_full, c2_rd_en, c2_empty;
    wire [7:0] c2_wr_data, c2_rd_data, c2_rx_data;
    wire [31:0] c2_err;

    reg  c3_clkA, c3_clkB;
    wire c3_wr_en, c3_full, c3_rd_en, c3_empty;
    wire [7:0] c3_wr_data, c3_rd_data, c3_rx_data;
    wire [31:0] c3_err;

    top_async_fifo C1 (.clkA(c1_clkA), .clkB(c1_clkB), .reset(reset),
                    .wr_en(c1_wr_en), .wr_data(c1_wr_data), .full(c1_full),
                    .rd_en(c1_rd_en), .rd_data(c1_rd_data), .empty(c1_empty),
                    .rx_data(c1_rx_data), .error_count(c1_err));

    top_async_fifo C2 (.clkA(c2_clkA), .clkB(c2_clkB), .reset(reset),
                    .wr_en(c2_wr_en), .wr_data(c2_wr_data), .full(c2_full),
                    .rd_en(c2_rd_en), .rd_data(c2_rd_data), .empty(c2_empty),
                    .rx_data(c2_rx_data), .error_count(c2_err));

    top_async_fifo C3 (.clkA(c3_clkA), .clkB(c3_clkB), .reset(reset),
                    .wr_en(c3_wr_en), .wr_data(c3_wr_data), .full(c3_full),
                    .rd_en(c3_rd_en), .rd_data(c3_rd_data), .empty(c3_empty),
                    .rx_data(c3_rx_data), .error_count(c3_err));

    monitor M1 (.clkA(c1_clkA), .clkB(c1_clkB), .wr_en(c1_wr_en), .full(c1_full), .rd_en(c1_rd_en), .empty(c1_empty));
    monitor M2 (.clkA(c2_clkA), .clkB(c2_clkB), .wr_en(c2_wr_en), .full(c2_full), .rd_en(c2_rd_en), .empty(c2_empty));
    monitor M3 (.clkA(c3_clkA), .clkB(c3_clkB), .wr_en(c3_wr_en), .full(c3_full), .rd_en(c3_rd_en), .empty(c3_empty));

    initial begin c1_clkA = 0; forever #5     c1_clkA = ~c1_clkA; end
    initial begin c1_clkB = 0; #2.3; forever #5     c1_clkB = ~c1_clkB; end

    initial begin c2_clkA = 0; forever #5     c2_clkA = ~c2_clkA; end
    initial begin c2_clkB = 0; #2.3; forever #6.667 c2_clkB = ~c2_clkB; end

    initial begin c3_clkA = 0; forever #6.667 c3_clkA = ~c3_clkA; end
    initial begin c3_clkB = 0; #2.3; forever #5     c3_clkB = ~c3_clkB; end

    initial begin
        reset = 1;
        #97.3 reset = 0;
    end

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(1, tb_async_fifo);
    end

    initial begin
        #10000;

        $display("");
        $display("===== CASE 1 : clkA=100MHz clkB=100MHz =====");
        $display("writes=%0d reads=%0d  FULL events=%0d  EMPTY events=%0d", M1.writes, M1.reads, M1.full_events, M1.empty_events);
        $display("first FULL at %0.1f ns, first EMPTY at %0.1f ns", M1.t_first_full, M1.t_first_empty);
        $display("write when full=%0d  read when empty=%0d  read+write together=%0d  wrong data=%0d",
                  M1.write_when_full, M1.read_when_empty, M1.overlap, c1_err);
        if (M1.write_when_full==0 && M1.read_when_empty==0 && M1.overlap==0 && c1_err==0 && M1.reads>0 && M1.full_events>0 && M1.empty_events>0)
            $display("CASE 1 PASS");
        else
            $display("CASE 1 FAIL");

        $display("");
        $display("===== CASE 2 : clkA=100MHz clkB=75MHz =====");
        $display("writes=%0d reads=%0d  FULL events=%0d  EMPTY events=%0d", M2.writes, M2.reads, M2.full_events, M2.empty_events);
        $display("first FULL at %0.1f ns, first EMPTY at %0.1f ns", M2.t_first_full, M2.t_first_empty);
        $display("write when full=%0d  read when empty=%0d  read+write together=%0d  wrong data=%0d",
                  M2.write_when_full, M2.read_when_empty, M2.overlap, c2_err);
        if (M2.write_when_full==0 && M2.read_when_empty==0 && M2.overlap==0 && c2_err==0 && M2.reads>0 && M2.full_events>0 && M2.empty_events>0)
            $display("CASE 2 PASS");
        else
            $display("CASE 2 FAIL");

        $display("");
        $display("===== CASE 3 : clkA=75MHz clkB=100MHz =====");
        $display("writes=%0d reads=%0d  FULL events=%0d  EMPTY events=%0d", M3.writes, M3.reads, M3.full_events, M3.empty_events);
        $display("first FULL at %0.1f ns, first EMPTY at %0.1f ns", M3.t_first_full, M3.t_first_empty);
        $display("write when full=%0d  read when empty=%0d  read+write together=%0d  wrong data=%0d",
                  M3.write_when_full, M3.read_when_empty, M3.overlap, c3_err);
        if (M3.write_when_full==0 && M3.read_when_empty==0 && M3.overlap==0 && c3_err==0 && M3.reads>0 && M3.full_events>0 && M3.empty_events>0)
            $display("CASE 3 PASS");
        else
            $display("CASE 3 FAIL");

        $finish;
    end

endmodule
