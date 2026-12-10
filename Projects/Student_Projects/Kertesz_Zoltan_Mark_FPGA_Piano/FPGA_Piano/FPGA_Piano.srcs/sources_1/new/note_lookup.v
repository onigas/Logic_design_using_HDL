`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/02/2026 04:06:37 PM
// Design Name: 
// Module Name: note_lookup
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


module note_lookup (
    input  wire [7:0] key_code,

    output reg  [31:0] half_period,
    output reg  [7:0]  note
);

    always @(*) begin
        half_period = 32'd0;
        note   = 8'd00;

        case (key_code)

            // Y key = C5
            8'h35: begin
                half_period = 32'd95556;
                note   = 8'hC5;
            end

            // X key = D5
            8'h22: begin
                half_period = 32'd85131;
                note   = 8'hD5;
            end

            // C key = E5
            8'h21: begin
                half_period = 32'd75843;

                note   = 8'hE5;
            end

            // V key = F5
            8'h2A: begin
                half_period = 32'd71586;
                note   = 8'hF5;
            end

            // B key = G5
            8'h32: begin
                half_period = 32'd63776;
                note   = 8'h95;
            end

            // N key = A5
            8'h31: begin
                half_period = 32'd56818;
                note   = 8'hA5;
            end

            // M key = B5
            8'h3A: begin
                half_period = 32'd50619;
                note   = 8'hB5;
            end

            // A key = C4
            8'h1C: begin
                half_period = 32'd191113;
                note   = 8'hC4;
            end

            // S key = D4
            8'h1B: begin
                half_period = 32'd170262;
                note   = 8'hD4;
            end

            // D key = E4
            8'h23: begin
                half_period = 32'd151686;

                note   = 8'hE4;
            end

            // F key = F4
            8'h2B: begin
                half_period = 32'd143173;
                note   = 8'hF4;
            end

            // G key = G4
            8'h34: begin
                half_period = 32'd127553;
                note   = 8'h94;
            end

            // H key = A4
            8'h33: begin
                half_period = 32'd113636;
                note   = 8'hA4;
            end

            // J key = B4
            8'h3B: begin
                half_period = 32'd101238;
                note   = 8'hB4;
             end
                
            // Q key = C3
            8'h15: begin
                half_period = 32'd382226;
                note   = 8'hC3;
            end

            // W key = D3
            8'h1D: begin
                half_period = 32'd340524;
                note   = 8'hD3;
            end

            // E key = E3
            8'h24: begin
                half_period = 32'd303373;

                note   = 8'hE3;
            end

            // R key = F3
            8'h2D: begin
                half_period = 32'd286346;
                note   = 8'hF3;
            end

            // T key = G3
            8'h2C: begin
                half_period = 32'd255105;
                note   = 8'h93;
            end

            // Z key = A3
            8'h1A: begin
                half_period = 32'd227273;
                note   = 8'hA3;
            end

            // U key = B3
            8'h3C: begin
                half_period = 32'd202477;
                note   = 8'hB3;
            end
            
            // 1 key = C2
            8'h16: begin
                half_period = 32'd764451;
                note   = 8'hC2;
            end

            // 2 key = D2
            8'h1E: begin
                half_period = 32'd681049;
                note   = 8'hD2;
            end

            // 3 key = E2
            8'h26: begin
                half_period = 32'd606745;

                note   = 8'hE2;
            end

            // 4 key = F2
            8'h25: begin
                half_period = 32'd572691;
                note   = 8'hF2;
            end

            // 5 key = G2
            8'h2E: begin
                half_period = 32'd510210;
                note   = 8'h92;
            end

            // 6 key = A2
            8'h36: begin
                half_period = 32'd454545;
                note   = 8'hA2;
            end

            // 7 key = B2
            8'h3D: begin
                half_period = 32'd404954;
                note   = 8'hB2;
            end
            
        endcase
    end

endmodule
