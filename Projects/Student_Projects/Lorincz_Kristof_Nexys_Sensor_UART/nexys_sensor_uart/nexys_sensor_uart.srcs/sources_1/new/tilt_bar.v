`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Tilt indicator: X acceleration (mg) -> 9 LED bar graph with the middle LED as centre.
// bar[4] = centre (board roughly level), bar[5..8] = positive X, bar[3..0] = negative X.
// bar[8:0] is connected to LED[15:7] in top.v (LED[11] = centre).
// Steps: 100 / 250 / 450 / 700 mg.
//////////////////////////////////////////////////////////////////////////////////
module tilt_bar(
    input  wire signed [15:0] x_mg,
    output wire [8:0]         bar
);
    assign bar[4] = (x_mg > -16'sd100) && (x_mg < 16'sd100);

    assign bar[5] = (x_mg >= 16'sd100);
    assign bar[6] = (x_mg >= 16'sd250);
    assign bar[7] = (x_mg >= 16'sd450);
    assign bar[8] = (x_mg >= 16'sd700);

    assign bar[3] = (x_mg <= -16'sd100);
    assign bar[2] = (x_mg <= -16'sd250);
    assign bar[1] = (x_mg <= -16'sd450);
    assign bar[0] = (x_mg <= -16'sd700);
endmodule
