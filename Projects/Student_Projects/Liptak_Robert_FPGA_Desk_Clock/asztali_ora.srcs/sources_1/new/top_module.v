`timescale 1ns / 1ps

module top_module #(

    parameter BLINK_BIT = 25
)(
    input  wire        CLK100MHZ,
    input  wire        CPU_RESETN,
    input  wire        BTNC, BTNU, BTNL, BTNR, BTND,
    input  wire [15:0] SW,
    output wire        CA, CB, CC, CD, CE, CF, CG,
    output wire        DP,
    output wire [7:0]  AN,
    output wire [15:0] LED,
    output wire        UART_RXD_OUT,
    output wire        AUD_PWM,
    output wire        AUD_SD
);

    wire rst = ~CPU_RESETN;

    wire btnc_lvl, btnu_lvl, btnl_lvl, btnr_lvl, btnd_lvl;
    wire btnc_p,   btnu_p,   btnl_p,   btnr_p,   btnd_p;

    debounce_module u_db_c (.clk(CLK100MHZ), .rst(rst), .btn_in(BTNC), .btn_out(btnc_lvl), .press(btnc_p));
    debounce_module u_db_u (.clk(CLK100MHZ), .rst(rst), .btn_in(BTNU), .btn_out(btnu_lvl), .press(btnu_p));
    debounce_module u_db_l (.clk(CLK100MHZ), .rst(rst), .btn_in(BTNL), .btn_out(btnl_lvl), .press(btnl_p));
    debounce_module u_db_r (.clk(CLK100MHZ), .rst(rst), .btn_in(BTNR), .btn_out(btnr_lvl), .press(btnr_p));
    debounce_module u_db_d (.clk(CLK100MHZ), .rst(rst), .btn_in(BTND), .btn_out(btnd_lvl), .press(btnd_p));

    localparam FIELD_HOUR = 2'd0;
    localparam FIELD_MIN  = 2'd1;
    localparam FIELD_SEC  = 2'd2;

    localparam FIELD_MONTH = 2'd0;
    localparam FIELD_DAY   = 2'd1;

    localparam TARGET_TIME  = 2'd0;
    localparam TARGET_DATE  = 2'd1;
    localparam TARGET_ALARM = 2'd2;

    wire ringing;

    reg       set_mode;
    reg [1:0] set_target;
    reg [1:0] set_field;

    wire set_date  = (set_target == TARGET_DATE);
    wire set_alarm = (set_target == TARGET_ALARM);
    wire two_field = set_date | set_alarm;

    always @(posedge CLK100MHZ) begin
        if (rst) begin
            set_mode   <= 1'b0;
            set_target <= TARGET_TIME;
            set_field  <= FIELD_HOUR;
        end else if (btnc_p && !ringing) begin
            set_mode   <= ~set_mode;
            set_target <= SW[2] ? TARGET_ALARM : SW[1] ? TARGET_DATE : TARGET_TIME;
            set_field  <= FIELD_HOUR;
        end else if (set_mode && two_field && (btnr_p || btnl_p)) begin

            set_field <= (set_field == FIELD_MONTH) ? FIELD_DAY : FIELD_MONTH;
        end else if (set_mode && btnr_p) begin

            case (set_field)
                FIELD_HOUR: set_field <= FIELD_MIN;
                FIELD_MIN:  set_field <= FIELD_SEC;
                default:    set_field <= FIELD_HOUR;
            endcase
        end else if (set_mode && btnl_p) begin

            case (set_field)
                FIELD_HOUR: set_field <= FIELD_SEC;
                FIELD_SEC:  set_field <= FIELD_MIN;
                default:    set_field <= FIELD_HOUR;
            endcase
        end
    end

    wire time_edit  = set_mode & (set_target == TARGET_TIME);
    wire date_edit  = set_mode & set_date;
    wire alarm_edit = set_mode & set_alarm;

    wire tick_1hz;

    timebase #(
        .DIVIDER (100_000_000)
    ) u_timebase (
        .clk      (CLK100MHZ),
        .rst      (rst | time_edit),
        .tick_1hz (tick_1hz)
    );

    wire [7:0] sec, min, hour;
    wire       day_tick;

    time_counter u_time (
        .clk       (CLK100MHZ),
        .rst       (rst),
        .tick      (tick_1hz & ~time_edit),
        .set_field (set_field),
        .set_inc   (btnu_p & time_edit),
        .set_dec   (btnd_p & time_edit),
        .sec       (sec),
        .min       (min),
        .hour      (hour),
        .day_tick  (day_tick)
    );

    wire [7:0] month, day;

    date_counter u_date (
        .clk       (CLK100MHZ),
        .rst       (rst),
        .day_tick  (day_tick),
        .set_field (set_field[0]),
        .set_inc   (btnu_p & date_edit),
        .set_dec   (btnd_p & date_edit),
        .month     (month),
        .day       (day)
    );

    wire [7:0] alarm_hour, alarm_min;

    alarm u_alarm (
        .clk        (CLK100MHZ),
        .rst        (rst),
        .tick       (tick_1hz & ~time_edit),
        .hour       (hour),
        .min        (min),
        .sec        (sec),
        .armed      (SW[15]),
        .stop       (btnc_p),
        .set_field  (set_field[0]),
        .set_inc    (btnu_p & alarm_edit),
        .set_dec    (btnd_p & alarm_edit),
        .alarm_hour (alarm_hour),
        .alarm_min  (alarm_min),
        .ringing    (ringing)
    );

    uart_logger u_uart (
        .clk     (CLK100MHZ),
        .rst     (rst),
        .send    (tick_1hz & ~time_edit),
        .month   (month),
        .day     (day),
        .hour    (hour),
        .min     (min),
        .sec     (sec),
        .ringing (ringing),
        .tx      (UART_RXD_OUT)
    );

    wire audio;

    beeper u_beep (
        .clk    (CLK100MHZ),
        .rst    (rst),
        .enable (ringing),
        .audio  (audio)
    );

    assign AUD_PWM = audio ? 1'bz : 1'b0;
    assign AUD_SD  = 1'b1;

    reg [BLINK_BIT:0] blink_cnt;

    always @(posedge CLK100MHZ) begin
        if (rst || btnc_p || btnu_p || btnd_p || btnl_p || btnr_p)
            blink_cnt <= 0;
        else
            blink_cnt <= blink_cnt + 1'b1;
    end

    wire blink_off = blink_cnt[BLINK_BIT];

    reg [7:0] field_mask;

    always @* begin
        case (set_field)
            FIELD_HOUR: field_mask = 8'b1100_0000;
            FIELD_MIN:  field_mask = 8'b0001_1000;
            FIELD_SEC:  field_mask = 8'b0000_0011;
            default:    field_mask = 8'b0000_0000;
        endcase
    end

    wire [7:0] blank = (set_mode && blink_off) ? field_mask : 8'b0000_0000;

    wire [1:0] view = set_mode ? set_target :
                      SW[2]    ? TARGET_ALARM :
                      SW[1]    ? TARGET_DATE  : TARGET_TIME;

    wire [31:0] digits_time  = {hour,       4'hA, min,       4'hA, sec};
    wire [31:0] digits_date  = {month,      4'hA, day,       4'hF, 4'hF, 4'hF};
    wire [31:0] digits_alarm = {alarm_hour, 4'hA, alarm_min, 4'hF, 4'hB, 4'hC};

    wire [31:0] digits = (view == TARGET_ALARM) ? digits_alarm :
                         (view == TARGET_DATE)  ? digits_date  : digits_time;

    wire [6:0] seg;

    seg7 u_seg7 (
        .clk    (CLK100MHZ),
        .rst    (rst),
        .digits (digits),
        .dp_in  (8'b0000_0000),
        .blank  (blank),
        .seg    (seg),
        .dp     (DP),
        .an     (AN)
    );

    assign {CG, CF, CE, CD, CC, CB, CA} = seg;

    wire ring_flash = blink_cnt[BLINK_BIT-1];

    assign LED = ringing ? {16{ring_flash}}
                         : {set_mode, SW[15], 9'b0, btnd_lvl, btnr_lvl, btnl_lvl, btnu_lvl, btnc_lvl};

endmodule
