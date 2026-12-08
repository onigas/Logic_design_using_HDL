module pong_ps2_keyboard (
    input wire clk,
    input wire reset,
    input wire clear_name,
    input wire ps2_clk,
    input wire ps2_data,
    output reg p1_up,
    output reg p1_down,
    output reg p2_up,
    output reg p2_down,
    output reg restart,
    output reg pause_toggle,
    input wire game_over,
    input wire leaderboard_mode,
    output reg name_valid,
    output reg [7:0] name_length,
    output reg [63:0] name_text,
    output reg save_entry,
    output reg name_required_error
);
    reg [10:0] frame;
    reg [3:0] bit_count;
    reg break_code, extended;
    reg [7:0] code;
    reg [31:0] error_timer;
    localparam integer ERROR_DURATION = 1_000_000_000;
    reg ps2_clk_d, ps2_clk_meta, ps2_clk_sync;
    wire falling_edge = ps2_clk_d && !ps2_clk_sync;
    always @(posedge clk) begin
        ps2_clk_meta <= ps2_clk;
        ps2_clk_sync <= ps2_clk_meta;
        ps2_clk_d <= ps2_clk_sync;
        if (clear_name) begin name_length <= 0; name_text <= 0; end
        if (reset) begin
            frame <= 0; bit_count <= 0; break_code <= 0; extended <= 0; code <= 0;
            ps2_clk_d <= 1'b1; ps2_clk_meta <= 1'b1; ps2_clk_sync <= 1'b1;
            p1_up <= 0; p1_down <= 0; p2_up <= 0; p2_down <= 0;
            restart <= 0;
            pause_toggle <= 0;
            name_valid <= 0; name_length <= 0; name_text <= 0;
            save_entry <= 0; name_required_error <= 0; error_timer <= 0;
        end else begin
            restart <= 0;
            pause_toggle <= 0;
            name_valid <= 0;
            save_entry <= 0;
            if (name_required_error) begin
                if (error_timer >= ERROR_DURATION - 1) begin error_timer <= 0; name_required_error <= 0; end
                else error_timer <= error_timer + 1'b1;
            end
            if (falling_edge) begin
            if (bit_count == 0) begin
                if (!ps2_data) bit_count <= 1;
            end else begin
                frame[bit_count-1] <= ps2_data;
                if (bit_count == 10) begin
                    bit_count <= 0;
                    code <= frame[7:0];
                    if (frame[7:0] == 8'hF0) break_code <= 1;
                    else if (frame[7:0] == 8'hE0) extended <= 1;
                    else begin
                        if (extended && frame[7:0] == 8'h75) begin p2_up <= !break_code; end
                        if (extended && frame[7:0] == 8'h72) begin p2_down <= !break_code; end
                        if (!extended && frame[7:0] == 8'h1D) begin p1_up <= !break_code; end
                        if (!extended && frame[7:0] == 8'h1B) begin p1_down <= !break_code; end
                        if (!break_code && !extended && !game_over && frame[7:0] == 8'h76) pause_toggle <= 1;
                        if (!break_code && !extended && frame[7:0] == 8'h5A) begin
                            if (leaderboard_mode) restart <= 1;
                            else if (game_over) begin
                                if (name_length == 0) begin name_required_error <= 1; error_timer <= 0; end
                                else begin name_valid <= 1; save_entry <= 1; end
                            end else restart <= 1;
                        end
                        if (!break_code && !extended && !game_over && frame[7:0] == 8'h22) begin
                            p1_up <= 0; p1_down <= 0; p2_up <= 0; p2_down <= 0;
                        end
                        if (!break_code && !extended && game_over && !leaderboard_mode && frame[7:0] == 8'h66 && name_length != 0) begin
                            name_length <= name_length - 1'b1;
                            name_text[(name_length-1)*8 +: 8] <= 0;
                        end
                        if (!break_code && !extended && game_over && !leaderboard_mode && name_length < 8) begin
                            case (frame[7:0])
                                8'h1C: begin name_text[name_length*8 +: 8] <= "a"; name_length <= name_length + 1'b1; end
                                8'h32: begin name_text[name_length*8 +: 8] <= "b"; name_length <= name_length + 1'b1; end
                                8'h21: begin name_text[name_length*8 +: 8] <= "c"; name_length <= name_length + 1'b1; end
                                8'h23: begin name_text[name_length*8 +: 8] <= "d"; name_length <= name_length + 1'b1; end
                                8'h24: begin name_text[name_length*8 +: 8] <= "e"; name_length <= name_length + 1'b1; end
                                8'h2B: begin name_text[name_length*8 +: 8] <= "f"; name_length <= name_length + 1'b1; end
                                8'h34: begin name_text[name_length*8 +: 8] <= "g"; name_length <= name_length + 1'b1; end
                                8'h33: begin name_text[name_length*8 +: 8] <= "h"; name_length <= name_length + 1'b1; end
                                8'h43: begin name_text[name_length*8 +: 8] <= "i"; name_length <= name_length + 1'b1; end
                                8'h3B: begin name_text[name_length*8 +: 8] <= "j"; name_length <= name_length + 1'b1; end
                                8'h42: begin name_text[name_length*8 +: 8] <= "k"; name_length <= name_length + 1'b1; end
                                8'h4B: begin name_text[name_length*8 +: 8] <= "l"; name_length <= name_length + 1'b1; end
                                8'h3A: begin name_text[name_length*8 +: 8] <= "m"; name_length <= name_length + 1'b1; end
                                8'h31: begin name_text[name_length*8 +: 8] <= "n"; name_length <= name_length + 1'b1; end
                                8'h44: begin name_text[name_length*8 +: 8] <= "o"; name_length <= name_length + 1'b1; end
                                8'h4D: begin name_text[name_length*8 +: 8] <= "p"; name_length <= name_length + 1'b1; end
                                8'h15: begin name_text[name_length*8 +: 8] <= "q"; name_length <= name_length + 1'b1; end
                                8'h2D: begin name_text[name_length*8 +: 8] <= "r"; name_length <= name_length + 1'b1; end
                                8'h1B: begin name_text[name_length*8 +: 8] <= "s"; name_length <= name_length + 1'b1; end
                                8'h2C: begin name_text[name_length*8 +: 8] <= "t"; name_length <= name_length + 1'b1; end
                                8'h3C: begin name_text[name_length*8 +: 8] <= "u"; name_length <= name_length + 1'b1; end
                                8'h2A: begin name_text[name_length*8 +: 8] <= "v"; name_length <= name_length + 1'b1; end
                                8'h1D: begin name_text[name_length*8 +: 8] <= "w"; name_length <= name_length + 1'b1; end
                                8'h22: begin name_text[name_length*8 +: 8] <= "x"; name_length <= name_length + 1'b1; end
                                8'h35: begin name_text[name_length*8 +: 8] <= "y"; name_length <= name_length + 1'b1; end
                                8'h1A: begin name_text[name_length*8 +: 8] <= "z"; name_length <= name_length + 1'b1; end
                                default: ;
                            endcase
                        end
                        break_code <= 0; extended <= 0;
                    end
                end else bit_count <= bit_count + 1'b1;
            end
            end
        end
    end
endmodule

