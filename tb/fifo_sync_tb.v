`timescale 1ns/1ps

module fifo_sync_tb;

    localparam integer DATA_WIDTH = 8;
    localparam integer DEPTH = 8;

    reg clk;
    reg rst_n;
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] wr_data;
    wire [DATA_WIDTH-1:0] rd_data;
    wire full;
    wire empty;
    wire overflow;
    wire underflow;
    wire [$clog2(DEPTH+1)-1:0] count;

    reg [DATA_WIDTH-1:0] expected_queue [0:DEPTH-1];
    integer exp_wr_idx;
    integer exp_rd_idx;
    integer exp_count;
    reg [DATA_WIDTH-1:0] expected_data;

    fifo_sync #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .full(full),
        .empty(empty),
        .overflow(overflow),
        .underflow(underflow),
        .count(count)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task automatic reset_dut;
    begin
        rst_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = {DATA_WIDTH{1'b0}};
        exp_wr_idx = 0;
        exp_rd_idx = 0;
        exp_count = 0;
        expected_data = {DATA_WIDTH{1'b0}};
        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);
    end
    endtask

    task automatic push(input [DATA_WIDTH-1:0] data);
        reg was_full;
    begin
        @(negedge clk);
        was_full = full;
        wr_en = 1'b1;
        rd_en = 1'b0;
        wr_data = data;
        @(posedge clk);
        #1;
        if (overflow !== was_full) begin
            $display("ERROR: overflow flag mismatch. Expected %0b, got %0b", was_full, overflow);
            $fatal;
        end
        if (!was_full) begin
            expected_queue[exp_wr_idx] = data;
            exp_wr_idx = (exp_wr_idx + 1) % DEPTH;
            exp_count = exp_count + 1;
        end
        if (count !== exp_count[$clog2(DEPTH+1)-1:0]) begin
            $display("ERROR: count mismatch after push. Expected %0d, got %0d", exp_count, count);
            $fatal;
        end
        @(negedge clk);
        wr_en = 1'b0;
    end
    endtask

    task automatic pop;
    begin
        @(negedge clk);
        wr_en = 1'b0;
        rd_en = 1'b1;
        expected_data = expected_queue[exp_rd_idx];
        @(posedge clk);
        #1;
        if (!underflow) begin
            if (rd_data !== expected_data) begin
                $display("ERROR: read data mismatch. Expected 0x%0h, got 0x%0h", expected_data, rd_data);
                $fatal;
            end
            exp_rd_idx = (exp_rd_idx + 1) % DEPTH;
            exp_count = exp_count - 1;
        end
        if (count !== exp_count[$clog2(DEPTH+1)-1:0]) begin
            $display("ERROR: count mismatch after pop. Expected %0d, got %0d", exp_count, count);
            $fatal;
        end
        @(negedge clk);
        rd_en = 1'b0;
    end
    endtask

    initial begin
        integer i;

        reset_dut();

        for (i = 0; i < DEPTH; i = i + 1) begin
            push(i + 8'h10);
        end

        if (!full) begin
            $display("ERROR: FIFO should be full after %0d writes", DEPTH);
            $fatal;
        end

        push(8'hFF);
        if (!overflow) begin
            $display("ERROR: overflow flag should assert on write to full FIFO");
            $fatal;
        end

        for (i = 0; i < DEPTH; i = i + 1) begin
            pop();
        end

        if (!empty) begin
            $display("ERROR: FIFO should be empty after %0d reads", DEPTH);
            $fatal;
        end

        pop();
        if (!underflow) begin
            $display("ERROR: underflow flag should assert on read from empty FIFO");
            $fatal;
        end

        // Simultaneous read and write while FIFO holds data.
        push(8'hA1);
        push(8'hB2);

        @(negedge clk);
        wr_en = 1'b1;
        rd_en = 1'b1;
        wr_data = 8'hC3;
        expected_data = expected_queue[exp_rd_idx];
        @(posedge clk);
        #1;
        if (rd_data !== expected_data) begin
            $display("ERROR: simultaneous operation read mismatch. Expected 0x%0h, got 0x%0h", expected_data, rd_data);
            $fatal;
        end
        expected_queue[exp_wr_idx] = 8'hC3;
        exp_wr_idx = (exp_wr_idx + 1) % DEPTH;
        exp_rd_idx = (exp_rd_idx + 1) % DEPTH;
        if (count !== exp_count[$clog2(DEPTH+1)-1:0]) begin
            $display("ERROR: count should remain unchanged during simultaneous read/write");
            $fatal;
        end
        @(negedge clk);
        wr_en = 1'b0;
        rd_en = 1'b0;

        pop();
        if (rd_data !== 8'hB2) begin
            $display("ERROR: expected wrapped data 0xB2, got 0x%0h", rd_data);
            $fatal;
        end

        pop();
        if (rd_data !== 8'hC3) begin
            $display("ERROR: expected wrapped data 0xC3, got 0x%0h", rd_data);
            $fatal;
        end

        if (!empty) begin
            $display("ERROR: FIFO should be empty at end of test");
            $fatal;
        end

        $display("PASS: fifo_sync testbench completed successfully");
        $finish;
    end

endmodule
