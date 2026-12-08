`timescale 1ns / 1ps

module alarm #(
    parameter RING_SECONDS = 60
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       tick,
    input  wire [7:0] hour,
    input  wire [7:0] min,
    input  wire [7:0] sec,
    input  wire       armed,
    input  wire       stop,
    input  wire       set_field,
    input  wire       set_inc,
    input  wire       set_dec,
    output reg  [7:0] alarm_hour,
    output reg  [7:0] alarm_min,
    output reg        ringing
);

    function [7:0] bcd_inc;
        input [7:0] v;
        begin
            if (v[3:0] == 4'd9) bcd_inc = {v[7:4] + 4'd1, 4'd0};
            else                bcd_inc = {v[7:4], v[3:0] + 4'd1};
        end
    endfunction

    function [7:0] bcd_dec;
        input [7:0] v;
        begin
            if (v[3:0] == 4'd0) bcd_dec = {v[7:4] - 4'd1, 4'd9};
            else                bcd_dec = {v[7:4], v[3:0] - 4'd1};
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            alarm_hour <= 8'h07;
            alarm_min  <= 8'h00;
        end else if (set_inc) begin
            if (set_field == 1'b0) alarm_hour <= (alarm_hour == 8'h23) ? 8'h00 : bcd_inc(alarm_hour);
            else                   alarm_min  <= (alarm_min  == 8'h59) ? 8'h00 : bcd_inc(alarm_min);
        end else if (set_dec) begin
            if (set_field == 1'b0) alarm_hour <= (alarm_hour == 8'h00) ? 8'h23 : bcd_dec(alarm_hour);
            else                   alarm_min  <= (alarm_min  == 8'h00) ? 8'h59 : bcd_dec(alarm_min);
        end
    end

    wire match = (hour == alarm_hour) && (min == alarm_min) && (sec == 8'h00);
    reg  match_d;

    always @(posedge clk) begin
        if (rst) match_d <= 1'b0;
        else     match_d <= match;
    end

    wire start = match & ~match_d & armed;

    reg [6:0] ring_cnt;

    always @(posedge clk) begin
        if (rst) begin
            ringing  <= 1'b0;
            ring_cnt <= 7'd0;
        end else if (start) begin
            ringing  <= 1'b1;
            ring_cnt <= 7'd0;
        end else if (ringing) begin
            if (stop || !armed) begin
                ringing <= 1'b0;
            end else if (tick) begin
                if (ring_cnt == RING_SECONDS - 1)
                    ringing <= 1'b0;
                else
                    ring_cnt <= ring_cnt + 7'd1;
            end
        end
    end

endmodule
