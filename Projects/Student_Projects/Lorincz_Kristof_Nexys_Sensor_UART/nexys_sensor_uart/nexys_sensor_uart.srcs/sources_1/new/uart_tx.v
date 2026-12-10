`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.10.2026 18:10:35
// Design Name: 
// Module Name: uart_tx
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



module uart_tx #(parameter integer CLK_HZ=100_000_000, BAUD=115200)(
 input wire clk,input wire rst,input wire [7:0] data,input wire valid,
 output reg tx,output reg busy);
 localparam integer CLKS_PER_BIT=CLK_HZ/BAUD;
 reg [15:0] count; reg [3:0] bitpos; reg [9:0] frame;
 always @(posedge clk) begin
  if(rst) begin tx<=1;busy<=0;count<=0;bitpos<=0;frame<=10'h3FF; end
  else if(!busy) begin
   tx<=1;
   if(valid) begin frame<={1'b1,data,1'b0};busy<=1;count<=0;bitpos<=0;tx<=0; end
  end else if(count==CLKS_PER_BIT-1) begin
   count<=0;
   if(bitpos==9) begin busy<=0;tx<=1; end
   else begin bitpos<=bitpos+1'b1;tx<=frame[bitpos+1'b1]; end
  end else count<=count+1'b1;
 end
endmodule

