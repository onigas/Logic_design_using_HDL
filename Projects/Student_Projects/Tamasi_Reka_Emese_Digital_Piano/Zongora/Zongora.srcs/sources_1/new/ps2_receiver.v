`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 17.10.2026 10:59:01
// Design Name: 
// Module Name: ps2_receiver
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


module ps2_receiver (
    input  wire       clk,
    input  wire       ps2_clk,
    input  wire       ps2_data,

    output reg  [7:0] scan_code = 8'h00,
    output reg        scan_valid = 1'b0
);

    // PS/2 jelek szinkronizalasa
    reg [2:0] clk_sync  = 3'b111;
    reg [2:0] data_sync = 3'b111;

    always @(posedge clk) begin
        clk_sync  <= {clk_sync[1:0], ps2_clk};
        data_sync <= {data_sync[1:0], ps2_data};
    end

    // PS/2 ora lefuto elenek felismerese
    wire ps2_falling_edge =
        (clk_sync[2:1] == 2'b10);

    reg [3:0] bit_count = 4'd0;
    reg [7:0] data_shift = 8'h00;
    reg       parity_bit = 1'b0;
    reg       parity_xor = 1'b0;

    always @(posedge clk) begin
        scan_valid <= 1'b0;

        if (ps2_falling_edge) begin
            case (bit_count)

                // Start bit
                4'd0: begin
                    if (data_sync[2] == 1'b0) begin
                        bit_count <= 4'd1;
                        parity_xor <= 1'b0;
                    end
                end

                // Nyolc adatbit, LSB eloszor
                4'd1, 4'd2, 4'd3, 4'd4,
                4'd5, 4'd6, 4'd7, 4'd8: begin
                    data_shift[bit_count - 1'b1]
                        <= data_sync[2];

                    parity_xor <= parity_xor ^ data_sync[2];
                    bit_count <= bit_count + 1'b1;
                end

                // Paritasbit
                4'd9: begin
                    parity_bit <= data_sync[2];
                    bit_count <= 4'd10;
                end

                // Stop bit es teljes keret ellenorzese
                4'd10: begin
                    if (data_sync[2] == 1'b1 &&
                        (parity_xor ^ parity_bit) == 1'b1) begin
                        scan_code <= data_shift;
                        scan_valid <= 1'b1;
                    end

                    bit_count <= 4'd0;
                end

                default: begin
                    bit_count <= 4'd0;
                end
            endcase
        end
    end

endmodule