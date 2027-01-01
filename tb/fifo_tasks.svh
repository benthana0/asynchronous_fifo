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

task automatic continuous_write(input int count);
    for (int i = 0; i < count; i++) begin
        @(negedge wr_clk);

        if (full !== 0)
            $fatal(1, "FAIL: Unexpected full");

        wr_en = 1;
        wr_data = i;
    end

    @(negedge wr_clk);
    wr_en = 0;
endtask

task automatic continuous_read(input int count);
    for (int i = 0; i < count; i++) begin
        @(negedge rd_clk);

        if (empty !== 0)
            $fatal(1, "FAIL: Unexpected empty");

        rd_en = 1;
    end

    @(negedge rd_clk);
    rd_en = 0;
endtask

task automatic random_write(
    input int cycles,
    input int probability,
    input int seed
);
    int unsigned dummy;
    dummy = $urandom(seed);
    repeat (cycles) begin
        @(negedge wr_clk);

        wr_en = ($urandom_range(99, 0) < probability);
        wr_data = $urandom();
    end

    @(negedge wr_clk);
    wr_en = 0;
endtask

task automatic random_read(
    input int cycles,
    input int probability,
    input int seed
);
    int unsigned dummy;
    dummy = $urandom(seed);
    repeat (cycles) begin
        @(negedge rd_clk);

        rd_en = ($urandom_range(99, 0) < probability);
    end

    @(negedge rd_clk);
    rd_en = 0;
endtask

task automatic drain_fifo();
    settle();

    continuous_read(ref_queue.size());

    settle();

    assert (empty)
        else $fatal(1, "FAIL: FIFO not empty after drain");

    assert (ref_queue.size() == 0)
        else $fatal(1, "FAIL: Reference queue not empty");
endtask