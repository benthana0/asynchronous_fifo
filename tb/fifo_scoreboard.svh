//ref model
logic [DATA_WIDTH-1:0] ref_queue[$];
logic [DATA_WIDTH-1:0] expected_data;
int write_count = 0;
int read_count = 0;
int discard_count = 0;

logic wr_pending = 0;
logic rd_pending = 0;
logic [DATA_WIDTH-1:0] captured_wr_data;
event scoreboard_event;
logic check_read = 0;

//write monitor
always @(posedge wr_clk) begin
    if (wr_en && !full && dut.wr_rst_n) begin
        wr_pending = 1;
        captured_wr_data = wr_data;
        -> scoreboard_event;
    end
end

//read monitor
always @(posedge rd_clk) begin
    if (rd_en && !empty && dut.rd_rst_n) begin
        rd_pending = 1;
        -> scoreboard_event;
    end
end

always @(scoreboard_event or negedge rst_n) begin
    #0;
    if (!rst_n) begin
        if (ref_queue.size() > 0)
            reset_occupied_hits++;

        discard_count += ref_queue.size();
        ref_queue.delete();

        wr_pending = 0;
        rd_pending = 0;
        check_read = 0;
    end

    else begin
        if (wr_pending && rd_pending)
            simultaneous_hits++;
        if (rd_pending && ref_queue.size() == 0)
            $fatal(1, "FAIL: Accepted read while model empty");

        if (wr_pending && ref_queue.size() >= DEPTH)
            $fatal(1, "FAIL: Accepted write while model full");

        //rd
        if (rd_pending) begin
            expected_data = ref_queue.pop_front();
            read_count++;
            check_read = 1;
        end

        //wr
        if (wr_pending) begin
            ref_queue.push_back(captured_wr_data);
            write_count++;
        end
        wr_pending = 0;
        rd_pending = 0;
    end
end

//rd check
always @(negedge rd_clk) begin
    if (rst_n && dut.rd_rst_n) begin
        if (check_read) begin
            assert (rd_valid)
                else $fatal(1, "FAIL: Missing rd_valid");

            assert (rd_data == expected_data)
                else $fatal(1, "FAIL: Expected %h, received %h", expected_data, rd_data);
            check_read = 0;
        end
        else begin
            assert (!rd_valid)
                else $fatal(1, "FAIL: Unexpected rd_valid");
        end
    end
end