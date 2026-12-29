`timescale 1ns/1ps

module sync_tb;

    logic clk = 0;
    logic arst_n;
    logic rst_n;

    logic [3:0] async_in;
    logic [3:0] sync_out;

    always #5 clk = ~clk;

    reset_sync reset_dut (
        .clk(clk),
        .arst_n(arst_n),
        .rst_n(rst_n)
    );

    cdc_sync #(
        .WIDTH(4)
    ) cdc_dut (
        .clk(clk),
        .rst_n(rst_n),
        .async_in(async_in),
        .sync_out(sync_out)
    );

    initial begin
        arst_n = 1;
        async_in = 4'b0000;

        #2;
        arst_n = 0;
        #1;

        if (rst_n !== 0 || sync_out !== 0)
            $fatal(1, "FAIL: Reset assertion");

        #5;
        arst_n = 1;

        @(negedge clk);
        @(negedge clk);

        if (rst_n !== 0)
            $fatal(1, "FAIL: Early reset release");

        @(negedge clk);

        if (rst_n !== 1)
            $fatal(1, "FAIL: Reset release");

        $display("PASS: Reset synchronization");

        async_in = 4'b0001;

        @(negedge clk);

        if (sync_out !== 4'b0000)
            $fatal(1, "FAIL: Early pointer update");

        @(negedge clk);

        if (sync_out !== 4'b0001)
            $fatal(1, "FAIL: Pointer synchronization");

        $display("PASS: Pointer synchronization");

        #2;
        arst_n = 0;
        #1;

        if (rst_n !== 0 || sync_out !== 0)
            $fatal(1, "FAIL: Reset during operation");

        $display("PASS: Reset during operation");
        $display("ALL SYNCHRONIZER TESTS PASSED");

        $finish;
    end

endmodule