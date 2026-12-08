`timescale 1ns / 1ps

module timebase #(
    parameter DIVIDER = 100_000_000
)(
    input  wire clk,
    input  wire rst,
    output reg  tick_1hz
);

    reg [26:0] cnt;

    always @(posedge clk) begin
        if (rst) begin
            cnt      <= 27'd0;
            tick_1hz <= 1'b0;
        end else if (cnt == DIVIDER - 1) begin
            cnt      <= 27'd0;
            tick_1hz <= 1'b1;
        end else begin
            cnt      <= cnt + 27'd1;
            tick_1hz <= 1'b0;
        end
    end

endmodule
