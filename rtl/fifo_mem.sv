module fifo_mem #(
    parameter int DATA_WIDTH = 8,
    parameter int DEPTH = 1024,
    localparam int ADDR_WIDTH = $clog2(DEPTH)
)(
    input logic wr_clk,
    input logic wr_en,
    input logic [ADDR_WIDTH-1:0] wr_addr,
    input logic [DATA_WIDTH-1:0] wr_data,
    input logic rd_clk,
    input logic rd_en,
    input logic [ADDR_WIDTH-1:0] rd_addr,

    output logic [DATA_WIDTH-1:0] rd_data
);

endmodule