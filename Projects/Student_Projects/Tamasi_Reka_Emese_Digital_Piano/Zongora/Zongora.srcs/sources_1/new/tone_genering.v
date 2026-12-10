`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.10.2026 12:02:20
// Design Name: 
// Module Name: tone_genering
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

module tone_genering (
    input wire clk,
    input wire enable,
    input wire [31:0] half_period,
    output wire tone
);

    reg [31:0] counter = 0;
    reg tone_reg = 1'b0;

    always @(posedge clk) begin
        if (!enable || half_period == 0) begin
            counter <= 0;
            tone_reg <= 1'b0;
        end
        else if (counter >= half_period - 1'b1) begin
            counter <= 0;
            tone_reg <= ~tone_reg;
        end
        else begin
            counter <= counter + 1'b1;
        end
    end

    assign tone = tone_reg;

endmodule