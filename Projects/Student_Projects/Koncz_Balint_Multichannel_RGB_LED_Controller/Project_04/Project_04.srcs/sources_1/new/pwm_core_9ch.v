`timescale 1ns / 1ps

module pwm_core_9ch (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] r1, g1, b1, // LD16 (Onboard 1)
    input  wire [7:0] r2, g2, b2, // LD17 (Onboard 2)
    input  wire [7:0] r3, g3, b3, // EXT Pmod JA (External 3)
    output reg        pwm_r1, pwm_g1, pwm_b1,
    output reg        pwm_r2, pwm_g2, pwm_b2,
    output reg        pwm_r3, pwm_g3, pwm_b3
);
    reg [7:0] prescaler = 8'd0;
    reg [7:0] pwm_cnt   = 8'd0;

    always @(posedge clk) begin
        if (rst) begin
            prescaler <= 8'd0;
            pwm_cnt   <= 8'd0;
        end else begin
            prescaler <= prescaler + 1'b1;
            if (prescaler == 8'd255) begin
                pwm_cnt <= pwm_cnt + 1'b1;
            end
        end
    end

    // Belsõ RGB LED-ekhez 9-bites számláló (0..511) a 50% max duty védelem
    wire [8:0] onboard_cnt = {pwm_cnt, prescaler[7]};

    always @(posedge clk) begin
        if (rst) begin
            {pwm_r1, pwm_g1, pwm_b1} <= 3'b000;
            {pwm_r2, pwm_g2, pwm_b2} <= 3'b000;
            {pwm_r3, pwm_g3, pwm_b3} <= 3'b000;
        end else begin
            pwm_r1 <= (onboard_cnt < {1'b0, r1});
            pwm_g1 <= (onboard_cnt < {1'b0, g1});
            pwm_b1 <= (onboard_cnt < {1'b0, b1});

            pwm_r2 <= (onboard_cnt < {1'b0, r2});
            pwm_g2 <= (onboard_cnt < {1'b0, g2});
            pwm_b2 <= (onboard_cnt < {1'b0, b2});

            // Külsõ Pmod RGB LED 3 (normál 8-bit komparáció)
            pwm_r3 <= (pwm_cnt < r3);
            pwm_g3 <= (pwm_cnt < g3);
            pwm_b3 <= (pwm_cnt < b3);
        end
    end
endmodule