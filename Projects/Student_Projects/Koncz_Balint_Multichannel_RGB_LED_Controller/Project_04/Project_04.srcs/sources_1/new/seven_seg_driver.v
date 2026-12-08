`timescale 1ns / 1ps

module seven_seg_driver (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] led_sel,     // 00:LD16, 01:LD17, 10:EXT, 11:ALL
    input  wire [1:0] mode_sel,    // 00..11
    input  wire [2:0] preset_id,   // 0..7
    input  wire [7:0] disp_r,      // Kiválasztott LED R értéke
    input  wire [7:0] disp_g,      // Kiválasztott LED G értéke
    input  wire [7:0] disp_b,      // Kiválasztott LED B értéke
    output reg  [7:0] an,          // Aktív-alacsony anódok
    output reg  [6:0] seg          // Aktív-alacsony szegmensek (CA..CG)
);
    // ~1.5 kHz multiplexelési számláló (100 MHz / 2^16)
    reg [18:0] scan_cnt = 19'd0;
    always @(posedge clk) begin
        if (rst) scan_cnt <= 19'd0;
        else     scan_cnt <= scan_cnt + 1'b1;
    end

    wire [2:0] digit_idx = scan_cnt[18:16];
    reg  [3:0] hex_val;

    // 8 digit kiosztása: [7]=LED_ID, [6]=Preset/Mode, [5:4]=RED, [3:2]=GREEN, [1:0]=BLUE
    always @(*) begin
        an = 8'b1111_1111;
        an[digit_idx] = 1'b0;

        case (digit_idx)
            3'd0: hex_val = disp_b[3:0];
            3'd1: hex_val = disp_b[7:4];
            3'd2: hex_val = disp_g[3:0];
            3'd3: hex_val = disp_g[7:4];
            3'd4: hex_val = disp_r[3:0];
            3'd5: hex_val = disp_r[7:4];
            3'd6: hex_val = (mode_sel == 2'b00) ? {1'b0, preset_id} : {2'b00, mode_sel};
            3'd7: hex_val = (led_sel == 2'b11)  ? 4'hA : (4'd1 + {2'b00, led_sel});
        endcase
    end

    // Hex -> 7-szegmens dekóder (aktív-alacsony: 0 = világít, gfedcba sorrend)
    always @(*) begin
        case (hex_val)
            4'h0: seg = 7'b1000000;
            4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100;
            4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001;
            4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010;
            4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0010000;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b0000011;
            4'hC: seg = 7'b1000110;
            4'hD: seg = 7'b0100001;
            4'hE: seg = 7'b0000110;
            4'hF: seg = 7'b0001110;
        endcase
    end
endmodule