`timescale 1ns / 1ps

module pong_video_timing #(
    parameter integer H_VISIBLE = 1024,
    parameter integer H_FRONT = 160,
    parameter integer H_SYNC = 20,
    parameter integer H_TOTAL = 1344,
    parameter integer V_VISIBLE = 600,
    parameter integer V_FRONT = 12,
    parameter integer V_SYNC = 3,
    parameter integer V_TOTAL = 635
) (
    input wire pixel_clk,
    input wire reset,
    output reg [15:0] h_count,
    output reg [15:0] v_count,
    output wire hsync,
    output wire vsync,
    output wire active_video
);
    always @(posedge pixel_clk) begin
        if (reset) begin
            h_count <= 0;
            v_count <= 0;
        end else if (h_count == H_TOTAL - 1) begin
            h_count <= 0;
            if (v_count == V_TOTAL - 1) v_count <= 0;
            else v_count <= v_count + 1'b1;
        end else begin
            h_count <= h_count + 1'b1;
        end
    end

    assign hsync = ~((h_count >= H_VISIBLE + H_FRONT) &&
                     (h_count < H_VISIBLE + H_FRONT + H_SYNC));
    assign vsync = ~((v_count >= V_VISIBLE + V_FRONT) &&
                     (v_count < V_VISIBLE + V_FRONT + V_SYNC));
    assign active_video = (h_count < H_VISIBLE) && (v_count < V_VISIBLE);
endmodule
