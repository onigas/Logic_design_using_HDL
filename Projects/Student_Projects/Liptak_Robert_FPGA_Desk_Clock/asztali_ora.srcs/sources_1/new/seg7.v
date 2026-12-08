`timescale 1ns / 1ps

module seg7 (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] digits,
    input  wire [7:0]  dp_in,
    input  wire [7:0]  blank,
    output reg  [6:0]  seg,
    output reg         dp,
    output reg  [7:0]  an
);

    reg [19:0] refresh;

    always @(posedge clk) begin
        if (rst)
            refresh <= 20'd0;
        else
            refresh <= refresh + 20'd1;
    end

    wire [2:0] sel = refresh[19:17];

    reg [3:0] cur;

    always @* begin
        cur = digits[sel*4 +: 4];

        an = 8'hFF;
        if (!blank[sel])
            an[sel] = 1'b0;

        dp = ~dp_in[sel];

        case (cur)
            4'h0:    seg = 7'b1000000;
            4'h1:    seg = 7'b1111001;
            4'h2:    seg = 7'b0100100;
            4'h3:    seg = 7'b0110000;
            4'h4:    seg = 7'b0011001;
            4'h5:    seg = 7'b0010010;
            4'h6:    seg = 7'b0000010;
            4'h7:    seg = 7'b1111000;
            4'h8:    seg = 7'b0000000;
            4'h9:    seg = 7'b0010000;
            4'hA:    seg = 7'b0111111;
            4'hB:    seg = 7'b0001000;
            4'hC:    seg = 7'b1000111;
            default: seg = 7'b1111111;
        endcase
    end

endmodule
