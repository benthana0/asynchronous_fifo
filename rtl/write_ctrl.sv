module write_ctrl #(
    parameter int DEPTH = 1024,
    parameter int AF_MARGIN = 8,
    localparam int ADDR_WIDTH = $clog2(DEPTH),
    localparam int PTR_WIDTH = ADDR_WIDTH + 1
)(
    input  logic wr_clk,
    input  logic wr_rst_n,
    input  logic wr_en,
    input  logic [PTR_WIDTH-1:0] rd_gray_sync,

    output logic wr_accept,
    output logic [ADDR_WIDTH-1:0] wr_addr,
    output logic [PTR_WIDTH-1:0] wr_gray,
    output logic full,
    output logic overflow,
    output logic almost_full
);

    logic [PTR_WIDTH-1:0] wr_bin;
    logic [PTR_WIDTH-1:0] wr_bin_next;
    logic [PTR_WIDTH-1:0] wr_gray_next;

    logic [PTR_WIDTH-1:0] rd_bin_sync;
    logic [PTR_WIDTH-1:0] wr_occupancy;
    logic almost_full_next;

    logic full_next;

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

    assign wr_accept = wr_en && !full && wr_rst_n;

    assign wr_bin_next = wr_bin + wr_accept;

    //gray code convert using xor
    assign wr_gray_next = wr_bin_next ^ (wr_bin_next >> 1);

    assign wr_addr = wr_bin[ADDR_WIDTH-1:0];

    assign full_next = (wr_gray_next == {~rd_gray_sync[PTR_WIDTH-1:PTR_WIDTH-2], rd_gray_sync[PTR_WIDTH-3:0]});
    
    assign rd_bin_sync = gray_to_bin(rd_gray_sync);

    assign wr_occupancy = wr_bin_next - rd_bin_sync;

    assign almost_full_next = (wr_occupancy >= (DEPTH - AF_MARGIN));

    always_ff @(posedge wr_clk or negedge wr_rst_n) begin
        if (!wr_rst_n) begin
            wr_bin <= '0;
            wr_gray <= '0;
            full <= '0;
            overflow <= 1'b0;
            almost_full <= 1'b0;
        end
        else begin
            wr_bin <= wr_bin_next;
            wr_gray <= wr_gray_next;
            full <= full_next;
            overflow <= wr_en && full;
            almost_full <= almost_full_next;
        end
    end

endmodule