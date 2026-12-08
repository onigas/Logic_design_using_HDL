`timescale 1ns / 1ps

module debounce_module #(
    parameter STABLE = 1_000_000
)(
    input  wire clk,
    input  wire rst,
    input  wire btn_in,
    output wire btn_out,
    output reg  press
);

    reg sync0, sync1;

    always @(posedge clk) begin
        sync0 <= btn_in;
        sync1 <= sync0;
    end

    reg [19:0] cnt;
    reg        state;

    always @(posedge clk) begin
        if (rst) begin
            cnt   <= 20'd0;
            state <= 1'b0;
            press <= 1'b0;
        end else begin
            press <= 1'b0;

            if (sync1 == state) begin
                cnt <= 20'd0;
            end else if (cnt == STABLE - 1) begin
                state <= sync1;
                cnt   <= 20'd0;
                if (sync1)
                    press <= 1'b1;
            end else begin
                cnt <= cnt + 20'd1;
            end
        end
    end

    assign btn_out = state;

endmodule
