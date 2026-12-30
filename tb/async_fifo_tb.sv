`timescale 1ns/1ps

module async_fifo_tb;

    localparam int DATA_WIDTH = 8;
    localparam int DEPTH = 8;
    localparam int AF_MARGIN = 2;
    localparam int AE_MARGIN = 2;

    logic rst_n = 1;

    logic wr_clk = 0;
    logic wr_en;
    logic [DATA_WIDTH-1:0] wr_data;
    logic full;
    logic almost_full;
    logic overflow;

    logic rd_clk = 0;
    logic rd_en;
    logic [DATA_WIDTH-1:0] rd_data;
    logic rd_valid;
    logic empty;
    logic almost_empty;
    logic underflow;

    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH),
        .AF_MARGIN(AF_MARGIN),
        .AE_MARGIN(AE_MARGIN)
    ) dut (
        .rst_n(rst_n),

        .wr_clk(wr_clk),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .almost_full(almost_full),
        .overflow(overflow),

        .rd_clk(rd_clk),
        .rd_en(rd_en),
        .rd_data(rd_data),
        .rd_valid(rd_valid),
        .empty(empty),
        .almost_empty(almost_empty),
        .underflow(underflow)
    );

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    task automatic reset_fifo();
        wr_en = 0;
        rd_en = 0;
        wr_data = '0;

        #2;
        rst_n = 0;
        #20;

        if (full !== 0 || empty !== 1 ||
            almost_full !== 0 || almost_empty !== 1 ||
            overflow !== 0 || underflow !== 0 ||
            rd_valid !== 0)
            $fatal(1, "FAIL: Reset flags");

        rst_n = 1;

        repeat (4) @(negedge rd_clk);

        $display("PASS: Reset");
    endtask

    task automatic write_fifo(
        input logic [DATA_WIDTH-1:0] data
    );
        @(negedge wr_clk);

        if (full !== 0)
            $fatal(1, "FAIL: Unexpected full");

        wr_en = 1;
        wr_data = data;

        @(negedge wr_clk);
        wr_en = 0;

        if (overflow !== 0)
            $fatal(1, "FAIL: Unexpected overflow");
    endtask

    task automatic read_check(
        input logic [DATA_WIDTH-1:0] expected
    );
        @(negedge rd_clk);

        if (empty !== 0)
            $fatal(1, "FAIL: Unexpected empty");

        rd_en = 1;

        @(negedge rd_clk);
        rd_en = 0;

        if (rd_valid !== 1)
            $fatal(1, "FAIL: Missing rd_valid");

        if (rd_data !== expected)
            $fatal(1, "FAIL: Expected %h, received %h",
                   expected, rd_data);

        if (underflow !== 0)
            $fatal(1, "FAIL: Unexpected underflow");
    endtask

    task automatic settle();
        fork
            repeat (4) @(negedge wr_clk);
            repeat (4) @(negedge rd_clk);
        join
    endtask

    initial begin

        reset_fifo();

        write_fifo(8'hA5);
        settle();

        if (empty !== 0)
            $fatal(1, "FAIL: Empty did not clear");

        read_check(8'hA5);

        if (empty !== 1)
            $fatal(1, "FAIL: Empty did not assert");

        $display("PASS: Single write and read");

        settle();

        for (int i = 0; i < DEPTH; i++) begin
            write_fifo(i);

            if (almost_full !== (i + 1 >= DEPTH - AF_MARGIN))
                $fatal(1, "FAIL: Almost-full at occupancy %0d",
                       i + 1);
        end

        if (full !== 1)
            $fatal(1, "FAIL: Full did not assert");

        $display("PASS: Full and almost-full");

        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;

        @(negedge wr_clk);
        wr_en = 0;

        if (overflow !== 1 || full !== 1)
            $fatal(1, "FAIL: Overflow protection");

        @(negedge wr_clk);

        if (overflow !== 0)
            $fatal(1, "FAIL: Overflow did not clear");

        $display("PASS: Overflow protection");

        settle();

        for (int i = 0; i < DEPTH; i++) begin
            read_check(i);

            if (almost_empty !== (DEPTH - i - 1 <= AE_MARGIN))
                $fatal(1, "FAIL: Almost-empty at occupancy %0d",
                       DEPTH - i - 1);
        end

        if (empty !== 1)
            $fatal(1, "FAIL: Empty did not assert");

        $display("PASS: Ordering, empty and almost-empty");

        @(negedge rd_clk);
        rd_en = 1;

        @(negedge rd_clk);
        rd_en = 0;

        if (underflow !== 1 || rd_valid !== 0)
            $fatal(1, "FAIL: Underflow protection");

        @(negedge rd_clk);

        if (underflow !== 0)
            $fatal(1, "FAIL: Underflow did not clear");

        $display("PASS: Underflow protection");

        settle();

        if (full !== 0 || almost_full !== 0)
            $fatal(1, "FAIL: Write-side flag recovery");

        for (int cycle = 0; cycle < 4; cycle++) begin

            for (int i = 0; i < DEPTH; i++)
                write_fifo(cycle * DEPTH + i);

            settle();

            if (full !== 1)
                $fatal(1, "FAIL: Full after wrap");

            for (int i = 0; i < DEPTH; i++)
                read_check(cycle * DEPTH + i);

            settle();

            if (empty !== 1 || full !== 0)
                $fatal(1, "FAIL: Flags after wrap");
        end

        $display("PASS: Pointer wraparound");

        for (int i = 0; i < 4; i++)
            write_fifo(i);

        settle();

        fork
            begin
                for (int i = 4; i < 8; i++)
                    write_fifo(i);
            end

            begin
                for (int i = 0; i < 4; i++)
                    read_check(i);
            end
        join

        settle();

        for (int i = 4; i < 8; i++)
            read_check(i);

        $display("PASS: Concurrent read and write");

        settle();

        write_fifo(8'hAA);
        write_fifo(8'hBB);
        write_fifo(8'hCC);

        settle();

        reset_fifo();

        write_fifo(8'h55);

        settle();

        read_check(8'h55);

        if (empty !== 1)
            $fatal(1, "FAIL: Stale data after reset");

        $display("PASS: Reset during operation");

        $display("ALL DIRECTED FIFO TESTS PASSED");

        $finish;
    end

    // Simulation timeout
    initial begin
        #20000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule