`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.10.2026 18:06:47
// Design Name: 
// Module Name: tick_gen
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tick_gen #(
    parameter integer CLOCK_HZ = 100_000_000,
    parameter integer TICK_HZ  = 1
)(
    input wire clk,
    input wire rst,
    output reg tick
);

    localparam integer DIV = CLOCK_HZ / TICK_HZ;

    localparam integer W = (DIV <= 2) ? 1 : $clog2(DIV);

    reg [W-1:0] count;


    always @(posedge clk) begin
        if (rst) begin
            count <= 0;
            tick  <= 0;
        end
        else if (count == DIV - 1) begin
            count <= 0;
            tick  <= 1;
        end
        else begin
            count <= count + 1'b1;
            tick  <= 0;
        end
    end

endmodule
