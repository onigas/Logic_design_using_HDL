`timescale 1ns / 1ps

module beeper #(
    parameter TONE_HALF = 25_000,
    parameter BEEP_LEN  = 25_000_000
)(
    input  wire clk,
    input  wire rst,
    input  wire enable,
    output wire audio
);

    reg [15:0] tone_cnt;
    reg        tone;

    always @(posedge clk) begin
        if (rst || !enable) begin
            tone_cnt <= 16'd0;
            tone     <= 1'b0;
        end else if (tone_cnt == TONE_HALF - 1) begin
            tone_cnt <= 16'd0;
            tone     <= ~tone;
        end else begin
            tone_cnt <= tone_cnt + 16'd1;
        end
    end

    reg [24:0] beep_cnt;
    reg        beep_on;

    always @(posedge clk) begin
        if (rst || !enable) begin
            beep_cnt <= 25'd0;
            beep_on  <= 1'b1;
        end else if (beep_cnt == BEEP_LEN - 1) begin
            beep_cnt <= 25'd0;
            beep_on  <= ~beep_on;
        end else begin
            beep_cnt <= beep_cnt + 25'd1;
        end
    end

    assign audio = enable & beep_on & tone;

endmodule
