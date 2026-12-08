`timescale 1ns / 1ps

module uart_logger #(
    parameter CLKS_PER_BIT = 868
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       send,
    input  wire [7:0] month, day,
    input  wire [7:0] hour, min, sec,
    input  wire       ringing,
    output wire       tx
);

    reg [7:0] s_month, s_day, s_hour, s_min, s_sec;
    reg       s_ring;

    reg       sending;
    reg [4:0] idx;
    reg       tx_start;
    wire      tx_busy;

    wire [4:0] len = s_ring ? 5'd26 : 5'd16;

    function [7:0] dig;
        input [3:0] d;
        dig = 8'h30 + {4'd0, d};
    endfunction

    reg [7:0] ch;
    always @* begin
        case (idx)
            5'd0:  ch = dig(s_month[7:4]);
            5'd1:  ch = dig(s_month[3:0]);
            5'd2:  ch = "-";
            5'd3:  ch = dig(s_day[7:4]);
            5'd4:  ch = dig(s_day[3:0]);
            5'd5:  ch = " ";
            5'd6:  ch = dig(s_hour[7:4]);
            5'd7:  ch = dig(s_hour[3:0]);
            5'd8:  ch = ":";
            5'd9:  ch = dig(s_min[7:4]);
            5'd10: ch = dig(s_min[3:0]);
            5'd11: ch = ":";
            5'd12: ch = dig(s_sec[7:4]);
            5'd13: ch = dig(s_sec[3:0]);
            default: begin
                if (!s_ring) begin

                    ch = (idx == 5'd14) ? 8'h0D : 8'h0A;
                end else begin
                    case (idx)
                        5'd14: ch = " ";
                        5'd15: ch = "E";
                        5'd16: ch = "B";
                        5'd17: ch = "R";
                        5'd18: ch = "E";
                        5'd19: ch = "S";
                        5'd20: ch = "Z";
                        5'd21: ch = "T";
                        5'd22: ch = "O";
                        5'd23: ch = "!";
                        5'd24: ch = 8'h0D;
                        default: ch = 8'h0A;
                    endcase
                end
            end
        endcase
    end

    always @(posedge clk) begin
        tx_start <= 1'b0;
        if (rst) begin
            sending <= 1'b0;
            idx     <= 5'd0;
            s_month <= 8'h01; s_day <= 8'h01;
            s_hour  <= 8'h00; s_min <= 8'h00; s_sec <= 8'h00;
            s_ring  <= 1'b0;
        end else if (!sending) begin
            if (send) begin
                s_month <= month; s_day <= day;
                s_hour  <= hour;  s_min <= min; s_sec <= sec;
                s_ring  <= ringing;
                idx     <= 5'd0;
                sending <= 1'b1;
            end
        end else if (!tx_busy && !tx_start) begin
            if (idx == len) begin
                sending <= 1'b0;
            end else begin
                tx_start <= 1'b1;
            end
        end else if (tx_start) begin
            idx <= idx + 5'd1;
        end
    end

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk   (clk),
        .rst   (rst),
        .start (tx_start),
        .data  (ch),
        .tx    (tx),
        .busy  (tx_busy)
    );

endmodule
