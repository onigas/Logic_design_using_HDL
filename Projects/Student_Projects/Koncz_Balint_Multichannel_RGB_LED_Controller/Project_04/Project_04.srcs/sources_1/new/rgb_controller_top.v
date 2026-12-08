`timescale 1ns / 1ps

module rgb_controller_top (
    input  wire        CLK100MHZ,
    input  wire [15:0] SW,
    input  wire        BTNC,
    input  wire        BTNR,
    input  wire        BTNU,
    input  wire        BTND,
    input  wire        BTNL,
    output wire [15:0] LED,
    output wire        LED16_R, LED16_G, LED16_B,
    output wire        LED17_R, LED17_G, LED17_B,
    output wire [3:1]  JA,
    output wire [7:0]  AN,
    output wire [6:0]  SEG
);

    // 1. Bemeneti szinkronizálók és pergésmentesítõk
    reg [15:0] sw_s0 = 16'd0, sw_s1 = 16'd0;
    always @(posedge CLK100MHZ) begin
        sw_s0 <= SW;
        sw_s1 <= sw_s0;
    end

    wire rst = BTNL;
    wire p_load_man, p_load_rom, p_inc, p_dec;

    btn_debouncer db_c (.clk(CLK100MHZ), .rst(rst), .btn_in(BTNC), .btn_pulse(p_load_man));
    btn_debouncer db_r (.clk(CLK100MHZ), .rst(rst), .btn_in(BTNR), .btn_pulse(p_load_rom));
    btn_debouncer db_u (.clk(CLK100MHZ), .rst(rst), .btn_in(BTNU), .btn_pulse(p_inc));
    btn_debouncer db_d (.clk(CLK100MHZ), .rst(rst), .btn_in(BTND), .btn_pulse(p_dec));

    wire [7:0] sw_val     = sw_s1[7:0];
    wire [2:0] rom_addr   = sw_s1[2:0];
    wire [1:0] ch_sel     = sw_s1[9:8];
    wire [1:0] led_sel    = sw_s1[11:10];
    wire [1:0] mode_sel   = sw_s1[13:12];
    wire       fast_speed = sw_s1[14];
    wire       en_gamma   = sw_s1[15];

    // 2. Színpaletta ROM és 9x 8-bites regisztertömb
    wire [71:0] rom_data;
    color_preset_rom preset_rom_inst (
        .preset_addr(rom_addr),
        .preset_data(rom_data)
    );

    reg [7:0] m_r1 = 8'h00, m_g1 = 8'hFF, m_b1 = 8'hFF;
    reg [7:0] m_r2 = 8'hFF, m_g2 = 8'h00, m_b2 = 8'h80;
    reg [7:0] m_r3 = 8'h80, m_g3 = 8'h00, m_b3 = 8'hFF;
    reg [2:0] active_preset = 3'd1;

    function [7:0] step8(input [7:0] val, input dir_up);
        begin
            if (dir_up) step8 = (val > 8'd247) ? 8'd255 : (val + 8'd8);
            else        step8 = (val < 8'd8)   ? 8'd0   : (val - 8'd8);
        end
    endfunction

    wire sel_ld1 = (led_sel == 2'b00) || (led_sel == 2'b11);
    wire sel_ld2 = (led_sel == 2'b01) || (led_sel == 2'b11);
    wire sel_ld3 = (led_sel == 2'b10) || (led_sel == 2'b11);

    wire sel_r = (ch_sel == 2'b00) || (ch_sel == 2'b11);
    wire sel_g = (ch_sel == 2'b01) || (ch_sel == 2'b11);
    wire sel_b = (ch_sel == 2'b10) || (ch_sel == 2'b11);

    always @(posedge CLK100MHZ) begin
        if (rst) begin
            {m_r1, m_g1, m_b1} <= {8'h00, 8'hFF, 8'hFF};
            {m_r2, m_g2, m_b2} <= {8'hFF, 8'h00, 8'h80};
            {m_r3, m_g3, m_b3} <= {8'h80, 8'h00, 8'hFF};
            active_preset      <= 3'd1;
        end else if (p_load_rom) begin
            {m_r1, m_g1, m_b1, m_r2, m_g2, m_b2, m_r3, m_g3, m_b3} <= rom_data;
            active_preset <= rom_addr;
        end else if (mode_sel == 2'b00) begin
            if (p_load_man) begin
                if (sel_ld1) begin
                    if (sel_r) m_r1 <= sw_val;
                    if (sel_g) m_g1 <= sw_val;
                    if (sel_b) m_b1 <= sw_val;
                end
                if (sel_ld2) begin
                    if (sel_r) m_r2 <= sw_val;
                    if (sel_g) m_g2 <= sw_val;
                    if (sel_b) m_b2 <= sw_val;
                end
                if (sel_ld3) begin
                    if (sel_r) m_r3 <= sw_val;
                    if (sel_g) m_g3 <= sw_val;
                    if (sel_b) m_b3 <= sw_val;
                end
            end else if (p_inc || p_dec) begin
                if (sel_ld1) begin
                    if (sel_r) m_r1 <= step8(m_r1, p_inc);
                    if (sel_g) m_g1 <= step8(m_g1, p_inc);
                    if (sel_b) m_b1 <= step8(m_b1, p_inc);
                end
                if (sel_ld2) begin
                    if (sel_r) m_r2 <= step8(m_r2, p_inc);
                    if (sel_g) m_g2 <= step8(m_g2, p_inc);
                    if (sel_b) m_b2 <= step8(m_b2, p_inc);
                end
                if (sel_ld3) begin
                    if (sel_r) m_r3 <= step8(m_r3, p_inc);
                    if (sel_g) m_g3 <= step8(m_g3, p_inc);
                    if (sel_b) m_b3 <= step8(m_b3, p_inc);
                end
            end
        end
    end

    // 3. Effekt idõzítõ és 9 csatornás effekt motorok
    reg [19:0] spd_cnt = 20'd0;
    reg        fx_tick = 1'b0;
    wire [19:0] spd_limit = fast_speed ? 20'd150_000 : 20'd600_000;

    always @(posedge CLK100MHZ) begin
        if (rst) begin
            spd_cnt <= 20'd0;
            fx_tick <= 1'b0;
        end else if (spd_cnt >= spd_limit) begin
            spd_cnt <= 20'd0;
            fx_tick <= 1'b1;
        end else begin
            spd_cnt <= spd_cnt + 1'b1;
            fx_tick <= 1'b0;
        end
    end

    // EFFEKT 1: 3-fázisú HSV Rainbow Fade
    reg [2:0] f_phase = 3'd0;
    reg [7:0] f_step  = 8'd0;

    always @(posedge CLK100MHZ) begin
        if (rst) begin
            f_phase <= 3'd0;
            f_step  <= 8'd0;
        end else if (fx_tick) begin
            if (f_step == 8'd255) begin
                f_step  <= 8'd0;
                f_phase <= (f_phase == 3'd5) ? 3'd0 : (f_phase + 1'b1);
            end else begin
                f_step <= f_step + 1'b1;
            end
        end
    end

    function [23:0] hsv_wheel(input [2:0] ph, input [7:0] st);
        begin
            case (ph)
                3'd0: hsv_wheel = {8'd255,    st,        8'd0     };
                3'd1: hsv_wheel = {8'd255-st, 8'd255,    8'd0     };
                3'd2: hsv_wheel = {8'd0,      8'd255,    st       };
                3'd3: hsv_wheel = {8'd0,      8'd255-st, 8'd255   };
                3'd4: hsv_wheel = {st,        8'd0,      8'd255   };
                default: hsv_wheel = {8'd255, 8'd0,      8'd255-st};
            endcase
        end
    endfunction

    wire [2:0] ph2 = (f_phase >= 3'd4) ? (f_phase - 3'd4) : (f_phase + 3'd2);
    wire [2:0] ph3 = (f_phase >= 3'd2) ? (f_phase - 3'd2) : (f_phase + 3'd4);

    wire [23:0] fade_rgb1 = hsv_wheel(f_phase, f_step);
    wire [23:0] fade_rgb2 = hsv_wheel(ph2,     f_step);
    wire [23:0] fade_rgb3 = hsv_wheel(ph3,     f_step);

    // EFFEKT 2: Brightness Pulsing
    reg       p_dir = 1'b0;
    reg [7:0] p_env = 8'd0;

    always @(posedge CLK100MHZ) begin
        if (rst) begin
            p_dir <= 1'b0;
            p_env <= 8'd0;
        end else if (fx_tick) begin
            if (!p_dir) begin
                if (p_env == 8'd255) p_dir <= 1'b1;
                else                 p_env <= p_env + 1'b1;
            end else begin
                if (p_env == 8'd0)   p_dir <= 1'b0;
                else                 p_env <= p_env - 1'b1;
            end
        end
    end

    wire [7:0] env_inv = 8'd255 - p_env;
    reg  [7:0] pr1_r, pg1_r, pb1_r;
    reg  [7:0] pr2_r, pg2_r, pb2_r;
    reg  [7:0] pr3_r, pg3_r, pb3_r;

    wire [15:0] mult_r1 = m_r1 * p_env,   mult_g1 = m_g1 * p_env,   mult_b1 = m_b1 * p_env;
    wire [15:0] mult_r2 = m_r2 * env_inv, mult_g2 = m_g2 * env_inv, mult_b2 = m_b2 * env_inv;
    wire [15:0] mult_r3 = m_r3 * p_env,   mult_g3 = m_g3 * p_env,   mult_b3 = m_b3 * p_env;

    always @(posedge CLK100MHZ) begin
        pr1_r <= mult_r1[15:8]; pg1_r <= mult_g1[15:8]; pb1_r <= mult_b1[15:8];
        pr2_r <= mult_r2[15:8]; pg2_r <= mult_g2[15:8]; pb2_r <= mult_b2[15:8];
        pr3_r <= mult_r3[15:8]; pg3_r <= mult_g3[15:8]; pb3_r <= mult_b3[15:8];
    end

    // EFFEKT 3: Alternating Carousel
    reg [6:0] alt_cnt = 7'd0;
    reg [1:0] alt_pos = 2'd0;

    always @(posedge CLK100MHZ) begin
        if (rst) begin
            alt_cnt <= 7'd0;
            alt_pos <= 2'd0;
        end else if (fx_tick) begin
            if (alt_cnt == 7'd90) begin
                alt_cnt <= 7'd0;
                alt_pos <= (alt_pos == 2'd2) ? 2'd0 : (alt_pos + 1'b1);
            end else begin
                alt_cnt <= alt_cnt + 1'b1;
            end
        end
    end

    reg [23:0] alt_rgb1, alt_rgb2, alt_rgb3;
    always @(*) begin
        case (alt_pos)
            2'd0: begin
                alt_rgb1 = {m_r1, m_g1, m_b1};
                alt_rgb2 = {m_r2, m_g2, m_b2};
                alt_rgb3 = {m_r3, m_g3, m_b3};
            end
            2'd1: begin
                alt_rgb1 = {m_r2, m_g2, m_b2};
                alt_rgb2 = {m_r3, m_g3, m_b3};
                alt_rgb3 = {m_r1, m_g1, m_b1};
            end
            default: begin
                alt_rgb1 = {m_r3, m_g3, m_b3};
                alt_rgb2 = {m_r1, m_g1, m_b1};
                alt_rgb3 = {m_r2, m_g2, m_b2};
            end
        endcase
    end

    // 4. Szinkron (regisztrált) üzemmód multiplexer (pipeline stage 2)
    reg [7:0] lin_r1 = 8'd0, lin_g1 = 8'd0, lin_b1 = 8'd0;
    reg [7:0] lin_r2 = 8'd0, lin_g2 = 8'd0, lin_b2 = 8'd0;
    reg [7:0] lin_r3 = 8'd0, lin_g3 = 8'd0, lin_b3 = 8'd0;

    always @(posedge CLK100MHZ) begin
        case (mode_sel)
            2'b00: begin
                {lin_r1, lin_g1, lin_b1} <= {m_r1, m_g1, m_b1};
                {lin_r2, lin_g2, lin_b2} <= {m_r2, m_g2, m_b2};
                {lin_r3, lin_g3, lin_b3} <= {m_r3, m_g3, m_b3};
            end
            2'b01: begin
                {lin_r1, lin_g1, lin_b1} <= fade_rgb1;
                {lin_r2, lin_g2, lin_b2} <= fade_rgb2;
                {lin_r3, lin_g3, lin_b3} <= fade_rgb3;
            end
            2'b10: begin
                {lin_r1, lin_g1, lin_b1} <= {pr1_r, pg1_r, pb1_r};
                {lin_r2, lin_g2, lin_b2} <= {pr2_r, pg2_r, pb2_r};
                {lin_r3, lin_g3, lin_b3} <= {pr3_r, pg3_r, pb3_r};
            end
            default: begin
                {lin_r1, lin_g1, lin_b1} <= alt_rgb1;
                {lin_r2, lin_g2, lin_b2} <= alt_rgb2;
                {lin_r3, lin_g3, lin_b3} <= alt_rgb3;
            end
        endcase
    end

    // 5. Szinkron Gamma-korrekciós LUT ROM-ok (pipeline stage 3)
    wire [7:0] gam_r1, gam_g1, gam_b1;
    wire [7:0] gam_r2, gam_g2, gam_b2;
    wire [7:0] gam_r3, gam_g3, gam_b3;

    gamma_lut_rom g_r1 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_r1), .pwm_out(gam_r1));
    gamma_lut_rom g_g1 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_g1), .pwm_out(gam_g1));
    gamma_lut_rom g_b1 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_b1), .pwm_out(gam_b1));

    gamma_lut_rom g_r2 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_r2), .pwm_out(gam_r2));
    gamma_lut_rom g_g2 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_g2), .pwm_out(gam_g2));
    gamma_lut_rom g_b2 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_b2), .pwm_out(gam_b2));

    gamma_lut_rom g_r3 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_r3), .pwm_out(gam_r3));
    gamma_lut_rom g_g3 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_g3), .pwm_out(gam_g3));
    gamma_lut_rom g_b3 (.clk(CLK100MHZ), .en_gamma(en_gamma), .lin_in(lin_b3), .pwm_out(gam_b3));

    // 6. 9 csatornás PWM
    wire pwm_ext_r, pwm_ext_g, pwm_ext_b;

    pwm_core_9ch pwm_9ch_inst (
        .clk(CLK100MHZ), .rst(rst),
        .r1(gam_r1), .g1(gam_g1), .b1(gam_b1),
        .r2(gam_r2), .g2(gam_g2), .b2(gam_b2),
        .r3(gam_r3), .g3(gam_g3), .b3(gam_b3),
        .pwm_r1(LED16_R),   .pwm_g1(LED16_G),   .pwm_b1(LED16_B),
        .pwm_r2(LED17_R),   .pwm_g2(LED17_G),   .pwm_b2(LED17_B),
        .pwm_r3(pwm_ext_r), .pwm_g3(pwm_ext_g), .pwm_b3(pwm_ext_b)
    );

    assign JA[1] = pwm_ext_r;
    assign JA[2] = pwm_ext_g;
    assign JA[3] = pwm_ext_b;

    assign LED[15:13] = {pwm_ext_r, pwm_ext_g, pwm_ext_b};
    assign LED[12:8]  = sw_s1[12:8];
    assign LED[7:0]   = sw_val;

    // 7. 8 db 7-szegmenses kijelzõ
    reg [7:0] disp_r, disp_g, disp_b;
    always @(*) begin
        case (led_sel)
            2'b00:   {disp_r, disp_g, disp_b} = {gam_r1, gam_g1, gam_b1};
            2'b01:   {disp_r, disp_g, disp_b} = {gam_r2, gam_g2, gam_b2};
            2'b10:   {disp_r, disp_g, disp_b} = {gam_r3, gam_g3, gam_b3};
            default: {disp_r, disp_g, disp_b} = {gam_r1, gam_g1, gam_b1};
        endcase
    end

    seven_seg_driver sseg_inst (
        .clk       (CLK100MHZ),
        .rst       (rst),
        .led_sel   (led_sel),
        .mode_sel  (mode_sel),
        .preset_id (active_preset),
        .disp_r    (disp_r),
        .disp_g    (disp_g),
        .disp_b    (disp_b),
        .an        (AN),
        .seg       (SEG)
    );

endmodule