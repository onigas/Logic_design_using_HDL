`timescale 1ns / 1ps

// VGA Pong top-level integration for a Nexys A7-100T.
module pong_top (
    input  wire       CLK100MHZ,
    input  wire       CPU_RESETN,
    input  wire       BTNL,
    input  wire       BTNR,
    input  wire       PS2_CLK,
    input  wire       PS2_DATA,
    input  wire       UART_TXD_IN,
    output wire       VGA_HS,
    output wire       VGA_VS,
    output wire [3:0] VGA_R,
    output wire [3:0] VGA_G,
    output wire [3:0] VGA_B,
    output wire [7:0] LED
);
    wire reset = ~CPU_RESETN;
    wire pixel_clk, mmcm_locked;
    wire video_reset = reset | ~mmcm_locked;
    wire [15:0] h_count, v_count;
    wire active_video;
    wire [3:0] score_left, score_right;
    wire [9:0] left_paddle_y, right_paddle_y, ball_x, ball_y;
    wire game_over, winner;
    wire [3:0] leaderboard_difference;
    wire p1_up, p1_down, p2_up, p2_down;

    pong_pixel_clock clock_gen (.clk_in(CLK100MHZ), .reset(reset), .pixel_clk(pixel_clk), .locked(mmcm_locked));
    pong_video_timing timing (.pixel_clk(pixel_clk), .reset(video_reset), .h_count(h_count), .v_count(v_count), .hsync(VGA_HS), .vsync(VGA_VS), .active_video(active_video));
    // pong_ps2_keyboard keyboard (.clk(CLK100MHZ), .reset(reset), .ps2_clk(PS2_CLK), .ps2_data(UART_TXD_IN), .p1_up(p1_up), .p1_down(p1_down), .p2_up(p2_up), .p2_down(p2_down));
    pong_uart_keyboard keyboard (.clk(CLK100MHZ), .reset(reset), .uart_rx(UART_TXD_IN), .p1_up(p1_up), .p1_down(p1_down), .p2_up(p2_up), .p2_down(p2_down));
    pong_game game (.clk(CLK100MHZ), .reset(reset), .p1_up(p1_up), .p1_down(p1_down), .p2_up(p2_up), .p2_down(p2_down), .score_left(score_left), .score_right(score_right), .left_paddle_y(left_paddle_y), .right_paddle_y(right_paddle_y), .ball_x(ball_x), .ball_y(ball_y), .game_over(game_over), .winner(winner), .leaderboard_difference(leaderboard_difference));
    pong_renderer renderer (.h_count(h_count), .v_count(v_count), .active_video(active_video), .left_paddle_y(left_paddle_y), .right_paddle_y(right_paddle_y), .ball_x(ball_x), .ball_y(ball_y), .score_left(score_left), .score_right(score_right), .game_over(game_over), .winner(winner), .leaderboard_difference(leaderboard_difference), .red(VGA_R), .green(VGA_G), .blue(VGA_B));
    assign LED = {score_left, score_right};
endmodule
