module read_ctrl #(
    parameter int DEPTH = 1024,
    parameter int AE_MARGIN = 8,
    localparam int ADDR_WIDTH = $clog2(DEPTH),
    localparam int PTR_WIDTH = ADDR_WIDTH + 1    
)(
    input  logic rd_clk,
    input  logic rd_rst_n,
    input  logic rd_en,
    input  logic [PTR_WIDTH-1:0] wr_gray_sync,

    output logic rd_accept,
    output logic [ADDR_WIDTH-1:0] rd_addr,
    output logic [PTR_WIDTH-1:0] rd_gray,
    output logic empty,
    output logic rd_valid,
    output logic underflow,
    output logic almost_empty
);

    logic [PTR_WIDTH-1:0] rd_bin;
    logic [PTR_WIDTH-1:0] rd_bin_next;
    logic [PTR_WIDTH-1:0] rd_gray_next;
    
    logic [PTR_WIDTH-1:0] wr_bin_sync;
    logic [PTR_WIDTH-1:0] rd_occupancy;
    logic almost_empty_next;

    logic empty_next;

    function automatic logic [PTR_WIDTH-1:0] gray_to_bin(
        input logic [PTR_WIDTH-1:0] gray
    );
        logic [PTR_WIDTH-1:0] binary;

        binary[PTR_WIDTH-1] = gray[PTR_WIDTH-1];

        for (int i = PTR_WIDTH-2; i >= 0; i--) begin
            binary[i] = binary[i+1] ^ gray[i];
        end

        return binary;
    endfunction

    assign rd_accept = 	rd_en && !empty && rd_rst_n;

    assign rd_bin_next = rd_bin + rd_accept;

    //gray code convert using xor
    assign rd_gray_next = rd_bin_next ^ (rd_bin_next >> 1);

    assign rd_addr = rd_bin[ADDR_WIDTH-1:0];

    assign empty_next = (rd_gray_next == wr_gray_sync);

    assign wr_bin_sync = gray_to_bin(wr_gray_sync);

    assign rd_occupancy = wr_bin_sync - rd_bin_next;

    assign almost_empty_next = (rd_occupancy <= AE_MARGIN);

    always_ff @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n) begin
            rd_bin <= '0;
            rd_gray <= '0;
            empty <= 1'b1;
            rd_valid <= 1'b0;
            underflow <= 1'b0;
            almost_empty <= 1'b1;
        end
        else begin
            rd_bin <= rd_bin_next;
            rd_gray <= rd_gray_next;
            empty <= empty_next;
            rd_valid <= rd_accept;
            underflow <= rd_en && empty;
            almost_empty <= almost_empty_next;
        end
    end

endmodule