`timescale 1ns / 1ps

module pong_pixel_clock (
    input  wire clk_in,
    input  wire reset,
    output wire pixel_clk,
    output wire locked
);
    wire pixel_clk_unbuf;
    wire mmcm_feedback;

    MMCME2_BASE #(
        .CLKIN1_PERIOD(10.0),
        .DIVCLK_DIVIDE(1),
        .CLKFBOUT_MULT_F(8.0),
        .CLKOUT0_DIVIDE_F(15.625),
        .CLKOUT0_PHASE(0.0),
        .CLKOUT0_DUTY_CYCLE(0.5),
        .BANDWIDTH("OPTIMIZED"),
        .STARTUP_WAIT("FALSE")
    ) pixel_clock_mmcm (
        .CLKIN1(clk_in),
        .CLKFBIN(mmcm_feedback),
        .CLKFBOUT(mmcm_feedback),
        .CLKOUT0(pixel_clk_unbuf),
        .CLKOUT0B(), .CLKOUT1(), .CLKOUT1B(),
        .CLKOUT2(), .CLKOUT2B(), .CLKOUT3(), .CLKOUT3B(),
        .CLKOUT4(), .CLKOUT5(), .CLKOUT6(),
        .LOCKED(locked),
        .PWRDWN(1'b0),
        .RST(reset)
    );

    BUFG pixel_clock_buffer (.I(pixel_clk_unbuf), .O(pixel_clk));
endmodule
