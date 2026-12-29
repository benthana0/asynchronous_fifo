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

    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    always_ff @(posedge wr_clk) begin
        if (wr_en) 
            mem[wr_addr] <= wr_data;
    end

    always_ff @(posedge rd_clk) begin
        if (rd_en)
            rd_data <= mem[rd_addr];
    end




endmodule