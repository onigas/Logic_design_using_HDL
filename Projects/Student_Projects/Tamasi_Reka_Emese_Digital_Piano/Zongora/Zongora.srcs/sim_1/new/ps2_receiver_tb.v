`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 17.10.2026 11:16:33
// Design Name: 
// Module Name: ps2_receiver_tb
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

module ps2_receiver_tb;

    reg clk = 1'b0;
    reg ps2_clk = 1'b1;
    reg ps2_data = 1'b1;

    wire [7:0] scan_code;
    wire scan_valid;

    // 100 MHz-es orajel: 10 ns periodus
    always #5 clk = ~clk;

    ps2_receiver dut (
        .clk(clk),
        .ps2_clk(ps2_clk),
        .ps2_data(ps2_data),
        .scan_code(scan_code),
        .scan_valid(scan_valid)
    );

    // Egy PS/2 bit tovabbitasa:
    // az adat az ora lefuto ele elott stabil
    task send_bit;
        input bit_value;
        begin
            ps2_clk = 1'b1;
            ps2_data = bit_value;
            #100;
            ps2_clk = 1'b0;
            #100;
            ps2_clk = 1'b1;
            #100;
        end
    endtask

    // Egy teljes PS/2 keret kuldese
    task send_byte;
        input [7:0] value;
        integer i;
        reg parity;
        begin
            parity = ~^value;  // Odd parity bit

            send_bit(1'b0);    // Start bit

            for (i = 0; i < 8; i = i + 1)
                send_bit(value[i]);

            send_bit(parity);  // Parity bit
            send_bit(1'b1);    // Stop bit

            #200;
        end
    endtask

    initial begin
        // Vonalak nyugalmi allapotban
        #1000;

        // A '1' billentyu scan code-ja: 16 hex
        send_byte(8'h16);

        #1000;

        if (scan_code == 8'h16)
            $display("PASS: scan_code = %02h", scan_code);
        else
            $display("FAIL: scan_code = %02h", scan_code);

        #1000;
        $finish;
    end

endmodule
