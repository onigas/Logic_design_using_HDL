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


module keyboard(
    input  wire       clk,
    input  wire       ps2_clk,
    input  wire       ps2_data,
    output reg  [7:0] key_code = 8'h00,
    output reg        key_event = 1'b0,
    output reg        key_released = 1'b0,
    output reg        flag = 1'b0
    );

    wire ps2_clkf, ps2_dataf;
    reg [7:0] shift_reg = 8'h00;
    reg [3:0] count = 4'd0;
    reg break_prefix = 1'b0;
    
    debouncer debounce(
    .clk(clk),
    .I0(ps2_clk),
    .I1(ps2_data),
    .O0(ps2_clkf),
    .O1(ps2_dataf)
    );
    
    always@(negedge(ps2_clkf))begin
        
        case(count)
            0:;//Start bit
            1:shift_reg[0]<=ps2_dataf;
            2:shift_reg[1]<=ps2_dataf;
            3:shift_reg[2]<=ps2_dataf;
            4:shift_reg[3]<=ps2_dataf;
            5:shift_reg[4]<=ps2_dataf;
            6:shift_reg[5]<=ps2_dataf;
            7:shift_reg[6]<=ps2_dataf;
            8:shift_reg[7]<=ps2_dataf;
            9:flag<=1'b1;
            10:flag<=1'b0;
        endcase
        
        if(count<=9) 
            count<=count+1;
        else if(count==10)
            count<=0;
            
    end
    
    always @(posedge flag)begin
    
        key_event    <= 1'b0;
        key_released <= 1'b0;
    
        if (shift_reg == 8'hF0)
            break_prefix <= 1'b1;

        else begin
            key_code <= shift_reg;
            key_event <= !break_prefix;
            key_released <= break_prefix;
            break_prefix <= 1'b0;
        end
    end

endmodule
