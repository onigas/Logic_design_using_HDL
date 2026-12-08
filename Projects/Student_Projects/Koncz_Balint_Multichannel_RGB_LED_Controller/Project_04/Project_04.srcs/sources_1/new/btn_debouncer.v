`timescale 1ns / 1ps

module btn_debouncer (
    input  wire clk,
    input  wire rst,
    input  wire btn_in,
    output wire btn_pulse
);
    reg sync_0 = 1'b0, sync_1 = 1'b0;
    always @(posedge clk) begin
        sync_0 <= btn_in;
        sync_1 <= sync_0;
    end

    reg [19:0] cnt = 20'd0;
    reg btn_stable = 1'b0;

    always @(posedge clk) begin
        if (rst) begin
            cnt <= 20'd0;
            btn_stable <= 1'b0;
        end else if (sync_1 != btn_stable) begin
            cnt <= cnt + 1'b1;
            if (&cnt) begin
                btn_stable <= sync_1;
                cnt <= 20'd0;
            end
        end else begin
            cnt <= 20'd0;
        end
    end

    reg btn_stable_d = 1'b0;
    always @(posedge clk) begin
        btn_stable_d <= btn_stable;
    end

    assign btn_pulse = btn_stable & ~btn_stable_d;
endmodule