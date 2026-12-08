`timescale 1ns / 1ps

module time_counter (
    input  wire       clk,
    input  wire       rst,
    input  wire       tick,
    input  wire [1:0] set_field,
    input  wire       set_inc,
    input  wire       set_dec,
    output reg  [7:0] sec,
    output reg  [7:0] min,
    output reg  [7:0] hour,
    output wire       day_tick
);

    localparam FIELD_HOUR = 2'd0;
    localparam FIELD_MIN  = 2'd1;
    localparam FIELD_SEC  = 2'd2;

    function [7:0] bcd_inc;
        input [7:0] v;
        begin
            if (v[3:0] == 4'd9)
                bcd_inc = {v[7:4] + 4'd1, 4'd0};
            else
                bcd_inc = {v[7:4], v[3:0] + 4'd1};
        end
    endfunction

    function [7:0] bcd_dec;
        input [7:0] v;
        begin
            if (v[3:0] == 4'd0)
                bcd_dec = {v[7:4] - 4'd1, 4'd9};
            else
                bcd_dec = {v[7:4], v[3:0] - 4'd1};
        end
    endfunction

    wire sec_max  = (sec  == 8'h59);
    wire min_max  = (min  == 8'h59);
    wire hour_max = (hour == 8'h23);

    assign day_tick = tick & sec_max & min_max & hour_max;

    always @(posedge clk) begin
        if (rst) begin
            sec  <= 8'h00;
            min  <= 8'h00;
            hour <= 8'h00;
        end else if (tick) begin

            if (!sec_max) begin
                sec <= bcd_inc(sec);
            end else begin
                sec <= 8'h00;
                if (!min_max) begin
                    min <= bcd_inc(min);
                end else begin
                    min <= 8'h00;
                    if (!hour_max)
                        hour <= bcd_inc(hour);
                    else
                        hour <= 8'h00;
                end
            end
        end else if (set_inc) begin

            case (set_field)
                FIELD_HOUR: hour <= hour_max ? 8'h00 : bcd_inc(hour);
                FIELD_MIN:  min  <= min_max  ? 8'h00 : bcd_inc(min);
                FIELD_SEC:  sec  <= sec_max  ? 8'h00 : bcd_inc(sec);
                default: ;
            endcase
        end else if (set_dec) begin

            case (set_field)
                FIELD_HOUR: hour <= (hour == 8'h00) ? 8'h23 : bcd_dec(hour);
                FIELD_MIN:  min  <= (min  == 8'h00) ? 8'h59 : bcd_dec(min);
                FIELD_SEC:  sec  <= (sec  == 8'h00) ? 8'h59 : bcd_dec(sec);
                default: ;
            endcase
        end
    end

endmodule
