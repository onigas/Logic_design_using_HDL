`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/20/2026 01:44:37 PM
// Design Name: 
// Module Name: keyboard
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


module tone_generator(
    input  wire        clk,
    input  wire        note_on,
    input  wire [31:0] half_period,
    output reg         tone = 1'b0
);

    reg [31:0] counter = 32'd0;

    always @(posedge clk) begin
        if (!note_on || half_period == 0) begin
            counter <= 32'd0;
            tone    <= 1'b0;
        end
        else if (counter >= half_period - 1'b1) begin
            counter <= 32'd0;
            tone    <= ~tone;
        end
        else begin
            counter <= counter + 1'b1;
        end
    end

endmodule
