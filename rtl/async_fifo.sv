module async_fifo #(
    parameter int DATA_WIDTH = 8,
    parameter int DEPTH = 1024,
    parameter int AF_MARGIN = 8,
    parameter int AE_MARGIN = 8,
    localparam int ADDR_WIDTH = $clog2(DEPTH),
    localparam int PTR_WIDTH = ADDR_WIDTH + 1
)(
    input  logic rst_n,

    //write
    input  logic wr_clk,
    input  logic wr_en,
    input  logic [DATA_WIDTH-1:0] wr_data,
    output logic full,
    output logic almost_full,
    output logic overflow,

    //read
    input  logic rd_clk,
    input  logic rd_en,
    output logic [DATA_WIDTH-1:0] rd_data,
    output logic rd_valid,
    output logic empty,
    output logic almost_empty,
    output logic underflow
);

    initial begin
        if (DATA_WIDTH < 1)
            $fatal(1, "DATA_WIDTH must be positive");

        if (DEPTH < 4 || (DEPTH & (DEPTH - 1)) != 0)
            $fatal(1, "DEPTH must be a power of two >= 4");

        if (AF_MARGIN < 1 || AF_MARGIN >= DEPTH)
            $fatal(1, "Invalid AF_MARGIN");

        if (AE_MARGIN < 1 || AE_MARGIN >= DEPTH)
            $fatal(1, "Invalid AE_MARGIN");
    end

    //local rst
    logic wr_rst_n;
    logic rd_rst_n;

    //memory ctrl
    logic wr_accept;
    logic rd_accept;

    logic [ADDR_WIDTH-1:0] wr_addr;
    logic [ADDR_WIDTH-1:0] rd_addr;

    logic [PTR_WIDTH-1:0] wr_gray;
    logic [PTR_WIDTH-1:0] rd_gray;

    logic [PTR_WIDTH-1:0] wr_gray_sync;
    logic [PTR_WIDTH-1:0] rd_gray_sync;

    reset_sync u_wr_reset (
        .clk(wr_clk),
        .arst_n(rst_n),
        .rst_n(wr_rst_n)
    );

    reset_sync u_rd_reset (
        .clk(rd_clk),
        .arst_n(rst_n),
        .rst_n(rd_rst_n)
    );

    cdc_sync #(
        .WIDTH(PTR_WIDTH)
    ) u_wr_ptr_sync (
        .clk(rd_clk),
        .rst_n(rd_rst_n),
        .async_in(wr_gray),
        .sync_out(wr_gray_sync)
    );

    cdc_sync #(
        .WIDTH(PTR_WIDTH)
    ) u_rd_ptr_sync (
        .clk(wr_clk),
        .rst_n(wr_rst_n),
        .async_in(rd_gray),
        .sync_out(rd_gray_sync)
    );

    write_ctrl #(
        .DEPTH(DEPTH),
        .AF_MARGIN(AF_MARGIN)
    ) u_write_ctrl (
        .wr_clk(wr_clk),
        .wr_rst_n(wr_rst_n),
        .wr_en(wr_en),
        .rd_gray_sync(rd_gray_sync),
        .wr_accept(wr_accept),
        .wr_addr(wr_addr),
        .wr_gray(wr_gray),
        .full(full),
        .almost_full(almost_full),
        .overflow(overflow)
    );

    read_ctrl #(
        .DEPTH(DEPTH),
        .AE_MARGIN(AE_MARGIN)
    ) u_read_ctrl (
        .rd_clk(rd_clk),
        .rd_rst_n(rd_rst_n),
        .rd_en(rd_en),
        .wr_gray_sync(wr_gray_sync),
        .rd_accept(rd_accept),
        .rd_addr(rd_addr),
        .rd_gray(rd_gray),
        .empty(empty),
        .almost_empty(almost_empty),
        .underflow(underflow),
        .rd_valid(rd_valid)
    );

    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) u_fifo_mem (
        .wr_clk(wr_clk),
        .wr_en(wr_accept),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .rd_clk(rd_clk),
        .rd_en(rd_accept),
        .rd_addr(rd_addr),
        .rd_data(rd_data)
    );

endmodule