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
// Revision 0.01 - File Createds
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module top_module(
    input  wire CLK100MHZ,
    input  wire PS2_CLK,
    input  wire PS2_DATA,
    output wire [6:0]SEG,
    output wire [7:0]AN,
    output wire DP,
    output wire AUD_SD,
    inout  wire AUD_PWM
);

    wire [7:0] key_code;
    wire key_event;
    wire key_released;
    wire flag;
    
    reg [31:0] x = 32'd0;
    
    reg [7:0] voice1_key = 0;
    reg [7:0] voice2_key = 0;
    
    reg voice1_on = 0;
    reg voice2_on = 0;
    
    wire [31:0] half_period;
    reg [31:0] half_period1 = 0;
    reg [31:0] half_period2 = 0;
    wire  [7:0]  note;
    
    wire tone1;
    wire tone2;
    
    wire [1:0] sum;
    wire tones;
    reg [9:0] counter = 0;

    keyboard keyboard (
        .clk(CLK100MHZ),
        .ps2_clk(PS2_CLK),
        .ps2_data(PS2_DATA),
        .flag(flag),
        .key_code(key_code),
        .key_event(key_event),
        .key_released(key_released)
    );
    
     note_lookup note_lookup (
        .key_code(key_code),
        .half_period(half_period),
        .note(note)
    );
    
    seg7decimal seg_7_display( 
        .x(x),
        .clk(CLK100MHZ),
        .seg(SEG[6:0]),
        .an(AN[7:0]),
        .dp(DP)
    );
    
    tone_generator sound1 (
        .clk(CLK100MHZ),
        .note_on(voice1_on),
        .half_period(half_period1),
        .tone(tone1)
    );
    
    tone_generator sound2 (
        .clk(CLK100MHZ),
        .note_on(voice2_on),
        .half_period(half_period2),
        .tone(tone2)
    );
    
    always @(posedge flag) begin
        x[7:0]<=x[15:8];
        x[15:8]<=x[23:16];
        x[23:16]<=x[31:24];
        x[31:24]<=note;
    end

    always @(posedge CLK100MHZ) begin
        if (key_event) begin
            
            if (!voice1_on) begin
                voice1_key <= key_code;
                half_period1 <= half_period;
                voice1_on <= 1;
            end
            else if (!voice2_on) begin
                voice2_key <= key_code;
                half_period2 <= half_period;
                voice2_on <= 1;
            end 
        end
    
        if (key_released) begin
            if (key_code == voice1_key) begin
                voice1_on <= 0;
            end
    
            if (key_code == voice2_key) begin
                voice2_on <= 0;
            end
        end
    end
    
    always @(posedge CLK100MHZ) begin
        counter <= counter + 1'b1;
    end
    
    assign sum = {1'b0, tone1} + {1'b0, tone2};
    
    assign tones = (sum == 2) ? 1'b1 :
                   (sum == 1) ? counter[9] :
                                1'b0;        
    
    assign AUD_SD = 1'b1;
    assign AUD_PWM = tones ? 1'b0 : 1'bz;
    
endmodule