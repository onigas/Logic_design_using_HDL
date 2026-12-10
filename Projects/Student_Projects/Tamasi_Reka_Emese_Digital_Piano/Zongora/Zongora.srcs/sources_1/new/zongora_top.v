
`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 15.10.2026 18:41:14
// Design Name: 
// Module Name: zongora_top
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

module zongora_top(
    input  wire       CLK100MHZ,
    input  wire       BTNU,       // Record
    input  wire       BTND,       // Stop
    input  wire       BTNC,       // Play
    input  wire       BTNL,       // Clear
    inout  wire       PS2_CLK,
    inout  wire       PS2_DATA,
    output wire       AUD_PWM,
    output wire       AUD_SD,
    output wire [2:0] LED         // LED[0]: recording, LED[1]: playing, LED[2]: has_recording
);

    parameter [5:0]  NO_NOTE      = 6'd63;
    parameter [6:0]  MAX_EVENTS   = 7'd64;
    parameter [31:0] MIN_DURATION = 32'd100_000; // ~1 ms @ 100 MHz
    parameter [19:0] DB_MAX       = 20'd999_999; // ~10 ms @ 100 MHz
    
    // PS/2 es hangkimenet jelek
    wire [7:0] scan_code;
    wire       scan_valid;
    wire       tone_signal;

    // Billentyuzet allapot
    reg       break_pending = 1'b0;
    reg       shift_pressed = 1'b0;
    reg [7:0] current_key   = 8'h00;
    reg [5:0] live_note     = NO_NOTE;
    reg [5:0] mapped_note;

    // Gombok szinkronizalasa es pergésmentesítése (~10 ms @ 100 MHz)
    reg [2:0]  btnu_sync = 3'b000, btnd_sync = 3'b000, btnc_sync = 3'b000, btnl_sync = 3'b000;
    reg [19:0] db_cnt_u = 20'd0, db_cnt_d = 20'd0, db_cnt_c = 20'd0, db_cnt_l = 20'd0;
    reg        btnu_clean = 1'b0, btnd_clean = 1'b0, btnc_clean = 1'b0, btnl_clean = 1'b0;
    reg        btnu_prev  = 1'b0, btnd_prev  = 1'b0, btnc_prev  = 1'b0, btnl_prev  = 1'b0;

    wire record_pressed = btnu_clean & ~btnu_prev;
    wire stop_pressed   = btnd_clean & ~btnd_prev;
    wire play_pressed   = btnc_clean & ~btnc_prev;
    wire clear_pressed  = btnl_clean & ~btnl_prev;

    // Felvetel es lejatszas allapotai
    localparam [2:0] PLAY_IDLE      = 3'd0,
                     PLAY_SET_ADDR  = 3'd1,
                     PLAY_WAIT_BRAM = 3'd2,
                     PLAY_RUN_NOTE  = 3'd3;

    reg        recording     = 1'b0;
    reg        playing       = 1'b0;
    reg [2:0]  play_state    = PLAY_IDLE;

    reg [6:0]  record_count  = 7'd0;     // Rogzitett esemenyek szama (0..64)
    reg [5:0]  write_addr    = 6'd0;
    reg [5:0]  play_addr     = 6'd0;

    reg [5:0]  record_note   = NO_NOTE;  // Aktualisan mert szakasz hangja (vagy NO_NOTE)
    reg [31:0] segment_timer = 32'd0;    // Aktualis szakasz hossza orajelciklusban
    reg [31:0] play_timer    = 32'd0;    // Lejatszasnal hatralevo ciklusok

    // BRAM vezerlojelek (38 bit: [37:32] note, [31:0] duration)
    reg        ram_en   = 1'b0;
    reg        ram_we   = 1'b0;
    reg [5:0]  ram_addr = 6'd0;
    reg [37:0] ram_din  = 38'd0;
    wire [37:0] ram_dout;

    // Vegleges hangkimenet vezerlese (elo hang vagy lejatszas)
    reg        tone_enable = 1'b0;
    reg [31:0] half_period = 32'd0;

    assign PS2_CLK  = 1'bz;
    assign PS2_DATA = 1'bz;

    ps2_receiver keyboard_receiver (
        .clk(CLK100MHZ),
        .ps2_clk(PS2_CLK),
        .ps2_data(PS2_DATA),
        .scan_code(scan_code),
        .scan_valid(scan_valid)
    );

    event_ram event_ram_inst (
        .clka(CLK100MHZ),
        .ena(ram_en),
        .wea(ram_we),
        .addra(ram_addr),
        .dina(ram_din),
        .douta(ram_dout)
    );

    tone_genering sound_generator (
        .clk(CLK100MHZ),
        .enable(tone_enable),
        .half_period(half_period),
        .tone(tone_signal)
    );

    assign AUD_SD  = 1'b1;
    assign AUD_PWM = tone_enable ? tone_signal : 1'b0;

    assign LED[0] = recording;
    assign LED[1] = playing;
    assign LED[2] = (record_count > 7'd0);

    // 1. Gombok szinkronizalasa + debounce + elerzekeles
    always @(posedge CLK100MHZ) begin
        btnu_sync <= {btnu_sync[1:0], BTNU};
        btnd_sync <= {btnd_sync[1:0], BTND};
        btnc_sync <= {btnc_sync[1:0], BTNC};
        btnl_sync <= {btnl_sync[1:0], BTNL};

        // BTNU
        if (btnu_sync[2] == btnu_clean) db_cnt_u <= 20'd0;
        else if (db_cnt_u == DB_MAX) begin btnu_clean <= btnu_sync[2]; db_cnt_u <= 20'd0; end
        else db_cnt_u <= db_cnt_u + 20'd1;

        // BTND
        if (btnd_sync[2] == btnd_clean) db_cnt_d <= 20'd0;
        else if (db_cnt_d == DB_MAX) begin btnd_clean <= btnd_sync[2]; db_cnt_d <= 20'd0; end
        else db_cnt_d <= db_cnt_d + 20'd1;

        // BTNC
        if (btnc_sync[2] == btnc_clean) db_cnt_c <= 20'd0;
        else if (db_cnt_c == DB_MAX) begin btnc_clean <= btnc_sync[2]; db_cnt_c <= 20'd0; end
        else db_cnt_c <= db_cnt_c + 20'd1;

        // BTNL
        if (btnl_sync[2] == btnl_clean) db_cnt_l <= 20'd0;
        else if (db_cnt_l == DB_MAX) begin btnl_clean <= btnl_sync[2]; db_cnt_l <= 20'd0; end
        else db_cnt_l <= db_cnt_l + 20'd1;

        btnu_prev <= btnu_clean;
        btnd_prev <= btnd_clean;
        btnc_prev <= btnc_clean;
        btnl_prev <= btnl_clean;
    end

    // 2. Kromatikus hangskala (C3 = 0 .. C#7 = 49)
    always @(*) begin
        case (scan_code)
            // C3-C4
            8'h61: mapped_note = 6'd0;
            8'h1A: mapped_note = 6'd2;
            8'h22: mapped_note = 6'd4;
            8'h21: mapped_note = 6'd5;
            8'h2A: mapped_note = 6'd7;
            8'h32: mapped_note = 6'd9;
            8'h31: mapped_note = 6'd11;
            8'h3A: mapped_note = 6'd12;

            // C4-C5
            8'h1C: mapped_note = 6'd12;
            8'h1B: mapped_note = 6'd14;
            8'h23: mapped_note = 6'd16;
            8'h2B: mapped_note = 6'd17;
            8'h34: mapped_note = 6'd19;
            8'h33: mapped_note = 6'd21;
            8'h3B: mapped_note = 6'd23;
            8'h42: mapped_note = 6'd24;

            // C5-C6
            8'h15: mapped_note = 6'd24;
            8'h1D: mapped_note = 6'd26;
            8'h24: mapped_note = 6'd28;
            8'h2D: mapped_note = 6'd29;
            8'h2C: mapped_note = 6'd31;
            8'h35: mapped_note = 6'd33;
            8'h3C: mapped_note = 6'd35;
            8'h43: mapped_note = 6'd36;

            // C6-C7
            8'h16: mapped_note = 6'd36;
            8'h1E: mapped_note = 6'd38;
            8'h26: mapped_note = 6'd40;
            8'h25: mapped_note = 6'd41;
            8'h2E: mapped_note = 6'd43;
            8'h36: mapped_note = 6'd45;
            8'h3D: mapped_note = 6'd47;
            8'h3E: mapped_note = 6'd48;

            default: mapped_note = NO_NOTE;
        endcase
    end

    // 3. Hangmagassag -> 100 MHz-es felperiodus
    function [31:0] note_period;
        input [5:0] note;
        begin
            case (note)
                6'd0:  note_period = 32'd382226;
                6'd1:  note_period = 32'd360773;
                6'd2:  note_period = 32'd340524;
                6'd3:  note_period = 32'd321412;
                6'd4:  note_period = 32'd303373;
                6'd5:  note_period = 32'd286346;
                6'd6:  note_period = 32'd270274;
                6'd7:  note_period = 32'd255105;
                6'd8:  note_period = 32'd240787;
                6'd9:  note_period = 32'd227273;
                6'd10: note_period = 32'd214517;
                6'd11: note_period = 32'd202477;

                6'd12: note_period = 32'd191113;
                6'd13: note_period = 32'd180386;
                6'd14: note_period = 32'd170262;
                6'd15: note_period = 32'd160706;
                6'd16: note_period = 32'd151686;
                6'd17: note_period = 32'd143173;
                6'd18: note_period = 32'd135137;
                6'd19: note_period = 32'd127553;
                6'd20: note_period = 32'd120394;
                6'd21: note_period = 32'd113636;
                6'd22: note_period = 32'd107258;
                6'd23: note_period = 32'd101238;

                6'd24: note_period = 32'd95556;
                6'd25: note_period = 32'd90193;
                6'd26: note_period = 32'd85131;
                6'd27: note_period = 32'd80353;
                6'd28: note_period = 32'd75843;
                6'd29: note_period = 32'd71586;
                6'd30: note_period = 32'd67569;
                6'd31: note_period = 32'd63776;
                6'd32: note_period = 32'd60197;
                6'd33: note_period = 32'd56818;
                6'd34: note_period = 32'd53629;
                6'd35: note_period = 32'd50619;

                6'd36: note_period = 32'd47778;
                6'd37: note_period = 32'd45097;
                6'd38: note_period = 32'd42566;
                6'd39: note_period = 32'd40177;
                6'd40: note_period = 32'd37922;
                6'd41: note_period = 32'd35793;
                6'd42: note_period = 32'd33784;
                6'd43: note_period = 32'd31888;
                6'd44: note_period = 32'd30098;
                6'd45: note_period = 32'd28409;
                6'd46: note_period = 32'd26815;
                6'd47: note_period = 32'd25310;

                6'd48: note_period = 32'd23889;
                6'd49: note_period = 32'd22548;
                default: note_period = 32'd0;
            endcase
        end
    endfunction

    // 4. PS/2 billentyu es Shift kezelese (lejatszas kozben le van tiltva, hogy ne zavarjon)
    always @(posedge CLK100MHZ) begin
        if (playing) begin
            break_pending <= 1'b0;
            shift_pressed <= 1'b0;
            current_key   <= 8'h00;
            live_note     <= NO_NOTE;
        end
        else if (scan_valid) begin
            if (scan_code == 8'hF0) begin
                break_pending <= 1'b1;
            end
            else if (break_pending) begin
                break_pending <= 1'b0;
                if (scan_code == 8'h12 || scan_code == 8'h59) begin
                    shift_pressed <= 1'b0;
                end
                else if (scan_code == current_key) begin
                    current_key <= 8'h00;
                    live_note   <= NO_NOTE;
                end
            end
            else begin
                if (scan_code == 8'h12 || scan_code == 8'h59) begin
                    shift_pressed <= 1'b1;
                end
                else if (mapped_note != NO_NOTE) begin
                    current_key <= scan_code;
                    if (shift_pressed && mapped_note < 6'd49)
                        live_note <= mapped_note + 6'd1;
                    else
                        live_note <= mapped_note;
                end
            end
        end
    end

    // 5. Felvetel, lejatszas, BRAM es hangkimenet vezerlese egyetlen szinkron blokkban
    always @(posedge CLK100MHZ) begin
        // Alapertelmezett BRAM impulzus-jelek
        ram_en <= 1'b0;
        ram_we <= 1'b0;

        // Torles (BTNL)
        if (clear_pressed) begin
            recording     <= 1'b0;
            playing       <= 1'b0;
            play_state    <= PLAY_IDLE;
            record_count  <= 7'd0;
            write_addr    <= 6'd0;
            play_addr     <= 6'd0;
            segment_timer <= 32'd0;
            play_timer    <= 32'd0;
            record_note   <= NO_NOTE;
            tone_enable   <= 1'b0;
            half_period   <= 32'd0;
        end
        else begin
            // --- FELVETEL VEZERLESE ---
            if (record_pressed && !recording && !playing) begin
                recording     <= 1'b1;
                record_count  <= 7'd0;
                write_addr    <= 6'd0;
                segment_timer <= 32'd0;
                record_note   <= live_note;
            end
            else if (recording) begin
                // Ha lejar a tarhely (64 esemeny) vagy megnyomjak a Stopot (BTND)
                if (stop_pressed || (record_count >= MAX_EVENTS)) begin
                    if (record_count < MAX_EVENTS && segment_timer >= MIN_DURATION) begin
                        ram_en       <= 1'b1;
                        ram_we       <= 1'b1;
                        ram_addr     <= write_addr;
                        ram_din      <= {record_note, segment_timer};
                        write_addr   <= write_addr + 6'd1;
                        record_count <= record_count + 7'd1;
                    end
                    recording     <= 1'b0;
                    segment_timer <= 32'd0;
                end
                // Hang- vagy szunetvaltas kozben lezarjuk az elozo szakaszt
                else if (live_note != record_note) begin
                    if (segment_timer >= MIN_DURATION) begin
                        ram_en       <= 1'b1;
                        ram_we       <= 1'b1;
                        ram_addr     <= write_addr;
                        ram_din      <= {record_note, segment_timer};
                        write_addr   <= write_addr + 6'd1;
                        record_count <= record_count + 7'd1;
                    end
                    record_note   <= live_note;
                    segment_timer <= 32'd1;
                end
                else begin
                    segment_timer <= segment_timer + 32'd1;
                end
            end

            // --- LEJATSZAS ALLAPOTGÉP (BTNC) ---
            if (play_pressed && !recording && !playing && (record_count > 7'd0)) begin
                playing    <= 1'b1;
                play_addr  <= 6'd0;
                play_state <= PLAY_SET_ADDR;
            end
            else if (playing) begin
                // Bármikor megszakítható a Stop (BTND) gombbal
                if (stop_pressed) begin
                    playing     <= 1'b0;
                    play_state  <= PLAY_IDLE;
                    tone_enable <= 1'b0;
                    half_period <= 32'd0;
                end
                else begin
                    case (play_state)
                        PLAY_SET_ADDR: begin
                            ram_en     <= 1'b1;
                            ram_we     <= 1'b0;
                            ram_addr   <= play_addr;
                            play_state <= PLAY_WAIT_BRAM;
                        end

                        // A Block RAM douta 1 orajel mulva ervenyes a cim beallitasa utan
                        PLAY_WAIT_BRAM: begin
                            play_state <= PLAY_RUN_NOTE;
                        end

                        PLAY_RUN_NOTE: begin
                            // Elsõ ciklusban az esemény indítása, utána visszaszámlálás
                            if (play_timer == 32'd0) begin
                                if (ram_dout[37:32] == NO_NOTE || ram_dout[31:0] == 32'd0) begin
                                    tone_enable <= 1'b0;
                                    half_period <= 32'd0;
                                end
                                else begin
                                    half_period <= note_period(ram_dout[37:32]);
                                    tone_enable <= (note_period(ram_dout[37:32]) != 32'd0);
                                end

                                if (ram_dout[31:0] > 32'd1)
                                    play_timer <= ram_dout[31:0] - 32'd1;
                                else begin
                                    tone_enable <= 1'b0;
                                    half_period <= 32'd0;
                                    if ({1'b0, play_addr} + 7'd1 < record_count) begin
                                        play_addr  <= play_addr + 6'd1;
                                        play_state <= PLAY_SET_ADDR;
                                    end
                                    else begin
                                        playing    <= 1'b0;
                                        play_state <= PLAY_IDLE;
                                    end
                                end
                            end
                            else if (play_timer == 32'd1) begin
                                play_timer  <= 32'd0;
                                tone_enable <= 1'b0;
                                half_period <= 32'd0;

                                if ({1'b0, play_addr} + 7'd1 < record_count) begin
                                    play_addr  <= play_addr + 6'd1;
                                    play_state <= PLAY_SET_ADDR;
                                end
                                else begin
                                    playing    <= 1'b0;
                                    play_state <= PLAY_IDLE;
                                end
                            end
                            else begin
                                play_timer <= play_timer - 32'd1;
                            end
                        end

                        default: begin
                            playing     <= 1'b0;
                            play_state  <= PLAY_IDLE;
                            tone_enable <= 1'b0;
                            half_period <= 32'd0;
                        end
                    endcase
                end
            end

            // --- ELO HANGJATEK KIMENETE (amikor nem jatszunk vissza) ---
            if (!playing) begin
                if (live_note == NO_NOTE) begin
                    tone_enable <= 1'b0;
                    half_period <= 32'd0;
                end
                else begin
                    half_period <= note_period(live_note);
                    tone_enable <= (note_period(live_note) != 32'd0);
                end
            end
        end
    end

endmodule