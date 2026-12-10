`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Top: ADT7420 + ADXL362 -> UART text (1 Hz), 7-segment temperature, LED tilt bar.
// Sensors are sampled at 10 Hz (for a responsive tilt bar), a UART line is
// sent on every 10th sample (1 line / s).
//////////////////////////////////////////////////////////////////////////////////
module top(
    input  wire        CLK100MHZ,
    input  wire        CPU_RESETN,
    output wire [15:0] LED,
    inout  wire        TMP_SDA,
    output wire        TMP_SCL,
    input  wire        ACL_MISO,
    output wire        ACL_MOSI,
    output wire        ACL_SCLK,
    output wire        ACL_CSN,
    output wire        UART_RXD_OUT,
    output wire [6:0]  SEG,
    output wire        DP,
    output wire [7:0]  AN
);
    wire rst = ~CPU_RESETN;              // CPU_RESETN is active-low

    reg [23:0] smp_cnt;
    wire sample_tick = (smp_cnt == 24'd9_999_999);   // 10 Hz
    reg [3:0]  send_cnt;                 // every 10th sample goes to the UART

    reg temp_start, acc_start, fmt_start;
    wire temp_done, temp_error, acc_done, acc_error;
    wire signed [15:0] temp_raw, x_raw, y_raw, z_raw;
    wire [7:0] fmt_data;
    wire fmt_valid, fmt_done;
    wire uart_busy;
    reg [2:0] state;
    localparam WAIT=0, WTEMP=1, WACC=2, WFMT=3;
    reg [25:0] timeout_cnt;              // ~0.5 s timeout at 100 MHz
    wire timeout = (timeout_cnt==26'd49_999_999);
    reg led_temp_ok, led_acc_ok, led_uart, led_timeout;
    reg [22:0] heartbeat;

    always @(posedge CLK100MHZ) begin
      if(rst) begin
        smp_cnt<=0; send_cnt<=0; state<=WAIT; timeout_cnt<=0;
        temp_start<=0; acc_start<=0; fmt_start<=0;
        led_temp_ok<=0; led_acc_ok<=0; led_uart<=0; led_timeout<=0;
        heartbeat<=0;
      end else begin
        heartbeat<=heartbeat+1'b1;
        temp_start<=0; acc_start<=0; fmt_start<=0;
        if(sample_tick) smp_cnt<=0; else smp_cnt<=smp_cnt+1'b1;
        if(fmt_valid) led_uart<=1;
        case(state)
          WAIT: if(sample_tick) begin
            temp_start<=1; timeout_cnt<=0; led_timeout<=0; state<=WTEMP;
          end
          WTEMP: begin
            timeout_cnt<=timeout_cnt+1'b1;
            if(temp_done) begin
              led_temp_ok<=~temp_error; acc_start<=1; timeout_cnt<=0; state<=WACC;
            end else if(timeout) begin led_timeout<=1; state<=WAIT; end
          end
          WACC: begin
            timeout_cnt<=timeout_cnt+1'b1;
            if(acc_done) begin
              led_acc_ok<=~acc_error; timeout_cnt<=0;
              if(send_cnt==4'd9) begin
                send_cnt<=0; fmt_start<=1; state<=WFMT;
              end else begin
                send_cnt<=send_cnt+1'b1; state<=WAIT;
              end
            end else if(timeout) begin led_timeout<=1; state<=WAIT; end
          end
          WFMT: begin
            timeout_cnt<=timeout_cnt+1'b1;
            if(fmt_done) begin timeout_cnt<=0; state<=WAIT; end
            else if(timeout) begin led_timeout<=1; state<=WAIT; end
          end
          default: state<=WAIT;
        endcase
      end
    end

    // LED0 heartbeat, LED1 temperature OK, LED2 accelerometer OK,
    // LED3 UART has transmitted, LED4 timeout, LED5 temp protocol error,
    // LED6 temp done, LED7..LED15 tilt bar (LED11 = centre).
    wire [8:0] tilt;
    assign LED[0]=heartbeat[22];
    assign LED[1]=led_temp_ok;
    assign LED[2]=led_acc_ok;
    assign LED[3]=led_uart;
    assign LED[4]=led_timeout;
    assign LED[5]=temp_error;
    assign LED[6]=temp_done;
    assign LED[15:7]=tilt;

    adt7420_reader U_TEMP(
      .clk(CLK100MHZ),.rst(rst),.start(temp_start),.temp_raw(temp_raw),
      .done(temp_done),.error(temp_error),.TMP_SCL(TMP_SCL),.TMP_SDA(TMP_SDA));
    adxl362_reader U_ACC(
      .clk(CLK100MHZ),.rst(rst),.start(acc_start),
      .x_raw(x_raw),.y_raw(y_raw),.z_raw(z_raw),.done(acc_done),.error(acc_error),
      .ACL_CSN(ACL_CSN),.ACL_SCLK(ACL_SCLK),.ACL_MOSI(ACL_MOSI),.ACL_MISO(ACL_MISO));
    sensor_formatter U_FMT(
      .clk(CLK100MHZ),.rst(rst),.start(fmt_start),.temp_raw(temp_raw),
      .x_raw(x_raw),.y_raw(y_raw),.z_raw(z_raw),.data(fmt_data),
      .valid(fmt_valid),.busy(uart_busy),.done(fmt_done));
    uart_tx #(.CLK_HZ(100_000_000),.BAUD(115200)) U_UART(
      .clk(CLK100MHZ),.rst(rst),.data(fmt_data),.valid(fmt_valid),
      .tx(UART_RXD_OUT),.busy(uart_busy));

    tilt_bar U_TILT(.x_mg(y_raw),.bar(tilt));   // tilt bar driven by the Y axis
    seg7_temp U_SEG(.clk(CLK100MHZ),.rst(rst),.temp_raw(temp_raw),
                    .seg(SEG),.dp(DP),.an(AN));
endmodule
