`timescale 1ns / 1ps

module uart_tx #(
    parameter CLKS_PER_BIT = 868
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] data,
    output reg        tx,
    output wire       busy
);

    reg [9:0]  shift;
    reg [3:0]  bits_left;
    reg [15:0] clk_cnt;

    assign busy = (bits_left != 4'd0);

    always @(posedge clk) begin
        if (rst) begin
            tx        <= 1'b1;
            shift     <= 10'h3FF;
            bits_left <= 4'd0;
            clk_cnt   <= 16'd0;
        end else if (!busy) begin
            tx <= 1'b1;
            if (start) begin
                shift     <= {1'b1, data, 1'b0};
                bits_left <= 4'd10;
                clk_cnt   <= 16'd0;
            end
        end else begin
            tx <= shift[0];
            if (clk_cnt == CLKS_PER_BIT - 1) begin
                clk_cnt   <= 16'd0;
                shift     <= {1'b1, shift[9:1]};
                bits_left <= bits_left - 4'd1;
            end else begin
                clk_cnt <= clk_cnt + 16'd1;
            end
        end
    end

endmodule
