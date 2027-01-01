int full_hits = 0;
int empty_hits = 0;
int almost_full_hits = 0;
int almost_empty_hits = 0;

int overflow_hits = 0;
int underflow_hits = 0;

int wr_wrap_hits = 0;
int rd_wrap_hits = 0;

int simultaneous_hits = 0;
int reset_occupied_hits = 0;

logic prev_full = 0;
logic prev_almost_full = 0;

logic prev_empty = 1;
logic prev_almost_empty = 1;

always @(negedge wr_clk or negedge dut.wr_rst_n) begin
    if (!dut.wr_rst_n) begin
        prev_full = 0;
        prev_almost_full = 0;
    end
    else begin

        if (full && !prev_full)
            full_hits++;

        if (almost_full && !prev_almost_full)
            almost_full_hits++;

        if (overflow)
            overflow_hits++;

        prev_full = full;
        prev_almost_full = almost_full;
    end
end

always @(negedge rd_clk or negedge dut.rd_rst_n) begin
    if (!dut.rd_rst_n) begin
        prev_empty = 1;
        prev_almost_empty = 1;
    end
    else begin

        if (empty && !prev_empty)
            empty_hits++;

        if (almost_empty && !prev_almost_empty)
            almost_empty_hits++;

        if (underflow)
            underflow_hits++;

        prev_empty = empty;
        prev_almost_empty = almost_empty;
    end
end

always @(posedge wr_clk) begin
    if (dut.wr_rst_n && dut.wr_accept && dut.wr_addr == DEPTH - 1)
        wr_wrap_hits++;
end

always @(posedge rd_clk) begin
    if (dut.rd_rst_n && dut.rd_accept && dut.rd_addr == DEPTH - 1)
        rd_wrap_hits++;
end

task automatic print_coverage();

    $display("--------------------------------");
    $display("FUNCTIONAL COVERAGE SUMMARY");
    $display("Full:               %0d", full_hits);
    $display("Empty:              %0d", empty_hits);
    $display("Almost full:        %0d", almost_full_hits);
    $display("Almost empty:       %0d", almost_empty_hits);
    $display("Overflow:           %0d", overflow_hits);
    $display("Underflow:          %0d", underflow_hits);
    $display("Write wraps:        %0d", wr_wrap_hits);
    $display("Read wraps:         %0d", rd_wrap_hits);
    $display("Simultaneous:       %0d", simultaneous_hits);
    $display("Reset occupied:     %0d", reset_occupied_hits);
    $display("--------------------------------");

endtask