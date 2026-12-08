`timescale 1ns / 1ps

module pong_game #(
    parameter integer CLK_HZ = 100_000_000,
    parameter integer H_VISIBLE = 1024,
    parameter integer V_VISIBLE = 600,
    parameter integer PADDLE_H = 72,
    parameter integer PADDLE_STEP = 6,
    parameter integer BALL_SIZE = 10,
    parameter integer BALL_STEP = 4
) (
    input wire clk,
    input wire reset,
    input wire paused,
    input wire p1_up,
    input wire p1_down,
    input wire p2_up,
    input wire p2_down,
    output reg [3:0] score_left,
    output reg [3:0] score_right,
    output reg [9:0] left_paddle_y,
    output reg [9:0] right_paddle_y,
    output reg [9:0] ball_x,
    output reg [9:0] ball_y,
    output reg game_over,
    output reg winner,
    output reg [3:0] leaderboard_difference,
    output reg paddle_hit
);
    localparam integer LEFT_PADDLE_X = 24 + 12;
    localparam integer RIGHT_PADDLE_X = H_VISIBLE - 24 - 12 - BALL_SIZE;
    localparam integer GAME_DIV = CLK_HZ / 60;
    localparam integer WINNING_SCORE = 3;
    reg [31:0] game_count;
    reg ball_dx;
    reg ball_dy;
    wire [10:0] ball_right = {1'b0, ball_x} + BALL_SIZE;
    wire [10:0] ball_bottom = {1'b0, ball_y} + BALL_SIZE;
    wire left_hit = !ball_dx && ball_x <= LEFT_PADDLE_X &&
                    ball_x >= LEFT_PADDLE_X - BALL_STEP &&
                    ball_bottom >= left_paddle_y && ball_y <= left_paddle_y + PADDLE_H;
    wire right_hit = ball_dx && ball_right >= RIGHT_PADDLE_X &&
                     ball_right <= RIGHT_PADDLE_X + BALL_STEP &&
                     ball_bottom >= right_paddle_y && ball_y <= right_paddle_y + PADDLE_H;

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
            game_over <= 1'b0;
            winner <= 1'b0;
            leaderboard_difference <= 0;
            paddle_hit <= 1'b0;
        end else if (game_over) begin
            game_over <= 1'b1;
            paddle_hit <= 1'b0;
        end else if (paused) begin
            paddle_hit <= 1'b0;
        end else if (game_count >= GAME_DIV - 1) begin
            game_count <= 0;
            paddle_hit <= 1'b0;
            if (p1_up && left_paddle_y > PADDLE_STEP) left_paddle_y <= left_paddle_y - PADDLE_STEP;
            else if (p1_down && left_paddle_y + PADDLE_H + PADDLE_STEP < V_VISIBLE) left_paddle_y <= left_paddle_y + PADDLE_STEP;
            if (p2_up && right_paddle_y > PADDLE_STEP) right_paddle_y <= right_paddle_y - PADDLE_STEP;
            else if (p2_down && right_paddle_y + PADDLE_H + PADDLE_STEP < V_VISIBLE) right_paddle_y <= right_paddle_y + PADDLE_STEP;

            if (!ball_dy && ball_y <= BALL_STEP) begin ball_y <= 0; ball_dy <= 1'b1; end
            else if (ball_dy && ball_bottom + BALL_STEP >= V_VISIBLE) begin ball_y <= V_VISIBLE - BALL_SIZE; ball_dy <= 1'b0; end
            else if (ball_dy) ball_y <= ball_y + BALL_STEP;
            else ball_y <= ball_y - BALL_STEP;

            if (!ball_dx && left_hit) begin ball_x <= LEFT_PADDLE_X; ball_dx <= 1'b1; paddle_hit <= 1'b1; end
            else if (ball_dx && right_hit) begin ball_x <= RIGHT_PADDLE_X - BALL_SIZE; ball_dx <= 1'b0; paddle_hit <= 1'b1; end
            else if (ball_dx && ball_right + BALL_STEP >= H_VISIBLE) begin
                if (score_left != 4'hf) score_left <= score_left + 1'b1;
                if (score_left == WINNING_SCORE - 1) begin
                    game_over <= 1'b1;
                    winner <= 1'b0;
                    leaderboard_difference <= (score_left + 1'b1 >= score_right) ? score_left + 1'b1 - score_right : 0;
                end
                ball_x <= (H_VISIBLE - BALL_SIZE) / 2; ball_y <= (V_VISIBLE - BALL_SIZE) / 2; ball_dx <= 1'b0; ball_dy <= 1'b0;
            end else if (!ball_dx && ball_x <= BALL_STEP) begin
                if (score_right != 4'hf) score_right <= score_right + 1'b1;
                if (score_right == WINNING_SCORE - 1) begin
                    game_over <= 1'b1;
                    winner <= 1'b1;
                    leaderboard_difference <= (score_right + 1'b1 >= score_left) ? score_right + 1'b1 - score_left : 0;
                end
                ball_x <= (H_VISIBLE - BALL_SIZE) / 2; ball_y <= (V_VISIBLE - BALL_SIZE) / 2; ball_dx <= 1'b1; ball_dy <= 1'b0;
            end else if (ball_dx) ball_x <= ball_x + BALL_STEP;
            else ball_x <= ball_x - BALL_STEP;
        end else begin
            game_count <= game_count + 1'b1;
            paddle_hit <= 1'b0;
        end
    end
endmodule
