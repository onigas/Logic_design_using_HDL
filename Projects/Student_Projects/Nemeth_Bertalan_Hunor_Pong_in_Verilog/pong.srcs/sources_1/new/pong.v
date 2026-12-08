`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/13/2026 08:31:47 PM
// Design Name: 
// Module Name: pong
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


`timescale 1ns / 1ps

// VGA Pong for a 100 MHz FPGA clock and a 640x480 VGA display.
// Buttons are active-high. Change CLK_HZ if your board uses a different clock.
module pong_top #(
    parameter integer CLK_HZ = 100_000_000
)(
    input  wire       clk,
    input  wire       reset,
    input  wire       left_btn,
    input  wire       right_btn,
    output wire       hsync,
    output wire       vsync,
    output wire [3:0] vga_r,
    output wire [3:0] vga_g,
    output wire [3:0] vga_b,
    output reg  [3:0] score_left,
    output reg  [3:0] score_right
);
    localparam integer H_VISIBLE = 640;
    localparam integer H_FRONT   = 16;
    localparam integer H_SYNC    = 96;
    localparam integer H_TOTAL   = 800;
    localparam integer V_VISIBLE = 480;
    localparam integer V_FRONT   = 10;
    localparam integer V_SYNC    = 2;
    localparam integer V_TOTAL   = 525;
    localparam integer PADDLE_W = 12;
    localparam integer PADDLE_H = 72;
    localparam integer PADDLE_MARGIN = 24;
    localparam integer BALL_SIZE = 10;
    localparam integer LEFT_X = PADDLE_MARGIN;
    localparam integer RIGHT_X = H_VISIBLE - PADDLE_MARGIN - PADDLE_W;
    localparam integer LEFT_PADDLE_X = LEFT_X + PADDLE_W;
    localparam integer RIGHT_PADDLE_X = RIGHT_X - BALL_SIZE;
    localparam integer PADDLE_STEP = 6;
    localparam integer BALL_STEP = 4;
    localparam integer GAME_DIV = CLK_HZ / 60;

    reg pixel_clk = 1'b0;
    always @(posedge clk) pixel_clk <= ~pixel_clk;

    reg [15:0] h_count;
    reg [15:0] v_count;
    always @(posedge pixel_clk) begin
        if (reset) begin
            h_count <= 0;
            v_count <= 0;
        end else if (h_count == H_TOTAL - 1) begin
            h_count <= 0;
            if (v_count == V_TOTAL - 1) v_count <= 0;
            else v_count <= v_count + 1'b1;
        end else h_count <= h_count + 1'b1;
    end

    assign hsync = ~((h_count >= H_VISIBLE + H_FRONT) &&
                     (h_count < H_VISIBLE + H_FRONT + H_SYNC));
    assign vsync = ~((v_count >= V_VISIBLE + V_FRONT) &&
                     (v_count < V_VISIBLE + V_FRONT + V_SYNC));
    wire active_video = (h_count < H_VISIBLE) && (v_count < V_VISIBLE);

    reg [31:0] game_count;
    reg [9:0] left_paddle_y, right_paddle_y;
    reg [9:0] ball_x, ball_y;
    reg ball_dx; // 0 = left, 1 = right
    reg ball_dy; // 0 = up,   1 = down
    wire [10:0] ball_right = {1'b0, ball_x} + BALL_SIZE;
    wire [10:0] ball_bottom = {1'b0, ball_y} + BALL_SIZE;
    wire left_hit = !ball_dx && ball_x <= LEFT_PADDLE_X &&
                    ball_x >= LEFT_PADDLE_X - BALL_STEP &&
                    ball_bottom >= left_paddle_y && ball_y <= left_paddle_y + PADDLE_H;
    wire right_hit = ball_dx && ball_right >= RIGHT_PADDLE_X &&
                     ball_right <= RIGHT_PADDLE_X + BALL_STEP &&
                     ball_bottom >= right_paddle_y && ball_y <= right_paddle_y + PADDLE_H;

    // The game updates at 60 Hz from the board clock, independently of VGA timing.
    always @(posedge clk) begin
        if (reset) begin
            game_count <= 0;
            left_paddle_y <= (V_VISIBLE - PADDLE_H) / 2;
            right_paddle_y <= (V_VISIBLE - PADDLE_H) / 2;
            ball_x <= (H_VISIBLE - BALL_SIZE) / 2;
            ball_y <= (V_VISIBLE - BALL_SIZE) / 2;
            ball_dx <= 1'b1;
            ball_dy <= 1'b0;
            score_left <= 0;
            score_right <= 0;
        end else if (game_count >= GAME_DIV - 1) begin
            game_count <= 0;
            if (left_btn && left_paddle_y > PADDLE_STEP)
                left_paddle_y <= left_paddle_y - PADDLE_STEP;
            else if (!left_btn && left_paddle_y + PADDLE_H + PADDLE_STEP < V_VISIBLE)
                left_paddle_y <= left_paddle_y + PADDLE_STEP;
            if (right_btn && right_paddle_y > PADDLE_STEP)
                right_paddle_y <= right_paddle_y - PADDLE_STEP;
            else if (!right_btn && right_paddle_y + PADDLE_H + PADDLE_STEP < V_VISIBLE)
                right_paddle_y <= right_paddle_y + PADDLE_STEP;

            if (!ball_dy && ball_y <= BALL_STEP) begin
                ball_y <= 0;
                ball_dy <= 1'b1;
            end else if (ball_dy && ball_bottom + BALL_STEP >= V_VISIBLE) begin
                ball_y <= V_VISIBLE - BALL_SIZE;
                ball_dy <= 1'b0;
            end else if (ball_dy) ball_y <= ball_y + BALL_STEP;
            else ball_y <= ball_y - BALL_STEP;

            if (!ball_dx && left_hit) begin
                ball_x <= LEFT_PADDLE_X;
                ball_dx <= 1'b1;
            end else if (ball_dx && right_hit) begin
                ball_x <= RIGHT_PADDLE_X - BALL_SIZE;
                ball_dx <= 1'b0;
            end else if (ball_dx && ball_right + BALL_STEP >= H_VISIBLE) begin
                if (score_left != 4'hf) score_left <= score_left + 1'b1;
                ball_x <= (H_VISIBLE - BALL_SIZE) / 2;
                ball_y <= (V_VISIBLE - BALL_SIZE) / 2;
                ball_dx <= 1'b0;
                ball_dy <= 1'b0;
            end else if (!ball_dx && ball_x <= BALL_STEP) begin
                if (score_right != 4'hf) score_right <= score_right + 1'b1;
                ball_x <= (H_VISIBLE - BALL_SIZE) / 2;
                ball_y <= (V_VISIBLE - BALL_SIZE) / 2;
                ball_dx <= 1'b1;
                ball_dy <= 1'b0;
            end else if (ball_dx) ball_x <= ball_x + BALL_STEP;
            else ball_x <= ball_x - BALL_STEP;
        end else game_count <= game_count + 1'b1;
    end

    wire in_left_paddle = h_count >= LEFT_X && h_count < LEFT_X + PADDLE_W &&
                          v_count >= left_paddle_y && v_count < left_paddle_y + PADDLE_H;
    wire in_right_paddle = h_count >= RIGHT_X && h_count < RIGHT_X + PADDLE_W &&
                           v_count >= right_paddle_y && v_count < right_paddle_y + PADDLE_H;
    wire in_ball = h_count >= ball_x && h_count < ball_x + BALL_SIZE &&
                   v_count >= ball_y && v_count < ball_y + BALL_SIZE;
    wire center_line = h_count >= H_VISIBLE/2 - 2 && h_count < H_VISIBLE/2 + 2 &&
                       (v_count[3:0] < 8);
    reg [11:0] pixel;
    always @* begin
        if (!active_video) pixel = 12'h000;
        else if (in_ball) pixel = 12'hFFF;
        else if (in_left_paddle || in_right_paddle) pixel = 12'h0F0;
        else if (center_line) pixel = 12'h444;
        else pixel = 12'h000;
    end
    assign vga_r = pixel[11:8];
    assign vga_g = pixel[7:4];
    assign vga_b = pixel[3:0];
endmodule

