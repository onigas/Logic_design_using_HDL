`timescale 1ns / 1ps

module pong_renderer #(
    parameter integer H_VISIBLE = 1024,
    parameter integer V_VISIBLE = 600,
    parameter integer PADDLE_W = 12,
    parameter integer PADDLE_H = 72,
    parameter integer PADDLE_MARGIN = 24,
    parameter integer BALL_SIZE = 10
) (
    input wire [15:0] h_count,
    input wire [15:0] v_count,
    input wire active_video,
    input wire [9:0] left_paddle_y,
    input wire [9:0] right_paddle_y,
    input wire [9:0] ball_x,
    input wire [9:0] ball_y,
    input wire [3:0] score_left,
    input wire [3:0] score_right,
    input wire game_over,
    input wire paused,
    input wire winner,
    input wire [3:0] leaderboard_difference,
    input wire [7:0] name_length,
    input wire [63:0] name_text,
    input wire name_required_error,
    input wire leaderboard_mode,
    input wire [2:0] leaderboard_index,
    output wire [3:0] red,
    output wire [3:0] green,
    output wire [3:0] blue
);
    localparam integer LEFT_X = PADDLE_MARGIN;
    localparam integer RIGHT_X = H_VISIBLE - PADDLE_MARGIN - PADDLE_W;
    localparam integer SCORE_X = 40;
    localparam integer SCORE_Y = 24;
    localparam integer SCORE_SCALE = 4;
    localparam integer SCORE_W = 3 * SCORE_SCALE;
    localparam integer SCORE_H = 5 * SCORE_SCALE;
    localparam integer RIGHT_SCORE_X = H_VISIBLE - SCORE_X - SCORE_W;
    wire in_left_paddle = h_count >= LEFT_X && h_count < LEFT_X + PADDLE_W && v_count >= left_paddle_y && v_count < left_paddle_y + PADDLE_H;
    wire in_right_paddle = h_count >= RIGHT_X && h_count < RIGHT_X + PADDLE_W && v_count >= right_paddle_y && v_count < right_paddle_y + PADDLE_H;
    wire in_ball = !game_over && h_count >= ball_x && h_count < ball_x + BALL_SIZE &&
                   v_count >= ball_y && v_count < ball_y + BALL_SIZE;
    wire center_line = h_count >= H_VISIBLE/2 - 2 && h_count < H_VISIBLE/2 + 2 && (v_count[3:0] < 8);
    wire in_left_score = h_count >= SCORE_X && h_count < SCORE_X + SCORE_W &&
                         v_count >= SCORE_Y && v_count < SCORE_Y + SCORE_H;
    wire in_right_score = h_count >= RIGHT_SCORE_X && h_count < RIGHT_SCORE_X + SCORE_W &&
                          v_count >= SCORE_Y && v_count < SCORE_Y + SCORE_H;
    wire [14:0] left_score_bitmap = score_bitmap(score_left);
    wire [14:0] right_score_bitmap = score_bitmap(score_right);
    wire left_score_pixel = in_left_score &&
        left_score_bitmap[14 - (((v_count - SCORE_Y) / SCORE_SCALE) * 3 +
                               ((h_count - SCORE_X) / SCORE_SCALE))];
    wire right_score_pixel = in_right_score &&
        right_score_bitmap[14 - (((v_count - SCORE_Y) / SCORE_SCALE) * 3 +
                                ((h_count - RIGHT_SCORE_X) / SCORE_SCALE))];
    wire [14:0] leaderboard_bitmap = score_bitmap(leaderboard_difference);
    wire leaderboard_pixel = game_over && h_count >= H_VISIBLE/2 - 12 && h_count < H_VISIBLE/2 + 12 &&
        v_count >= 278 && v_count < 318 &&
        leaderboard_bitmap[14 - (((v_count - 278) / SCORE_SCALE) * 3 +
        ((h_count - (H_VISIBLE/2 - 12)) / SCORE_SCALE))];
    localparam integer GAME_X = 377;
    localparam integer GAME_Y = 210;
    localparam integer GAME_SCALE = 5;
    localparam integer GAME_CHAR_W = 6 * GAME_SCALE;
    wire game_text_area = game_over && !leaderboard_mode && h_count >= GAME_X && h_count < GAME_X + 9 * GAME_CHAR_W &&
                          v_count >= GAME_Y && v_count < GAME_Y + 7 * GAME_SCALE;
    wire [3:0] game_char_raw = (h_count - GAME_X) / GAME_CHAR_W;
    wire [3:0] game_char = (game_char_raw == 4) ? 15 :
                           ((game_char_raw > 4) ? game_char_raw - 1 : game_char_raw);
    wire [2:0] game_row = (v_count - GAME_Y) / GAME_SCALE;
    wire [2:0] game_col = ((h_count - GAME_X) % GAME_CHAR_W) / GAME_SCALE;
    reg [4:0] game_glyph_row;
    always @* begin
        game_glyph_row = 5'b00000;
        case (game_char)
            0: case (game_row)
                0: game_glyph_row = 5'b01110; 1: game_glyph_row = 5'b10001;
                2: game_glyph_row = 5'b10000; 3: game_glyph_row = 5'b10111;
                4: game_glyph_row = 5'b10001; 5: game_glyph_row = 5'b10001;
                6: game_glyph_row = 5'b01110; endcase // G
            1: case (game_row)
                0: game_glyph_row = 5'b01110; 1: game_glyph_row = 5'b10001;
                2: game_glyph_row = 5'b10001; 3: game_glyph_row = 5'b11111;
                4: game_glyph_row = 5'b10001; 5: game_glyph_row = 5'b10001;
                6: game_glyph_row = 5'b10001; endcase // A
            2: case (game_row)
                0: game_glyph_row = 5'b10001; 1: game_glyph_row = 5'b11011;
                2: game_glyph_row = 5'b10101; 3: game_glyph_row = 5'b10101;
                4: game_glyph_row = 5'b10001; 5: game_glyph_row = 5'b10001;
                6: game_glyph_row = 5'b10001; endcase // M
            3: case (game_row)
                0: game_glyph_row = 5'b11111; 1: game_glyph_row = 5'b10000;
                2: game_glyph_row = 5'b10000; 3: game_glyph_row = 5'b11110;
                4: game_glyph_row = 5'b10000; 5: game_glyph_row = 5'b10000;
                6: game_glyph_row = 5'b11111; endcase // E
            4: case (game_row)
                0: game_glyph_row = 5'b01110; 1: game_glyph_row = 5'b10001;
                2: game_glyph_row = 5'b10001; 3: game_glyph_row = 5'b10001;
                4: game_glyph_row = 5'b10001; 5: game_glyph_row = 5'b10001;
                6: game_glyph_row = 5'b01110; endcase // O
            5: case (game_row)
                0: game_glyph_row = 5'b10001; 1: game_glyph_row = 5'b10001;
                2: game_glyph_row = 5'b10001; 3: game_glyph_row = 5'b01010;
                4: game_glyph_row = 5'b01010; 5: game_glyph_row = 5'b00100;
                6: game_glyph_row = 5'b00100; endcase // V
            6: case (game_row)
                0: game_glyph_row = 5'b11111; 1: game_glyph_row = 5'b10000;
                2: game_glyph_row = 5'b10000; 3: game_glyph_row = 5'b11110;
                4: game_glyph_row = 5'b10000; 5: game_glyph_row = 5'b10000;
                6: game_glyph_row = 5'b11111; endcase // E
            7: case (game_row)
                0: game_glyph_row = 5'b11110; 1: game_glyph_row = 5'b10001;
                2: game_glyph_row = 5'b10001; 3: game_glyph_row = 5'b11110;
                4: game_glyph_row = 5'b10100; 5: game_glyph_row = 5'b10010;
                6: game_glyph_row = 5'b10001; endcase // R
            default: game_glyph_row = 5'b00000;
        endcase
    end
    wire game_text_pixel = game_text_area && game_char != 15 &&
                           game_col < 5 && game_glyph_row[4 - game_col];
    wire game_box_border = game_over && !leaderboard_mode &&
        ((h_count >= 340 && h_count < 684 && (v_count == 180 || v_count == 380)) ||
         (v_count >= 180 && v_count <= 380 && (h_count == 340 || h_count == 683)));
    wire name_box_border = game_over && !leaderboard_mode &&
        ((h_count >= 465 && h_count < 635 && (v_count == 300 || v_count == 340)) ||
         (v_count >= 300 && v_count <= 340 && (h_count == 465 || h_count == 634)));
    localparam integer NAME_X = 365;
    localparam integer NAME_Y = 308;
    localparam integer NAME_SCALE = 3;
    localparam integer NAME_CHAR_W = 6 * NAME_SCALE;
    wire name_area = game_over && !leaderboard_mode && h_count >= NAME_X && h_count < NAME_X + 5 * NAME_CHAR_W &&
                     v_count >= NAME_Y && v_count < NAME_Y + 21;
    wire [2:0] name_char = (h_count - NAME_X) / NAME_CHAR_W;
    wire [2:0] name_row = (v_count - NAME_Y) / NAME_SCALE;
    wire [2:0] name_col = ((h_count - NAME_X) % NAME_CHAR_W) / NAME_SCALE;
    wire [2:0] typed_col = ((h_count - 475) % NAME_CHAR_W) / NAME_SCALE;
    wire [2:0] typed_row = (v_count - NAME_Y) / NAME_SCALE;
    reg [4:0] name_glyph_row;
    always @* begin
        name_glyph_row = 5'b00000;
        case (name_char)
            0: case (name_row) // N
                0: name_glyph_row=5'b10001; 1: name_glyph_row=5'b11001;
                2: name_glyph_row=5'b10101; 3: name_glyph_row=5'b10011;
                4: name_glyph_row=5'b10001; 5: name_glyph_row=5'b10001;
                6: name_glyph_row=5'b10001; endcase
            1: case (name_row) // A
                0: name_glyph_row=5'b01110; 1: name_glyph_row=5'b10001;
                2: name_glyph_row=5'b10001; 3: name_glyph_row=5'b11111;
                4: name_glyph_row=5'b10001; 5: name_glyph_row=5'b10001;
                6: name_glyph_row=5'b10001; endcase
            2: case (name_row) // M
                0: name_glyph_row=5'b10001; 1: name_glyph_row=5'b11011;
                2: name_glyph_row=5'b10101; 3: name_glyph_row=5'b10101;
                4: name_glyph_row=5'b10001; 5: name_glyph_row=5'b10001;
                6: name_glyph_row=5'b10001; endcase
            3: case (name_row) // E
                0: name_glyph_row=5'b11111; 1: name_glyph_row=5'b10000;
                2: name_glyph_row=5'b10000; 3: name_glyph_row=5'b11110;
                4: name_glyph_row=5'b10000; 5: name_glyph_row=5'b10000;
                6: name_glyph_row=5'b11111; endcase
            4: case (name_row) // colon
                1: name_glyph_row=5'b00100; 2: name_glyph_row=5'b00100;
                5: name_glyph_row=5'b00100; 6: name_glyph_row=5'b00100; endcase
        endcase
    end
    wire name_text_pixel = name_area && name_col < 5 && name_glyph_row[4-name_col];
    wire [2:0] typed_index = (h_count - 475) / NAME_CHAR_W;
    wire [7:0] typed_char = name_text[typed_index*8 +: 8];
    wire typed_area = game_over && !leaderboard_mode && h_count >= 475 && h_count < 619 &&
                      v_count >= NAME_Y && v_count < NAME_Y + 21 &&
                      typed_col < 5 && typed_index < name_length;
    reg [4:0] typed_glyph_row;
    function [4:0] ascii_row;
        input [7:0] ch; input [2:0] row;
        begin
            ascii_row=0;
            case (ch)
                "A","a": case(row) 0:ascii_row=14;1:ascii_row=17;2:ascii_row=17;3:ascii_row=31;4:ascii_row=17;5:ascii_row=17;6:ascii_row=17;endcase
                "B","b": case(row) 0:ascii_row=30;1:ascii_row=17;2:ascii_row=17;3:ascii_row=30;4:ascii_row=17;5:ascii_row=17;6:ascii_row=30;endcase
                "C","c": case(row) 0:ascii_row=15;1:ascii_row=16;2:ascii_row=16;3:ascii_row=16;4:ascii_row=16;5:ascii_row=16;6:ascii_row=15;endcase
                "D","d": case(row) 0:ascii_row=30;1:ascii_row=17;2:ascii_row=17;3:ascii_row=17;4:ascii_row=17;5:ascii_row=17;6:ascii_row=30;endcase
                "E","e": case(row) 0:ascii_row=31;1:ascii_row=16;2:ascii_row=16;3:ascii_row=30;4:ascii_row=16;5:ascii_row=16;6:ascii_row=31;endcase
                "F","f": case(row) 0:ascii_row=31;1:ascii_row=16;2:ascii_row=16;3:ascii_row=30;4:ascii_row=16;5:ascii_row=16;6:ascii_row=16;endcase
                "G","g": case(row) 0:ascii_row=14;1:ascii_row=17;2:ascii_row=16;3:ascii_row=23;4:ascii_row=17;5:ascii_row=17;6:ascii_row=15;endcase
                "H","h": case(row) 0:ascii_row=17;1:ascii_row=17;2:ascii_row=17;3:ascii_row=31;4:ascii_row=17;5:ascii_row=17;6:ascii_row=17;endcase
                "I","i": case(row) 0:ascii_row=14;1:ascii_row=4;2:ascii_row=4;3:ascii_row=4;4:ascii_row=4;5:ascii_row=4;6:ascii_row=14;endcase
                "J","j": case(row) 0:ascii_row=7;1:ascii_row=2;2:ascii_row=2;3:ascii_row=2;4:ascii_row=18;5:ascii_row=18;6:ascii_row=12;endcase
                "K","k": case(row) 0:ascii_row=17;1:ascii_row=18;2:ascii_row=20;3:ascii_row=24;4:ascii_row=20;5:ascii_row=18;6:ascii_row=17;endcase
                "L","l": case(row) 0:ascii_row=16;1:ascii_row=16;2:ascii_row=16;3:ascii_row=16;4:ascii_row=16;5:ascii_row=16;6:ascii_row=31;endcase
                "M","m": case(row) 0:ascii_row=17;1:ascii_row=27;2:ascii_row=21;3:ascii_row=21;4:ascii_row=17;5:ascii_row=17;6:ascii_row=17;endcase
                "N","n": case(row) 0:ascii_row=17;1:ascii_row=25;2:ascii_row=21;3:ascii_row=19;4:ascii_row=17;5:ascii_row=17;6:ascii_row=17;endcase
                "O","o","0": case(row) 0:ascii_row=14;1:ascii_row=17;2:ascii_row=17;3:ascii_row=17;4:ascii_row=17;5:ascii_row=17;6:ascii_row=14;endcase
                "P","p": case(row) 0:ascii_row=30;1:ascii_row=17;2:ascii_row=17;3:ascii_row=30;4:ascii_row=16;5:ascii_row=16;6:ascii_row=16;endcase
                "Q","q": case(row) 0:ascii_row=14;1:ascii_row=17;2:ascii_row=17;3:ascii_row=17;4:ascii_row=21;5:ascii_row=18;6:ascii_row=13;endcase
                "R","r": case(row) 0:ascii_row=30;1:ascii_row=17;2:ascii_row=17;3:ascii_row=30;4:ascii_row=20;5:ascii_row=18;6:ascii_row=17;endcase
                "S","s","5": case(row) 0:ascii_row=15;1:ascii_row=16;2:ascii_row=16;3:ascii_row=14;4:ascii_row=1;5:ascii_row=1;6:ascii_row=30;endcase
                "T","t": case(row) 0:ascii_row=31;1:ascii_row=4;2:ascii_row=4;3:ascii_row=4;4:ascii_row=4;5:ascii_row=4;6:ascii_row=4;endcase
                "U","u": case(row) 0:ascii_row=17;1:ascii_row=17;2:ascii_row=17;3:ascii_row=17;4:ascii_row=17;5:ascii_row=17;6:ascii_row=14;endcase
                "V","v": case(row) 0:ascii_row=17;1:ascii_row=17;2:ascii_row=17;3:ascii_row=17;4:ascii_row=10;5:ascii_row=10;6:ascii_row=4;endcase
                "W","w": case(row) 0:ascii_row=17;1:ascii_row=17;2:ascii_row=17;3:ascii_row=21;4:ascii_row=21;5:ascii_row=21;6:ascii_row=10;endcase
                "X","x": case(row) 0:ascii_row=17;1:ascii_row=17;2:ascii_row=10;3:ascii_row=4;4:ascii_row=10;5:ascii_row=17;6:ascii_row=17;endcase
                "Y","y": case(row) 0:ascii_row=17;1:ascii_row=17;2:ascii_row=10;3:ascii_row=4;4:ascii_row=4;5:ascii_row=4;6:ascii_row=4;endcase
                "Z","z": case(row) 0:ascii_row=31;1:ascii_row=1;2:ascii_row=2;3:ascii_row=4;4:ascii_row=8;5:ascii_row=16;6:ascii_row=31;endcase
                "1": case(row) 0:ascii_row=4;1:ascii_row=12;2:ascii_row=4;3:ascii_row=4;4:ascii_row=4;5:ascii_row=4;6:ascii_row=14;endcase
                "2": case(row) 0:ascii_row=14;1:ascii_row=17;2:ascii_row=1;3:ascii_row=2;4:ascii_row=4;5:ascii_row=8;6:ascii_row=31;endcase
                "3": case(row) 0:ascii_row=30;1:ascii_row=1;2:ascii_row=1;3:ascii_row=14;4:ascii_row=1;5:ascii_row=1;6:ascii_row=30;endcase
                "4": case(row) 0:ascii_row=2;1:ascii_row=6;2:ascii_row=10;3:ascii_row=18;4:ascii_row=31;5:ascii_row=2;6:ascii_row=2;endcase
                "6": case(row) 0:ascii_row=14;1:ascii_row=16;2:ascii_row=16;3:ascii_row=30;4:ascii_row=17;5:ascii_row=17;6:ascii_row=14;endcase
                "7": case(row) 0:ascii_row=31;1:ascii_row=1;2:ascii_row=2;3:ascii_row=4;4:ascii_row=8;5:ascii_row=8;6:ascii_row=8;endcase
                "8": case(row) 0:ascii_row=14;1:ascii_row=17;2:ascii_row=17;3:ascii_row=14;4:ascii_row=17;5:ascii_row=17;6:ascii_row=14;endcase
                "9": case(row) 0:ascii_row=14;1:ascii_row=17;2:ascii_row=17;3:ascii_row=15;4:ascii_row=1;5:ascii_row=1;6:ascii_row=14;endcase
                " ": ascii_row=0;
                default: ascii_row=0;
            endcase
        end
    endfunction
    always @* typed_glyph_row = ascii_row(typed_char, typed_row);
    wire typed_name_pixel = typed_area && typed_glyph_row[4-typed_col];
    wire [2:0] paused_char = (h_count - 864) / 24;
    wire [2:0] paused_col = ((h_count - 864) % 24) / 4;
    wire [2:0] paused_row = (v_count - 560) / 4;
    reg [7:0] paused_ascii;
    always @* begin
        case (paused_char)
            0: paused_ascii="P"; 1: paused_ascii="A"; 2: paused_ascii="U";
            3: paused_ascii="S"; 4: paused_ascii="E"; 5: paused_ascii="D";
            default: paused_ascii=" ";
        endcase
    end
    wire [4:0] paused_glyph = ascii_row(paused_ascii, paused_row);
    wire paused_text_pixel = paused && !game_over && h_count >= 864 && h_count < 1008 &&
        v_count >= 560 && v_count < 588 && ((h_count - 864) % 24) < 20 &&
        paused_glyph[4-paused_col];
    wire game_window_fill = game_over && !leaderboard_mode && h_count >= 320 && h_count <= 703 &&
                            v_count >= 160 && v_count <= 420;
    wire leaderboard_border = leaderboard_mode &&
        ((h_count >= 320 && h_count <= 703 && (v_count == 160 || v_count == 460)) ||
         (v_count >= 160 && v_count <= 460 && (h_count == 320 || h_count == 703)));
    wire [3:0] table_char = (h_count - 370) / 24;
    wire [2:0] table_col = ((h_count - 370) % 24) / 4;
    wire [2:0] table_row = (v_count - 220) / 4;
    reg [7:0] table_ascii;
    always @* begin
        case (table_char)
            0: table_ascii="L"; 1: table_ascii="E"; 2: table_ascii="A"; 3: table_ascii="D";
            4: table_ascii="E"; 5: table_ascii="R"; 6: table_ascii="B"; 7: table_ascii="O";
            8: table_ascii="A"; 9: table_ascii="R"; 10: table_ascii="D";
            default: table_ascii=" ";
        endcase
    end
    wire [4:0] table_glyph = ascii_row(table_ascii, table_row);
    wire leaderboard_title_pixel = leaderboard_mode && h_count >= 370 && h_count < 634 &&
        ((h_count - 370) % 24) < 20 && v_count >= 220 && v_count < 248 &&
        table_glyph[4-table_col];
    wire [3:0] label_idx = (h_count - 350) / 24;
    reg [7:0] label_ascii;
    always @* begin
        case (label_idx)
            0:label_ascii="N";1:label_ascii="A";2:label_ascii="M";3:label_ascii="E";
            5:label_ascii="P";6:label_ascii="O";7:label_ascii="I";8:label_ascii="N";9:label_ascii="T";10:label_ascii="S";
            default:label_ascii=" ";
        endcase
    end
    wire [2:0] label_col = ((h_count - 350) % 24) / 4;
    wire [2:0] label_row = (v_count - 275) / 4;
    wire [4:0] label_glyph = ascii_row(label_ascii,label_row);
    wire header_label_pixel = leaderboard_mode && h_count >= 350 && h_count < 614 &&
        ((h_count - 350) % 24) < 20 && v_count >= 275 && v_count < 303 &&
        label_glyph[4-label_col];
    localparam integer LEADERBOARD_ROW_Y = 315;
    localparam integer LEADERBOARD_ROW_PITCH = 24;
    wire [2:0] stored_col = ((h_count - 355) % 20) / 3;
    wire [2:0] stored_row = ((v_count - LEADERBOARD_ROW_Y) % LEADERBOARD_ROW_PITCH) / 3;
    wire [2:0] stored_index = (h_count - 350) / 20;
    wire [7:0] stored_char = name_text[stored_index*8 +: 8];
    wire [4:0] stored_glyph = ascii_row(stored_char,stored_row);
    wire stored_name_pixel = leaderboard_mode && h_count >= 355 && h_count < 505 &&
        ((h_count - 350) % 20) >= 5 && ((h_count - 350) % 20) < 20 &&
        v_count >= LEADERBOARD_ROW_Y && v_count < LEADERBOARD_ROW_Y + 5 * LEADERBOARD_ROW_PITCH &&
        ((v_count - LEADERBOARD_ROW_Y) % LEADERBOARD_ROW_PITCH) < 21 && stored_index < name_length &&
        stored_glyph[4-stored_col];
    wire [14:0] points_bitmap = score_bitmap(leaderboard_difference);
    // A stored score is one 3x5 digit. Center it in the 24-pixel-wide
    // leaderboard column so bitmap indexing stays within the 15-bit glyph.
    // Values 10-15 use two compact 3x5 digits, each scaled to 2x4 pixels.
    wire [2:0] points_row = ((v_count - LEADERBOARD_ROW_Y) % LEADERBOARD_ROW_PITCH) / 4;
    wire [2:0] points_two_digit_col = (h_count - 596) / 2;
    wire [3:0] points_two_digit_bit = 14 - (points_row * 3) - (points_two_digit_col % 3);
    wire [3:0] points_digit = (leaderboard_difference >= 4'd10) ?
        ((points_two_digit_col < 3) ? 4'd1 : leaderboard_difference % 4'd10) : leaderboard_difference;
    wire [14:0] points_digit_bitmap = score_bitmap(points_digit);
    wire points_glyph_pixel = (leaderboard_difference >= 4'd10) ?
        points_digit_bitmap[points_two_digit_bit] :
        points_bitmap[14-((((v_count-LEADERBOARD_ROW_Y) % LEADERBOARD_ROW_PITCH)/4)*3+((h_count-596)/4))];
    wire points_pixel = leaderboard_mode && name_length != 0 && h_count >= 596 && h_count < 608 &&
        v_count >= LEADERBOARD_ROW_Y && v_count < LEADERBOARD_ROW_Y + 5 * LEADERBOARD_ROW_PITCH &&
        ((v_count - LEADERBOARD_ROW_Y) % LEADERBOARD_ROW_PITCH) < 20 && points_glyph_pixel;
    // Validation alert window is shown while the 10-second timer is active.
    wire error_window = name_required_error && !leaderboard_mode && h_count >= 312 && h_count <= 711 &&
                        v_count >= 250 && v_count <= 350;
    wire error_border = name_required_error && !leaderboard_mode &&
        ((h_count >= 312 && h_count <= 711 && (v_count == 250 || v_count == 350)) ||
         (v_count >= 250 && v_count <= 350 && (h_count == 312 || h_count == 711)));
    // Fit the full validation message in the alert window using 3-pixel
    // glyph cells: 25 characters at 15 pixels per character.
    wire [8:0] error_x = h_count - 324;
    wire [4:0] error_char = error_x / 15;
    wire [2:0] error_col = (error_x % 15) / 3;
    wire [2:0] error_row = (v_count - 290) / 3;
    reg [7:0] error_ascii;
    always @* begin
        case (error_char)
            0: error_ascii="N"; 1: error_ascii="A"; 2: error_ascii="M";
            3: error_ascii="E"; 4: error_ascii=" "; 5: error_ascii="I";
            6: error_ascii="N"; 7: error_ascii="P"; 8: error_ascii="U";
            9: error_ascii="T"; 10: error_ascii=" "; 11: error_ascii="F";
            12: error_ascii="I"; 13: error_ascii="E"; 14: error_ascii="L";
            15: error_ascii="D"; 16: error_ascii=" "; 17: error_ascii="R";
            18: error_ascii="E"; 19: error_ascii="Q"; 20: error_ascii="U";
            21: error_ascii="I"; 22: error_ascii="R"; 23: error_ascii="E";
            24: error_ascii="D";
            default: error_ascii=0;
        endcase
    end
    wire [4:0] error_glyph_row = ascii_row(error_ascii,error_row);
    wire error_text_pixel = name_required_error && !leaderboard_mode && h_count >= 324 && h_count < 699 &&
        ((error_x % 15) < 15) && v_count >= 290 && v_count < 311 && error_glyph_row[4-error_col];
    reg [11:0] pixel;

    function [14:0] score_bitmap;
        input [3:0] digit;
        begin
            case (digit)
                4'd0: score_bitmap = 15'b111101101101111;
                4'd1: score_bitmap = 15'b010110010010111;
                4'd2: score_bitmap = 15'b111001111100111;
                4'd3: score_bitmap = 15'b111001111001111;
                4'd4: score_bitmap = 15'b101101111001001;
                4'd5: score_bitmap = 15'b111100111001111;
                4'd6: score_bitmap = 15'b111100111101111;
                4'd7: score_bitmap = 15'b111001001001001;
                4'd8: score_bitmap = 15'b111101111101111;
                4'd9: score_bitmap = 15'b111101111001111;
                default: score_bitmap = 15'b000000000000000;
            endcase
        end
    endfunction

    always @* begin
        if (!active_video) pixel = 12'h000;
        else if (error_text_pixel || error_border) pixel = 12'hFFF;
        else if (error_window) pixel = 12'h000;
        else if (leaderboard_mode && h_count >= 320 && h_count <= 703 && v_count >= 160 && v_count <= 460 &&
                 (leaderboard_border || leaderboard_title_pixel || header_label_pixel || stored_name_pixel || points_pixel)) pixel = 12'hFFF;
        else if (leaderboard_mode && h_count >= 320 && h_count <= 703 && v_count >= 160 && v_count <= 460) pixel = 12'h000;
        else if (paused_text_pixel) pixel = 12'hFFF;
        else if (in_ball) pixel = 12'hFFF;
        else if (game_text_pixel || game_box_border || name_box_border || name_text_pixel || typed_name_pixel) pixel = 12'hFFF;
        else if (game_window_fill) pixel = 12'h000;
        else if (left_score_pixel || right_score_pixel) pixel = 12'hFFF;
        else if (in_left_paddle || in_right_paddle) pixel = 12'h0F0;
        else if (center_line) pixel = 12'h444;
        else pixel = 12'h000;
    end
    assign red = pixel[11:8];
    assign green = pixel[7:4];
    assign blue = pixel[3:0];
endmodule
