`timescale 1ns/1ps

module async_fifo_tb;

    localparam int DATA_WIDTH = 8;
    localparam int DEPTH = 1024;
    localparam int AF_MARGIN = 8;
    localparam int AE_MARGIN = 8;
    localparam int SEED = 98765;

    localparam real WR_PERIOD = 10.0;
    localparam real RD_PERIOD = 14.0;
    localparam real RD_PHASE = 0.0;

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

    always #(WR_PERIOD / 2.0) wr_clk = ~wr_clk;

    initial begin
        #(RD_PHASE);
        forever #(RD_PERIOD / 2.0) rd_clk = ~rd_clk;
    end

    `include "fifo_coverage.svh"
    `include "fifo_scoreboard.svh"
    `include "fifo_tasks.svh"
    `include "fifo_assertions.svh"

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

        settle();

        continuous_write(DEPTH);
        settle();

        assert (full)
            else $fatal(1, "FAIL: Continuous fill");

        continuous_read(DEPTH);
        settle();

        assert (empty)
            else $fatal(1, "FAIL: Continuous drain");

        $display("PASS: Continuous transactions");

        $display("ALL DIRECTED FIFO TESTS PASSED");

        $display("Starting randomized test: SEED = %0d", SEED);

        fork
            random_write(51200, 70, SEED);
            random_read(51200, 60, SEED + 1);
        join

        drain_fifo();

        $display("PASS: Randomized transactions");

        @(posedge rd_clk);
        $display("--------------------------------");
        $display("SCOREBOARD SUMMARY");
        $display("Accepted writes: %0d", write_count);
        $display("Accepted reads:  %0d", read_count);
        $display("Discarded words: %0d", discard_count);
        $display("Remaining words: %0d", ref_queue.size());
        $display("--------------------------------");

        assert (ref_queue.size() == 0)
            else $fatal(1, "FAIL: Reference queue not empty");

        assert (write_count == read_count + discard_count)
            else $fatal(1, "FAIL: Transaction count mismatch");

        $display("ALL SCOREBOARD CHECKS PASSED");

        print_coverage();

        $finish;
    end

    //timeout
    initial begin
        #2000000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule




