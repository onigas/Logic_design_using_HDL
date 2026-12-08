`timescale 1ns / 1ps

module date_counter (
    input  wire       clk,
    input  wire       rst,
    input  wire       day_tick,
    input  wire       set_field,
    input  wire       set_inc,
    input  wire       set_dec,
    output reg  [7:0] month,
    output reg  [7:0] day
);

    localparam FIELD_MONTH = 1'b0;
    localparam FIELD_DAY   = 1'b1;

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

    function [7:0] month_len;
        input [7:0] m;
        begin
            case (m)
                8'h02:                      month_len = 8'h28;
                8'h04, 8'h06, 8'h09, 8'h11: month_len = 8'h30;
                default:                    month_len = 8'h31;
            endcase
        end
    endfunction

    wire [7:0] month_next = (month == 8'h12) ? 8'h01 : bcd_inc(month);
    wire [7:0] month_prev = (month == 8'h01) ? 8'h12 : bcd_dec(month);

    wire [7:0] len_now  = month_len(month);
    wire [7:0] len_next = month_len(month_next);
    wire [7:0] len_prev = month_len(month_prev);

    wire day_last = (day == len_now);

    always @(posedge clk) begin
        if (rst) begin
            month <= 8'h01;
            day   <= 8'h01;
        end else if (day_tick) begin

            if (!day_last) begin
                day <= bcd_inc(day);
            end else begin
                day   <= 8'h01;
                month <= month_next;
            end
        end else if (set_inc) begin

            if (set_field == FIELD_MONTH) begin
                month <= month_next;
                if (day > len_next) day <= len_next;
            end else begin
                day <= day_last ? 8'h01 : bcd_inc(day);
            end
        end else if (set_dec) begin

            if (set_field == FIELD_MONTH) begin
                month <= month_prev;
                if (day > len_prev) day <= len_prev;
            end else begin
                day <= (day == 8'h01) ? len_now : bcd_dec(day);
            end
        end
    end

endmodule
