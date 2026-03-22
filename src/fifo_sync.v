module fifo_sync #(
    parameter integer DATA_WIDTH = 8,
    parameter integer DEPTH = 16
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  wr_en,
    input  wire                  rd_en,
    input  wire [DATA_WIDTH-1:0] wr_data,
    output reg  [DATA_WIDTH-1:0] rd_data,
    output wire                  full,
    output wire                  empty,
    output wire                  overflow,
    output wire                  underflow,
    output wire [$clog2(DEPTH+1)-1:0] count
);

    localparam integer ADDR_WIDTH = (DEPTH <= 2) ? 1 : $clog2(DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;
    reg [$clog2(DEPTH+1)-1:0] count_reg;
    reg overflow_reg;
    reg underflow_reg;

    wire write_ok;
    wire read_ok;

    assign full = (count_reg == DEPTH);
    assign empty = (count_reg == 0);
    assign overflow = overflow_reg;
    assign underflow = underflow_reg;
    assign count = count_reg;

    assign write_ok = wr_en && !full;
    assign read_ok = rd_en && !empty;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr       <= {ADDR_WIDTH{1'b0}};
            rd_ptr       <= {ADDR_WIDTH{1'b0}};
            count_reg    <= {($clog2(DEPTH+1)){1'b0}};
            rd_data      <= {DATA_WIDTH{1'b0}};
            overflow_reg <= 1'b0;
            underflow_reg<= 1'b0;
        end else begin
            overflow_reg <= wr_en && full;
            underflow_reg<= rd_en && empty;

            if (write_ok) begin
                mem[wr_ptr] <= wr_data;
                if (wr_ptr == DEPTH - 1) begin
                    wr_ptr <= {ADDR_WIDTH{1'b0}};
                end else begin
                    wr_ptr <= wr_ptr + 1'b1;
                end
            end

            if (read_ok) begin
                rd_data <= mem[rd_ptr];
                if (rd_ptr == DEPTH - 1) begin
                    rd_ptr <= {ADDR_WIDTH{1'b0}};
                end else begin
                    rd_ptr <= rd_ptr + 1'b1;
                end
            end

            case ({write_ok, read_ok})
                2'b10: count_reg <= count_reg + 1'b1;
                2'b01: count_reg <= count_reg - 1'b1;
                default: count_reg <= count_reg;
            endcase
        end
    end

endmodule
