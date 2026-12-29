`timescale 1ns/1ps

module fifo_mem_tb;

    localparam int DATA_WIDTH = 8;
    localparam int DEPTH = 8;
    localparam int ADDR_WIDTH = $clog2(DEPTH);

    logic wr_clk;
    logic wr_en;
    logic [ADDR_WIDTH-1:0] wr_addr;
    logic [DATA_WIDTH-1:0] wr_data;

    logic rd_clk;
    logic rd_en;
    logic [ADDR_WIDTH-1:0] rd_addr;
    logic [DATA_WIDTH-1:0] rd_data;

    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .wr_clk(wr_clk),
        .wr_en(wr_en),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .rd_clk(rd_clk),
        .rd_en(rd_en),
        .rd_addr(rd_addr),
        .rd_data(rd_data)
    );

    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;
    end

    task automatic write_mem(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] data
    );
        @(negedge wr_clk);
        wr_en = 1;
        wr_addr = addr;
        wr_data = data;

        @(negedge wr_clk);
        wr_en = 0;
    endtask

    task automatic read_check(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] expected
    );
        @(negedge rd_clk);
        rd_en = 1;
        rd_addr = addr;

        @(negedge rd_clk);
        rd_en = 0;

        if (rd_data !== expected)
            $fatal(1, "FAIL: addr=%d expected=%h actual=%h",
                addr, expected, rd_data);
        else
            $display("PASS: addr=%d data=%h", addr, rd_data);
    endtask

    initial begin
        wr_en = 0;
        wr_addr = 0;
        wr_data = 0;
        rd_en = 0;
        rd_addr = 0;

        write_mem(0, 8'hA5);
        write_mem(3, 8'hFF);
        write_mem(7, 8'h42);

        read_check(0, 8'hA5);
        read_check(3, 8'hFF);
        read_check(7, 8'h42);

        write_mem(3, 8'h12);
        read_check(3, 8'h12);

        @(negedge wr_clk);
        wr_en = 0;
        wr_addr = 3;
        wr_data = 8'h99;

        @(negedge wr_clk);
        read_check(3, 8'h12);

        rd_addr = 7;
        repeat (2) @(negedge rd_clk);

        if (rd_data !== 8'h12)
            $fatal(1, "FAIL: Read output did not hold");

        fork
            write_mem(2, 8'h55);
            read_check(0, 8'hA5);
        join

        read_check(2, 8'h55);

        $display("ALL MEMORY TESTS PASSED");
        $finish;
    end

endmodule