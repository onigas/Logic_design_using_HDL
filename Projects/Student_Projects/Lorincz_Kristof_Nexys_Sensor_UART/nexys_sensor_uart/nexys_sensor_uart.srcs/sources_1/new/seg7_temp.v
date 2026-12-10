`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Shows the ADT7420 temperature on the Nexys A7 7-segment display, e.g. " 25.3C".
// Common-anode display: segments and anodes are active low.
// seg[0]=CA ... seg[6]=CG
//////////////////////////////////////////////////////////////////////////////////
module seg7_temp(
    input  wire              clk,
    input  wire              rst,
    input  wire signed [15:0] temp_raw,
    output reg  [6:0]        seg,
    output reg               dp,
    output reg  [7:0]        an
);
    // 13-bit ADT7420: raw16 / 128 = degC  ->  tenths of degC
    wire signed [19:0] prod = temp_raw * 10;
    wire signed [19:0] t10  = prod / 128;
    wire               neg  = (t10 < 0);
    wire signed [19:0] a_s  = neg ? -t10 : t10;
    wire [11:0]        a    = a_s[11:0];

    wire [3:0] d_tenth = a % 10;
    wire [3:0] d_one   = (a / 10) % 10;
    wire [3:0] d_ten   = (a / 100) % 10;

    function [6:0] enc;               // {g,f,e,d,c,b,a}, active low
        input [3:0] d;
        begin
            case (d)
                4'd0: enc = 7'b1000000;
                4'd1: enc = 7'b1111001;
                4'd2: enc = 7'b0100100;
                4'd3: enc = 7'b0110000;
                4'd4: enc = 7'b0011001;
                4'd5: enc = 7'b0010010;
                4'd6: enc = 7'b0000010;
                4'd7: enc = 7'b1111000;
                4'd8: enc = 7'b0000000;
                4'd9: enc = 7'b0010000;
                default: enc = 7'b1111111;
            endcase
        end
    endfunction

    reg [16:0] refresh;                // 8 digits, ~760 Hz frame rate
    wire [2:0] sel = refresh[16:14];

    always @(posedge clk) begin
        if (rst) begin
            refresh <= 17'd0;
            seg     <= 7'h7F;
            dp      <= 1'b1;
            an      <= 8'hFF;
        end else begin
            refresh <= refresh + 1'b1;
            an      <= ~(8'b00000001 << sel);
            dp      <= (sel == 3'd2) ? 1'b0 : 1'b1;   // decimal point after the ones digit
            case (sel)
                3'd0:    seg <= 7'b1000110;                         // 'C'
                3'd1:    seg <= enc(d_tenth);
                3'd2:    seg <= enc(d_one);
                3'd3:    seg <= (d_ten == 4'd0) ? 7'h7F : enc(d_ten);
                3'd4:    seg <= neg ? 7'b0111111 : 7'h7F;          // '-' for negative temps
                default: seg <= 7'h7F;
            endcase
        end
    end
endmodule
