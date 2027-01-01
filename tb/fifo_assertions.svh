//
assert property(
    @(posedge rd_clk)
    disable iff (!dut.rd_rst_n)
    empty |-> !dut.rd_accept
) else $fatal(1, "FAIL: Incorrect read acceptance behavior");

assert property (
    @(posedge wr_clk)
    disable iff (!dut.wr_rst_n)
    dut.wr_rst_n |=> (overflow == $past(wr_en && full))
) else $fatal(1, "FAIL: Incorrect overflow behavior");

assert property (
    @(posedge rd_clk)
    disable iff (!dut.rd_rst_n)
    dut.rd_rst_n |=> (underflow == $past(rd_en && empty))
) else $fatal(1, "FAIL: Incorrect underflow behavior");

assert property (
    @(posedge rd_clk)
    disable iff (!dut.rd_rst_n)
    dut.rd_rst_n |=> (rd_valid == $past(rd_en && !empty))
) else $fatal(1, "FAIL: Incorrect rd_valid behavior");

assert property (
    @(posedge wr_clk)
    disable iff (!dut.wr_rst_n)
    full |-> !dut.wr_accept
) else $fatal(1, "FAIL: Incorrect write acceptance behavior");

assert property (
    @(posedge wr_clk)
    disable iff (!dut.wr_rst_n)
    dut.wr_accept |=> (
        dut.u_write_ctrl.wr_bin == $past(dut.u_write_ctrl.wr_bin) + 1'b1
    )
) else $fatal(1, "FAIL: Write pointer increment");

assert property (
    @(posedge wr_clk)
    disable iff (!dut.wr_rst_n)
    !dut.wr_accept |=> $stable(dut.u_write_ctrl.wr_bin)
) else $fatal(1, "FAIL: Write pointer changed without acceptance");

assert property (
    @(posedge rd_clk)
    disable iff (!dut.rd_rst_n)
    dut.rd_accept |=> (
        dut.u_read_ctrl.rd_bin == $past(dut.u_read_ctrl.rd_bin) + 1'b1
    )
) else $fatal(1, "FAIL: Read pointer increment");

assert property (
    @(posedge rd_clk)
    disable iff (!dut.rd_rst_n)
    !dut.rd_accept |=> $stable(dut.u_read_ctrl.rd_bin)
) else $fatal(1, "FAIL: Read pointer changed without acceptance");

assert property (
    @(posedge wr_clk)
    disable iff (!dut.wr_rst_n)
    dut.wr_rst_n |=> (!$isunknown(dut.wr_gray) && $onehot0(dut.wr_gray ^ $past(dut.wr_gray))
    )
) else $fatal(1, "FAIL: Invalid write Gray transition");

assert property (
    @(posedge rd_clk)
    disable iff (!dut.rd_rst_n)
    dut.rd_rst_n |=> (!$isunknown(dut.rd_gray) && $onehot0(dut.rd_gray ^ $past(dut.rd_gray))
    )
) else $fatal(1, "FAIL: Invalid read Gray transition");

assert property (
    @(posedge wr_clk)
    disable iff (!dut.wr_rst_n)
    dut.wr_gray == (dut.u_write_ctrl.wr_bin ^ (dut.u_write_ctrl.wr_bin >> 1)
    )
) else $fatal(1, "FAIL: Incorrect write Gray encoding");

assert property (
    @(posedge rd_clk)
    disable iff (!dut.rd_rst_n)
    dut.rd_gray == (dut.u_read_ctrl.rd_bin ^ (dut.u_read_ctrl.rd_bin >> 1)
    )
) else $fatal(1, "FAIL: Incorrect read Gray encoding");

assert property (
    @(posedge wr_clk)
    !dut.wr_rst_n |-> (
        dut.u_write_ctrl.wr_bin == '0 &&
        dut.wr_gray == '0 &&
        dut.rd_gray_sync == '0 &&
        !full &&
        !almost_full &&
        !overflow &&
        !dut.wr_accept
    )
) else $fatal(1, "FAIL: Write domain reset");

assert property (
    @(posedge rd_clk)
    !dut.rd_rst_n |-> (
        dut.u_read_ctrl.rd_bin == '0 &&
        dut.rd_gray == '0 &&
        dut.wr_gray_sync == '0 &&
        empty &&
        almost_empty &&
        !underflow &&
        !rd_valid &&
        !dut.rd_accept
    )
) else $fatal(1, "FAIL: Read domain reset");