module pong_uart_keyboard #(
    parameter integer CLKS_PER_BIT = 868
) (
    input wire clk, reset, clear_name, uart_rx, game_over, leaderboard_mode,
    output reg p1_up, p1_down, p2_up, p2_down, restart, name_valid,
    output reg [7:0] name_length,
    output reg [63:0] name_text,
    output reg save_entry,
    output reg name_required_error
);
    reg rx_meta, rx_sync, busy;
    reg [15:0] count;
    reg [3:0] bit_count;
    reg [7:0] data;
    reg [31:0] error_timer;
    localparam integer ERROR_DURATION = 1_000_000_000; // 10 s at 100 MHz
    always @(posedge clk) begin
        rx_meta <= uart_rx;
        rx_sync <= rx_meta;
        if (clear_name) begin name_length <= 0; name_text <= 0; end
        if (reset) begin
            busy <= 0; count <= 0; bit_count <= 0; data <= 0;
            p1_up <= 0; p1_down <= 0; p2_up <= 0; p2_down <= 0;
            restart <= 0; name_valid <= 0; name_length <= 0; name_text <= 0; save_entry <= 0;
            name_required_error <= 0; error_timer <= 0;
        end else begin
            restart <= 0;
            save_entry <= 0;
            if (name_required_error) begin
                if (error_timer >= ERROR_DURATION - 1) begin
                    error_timer <= 0;
                    name_required_error <= 0;
                end else error_timer <= error_timer + 1'b1;
            end
            if (!busy) begin
                if (!rx_sync) begin busy <= 1; count <= CLKS_PER_BIT + CLKS_PER_BIT/2; bit_count <= 0; end
            end else if (count != 0) count <= count - 1'b1;
            else if (bit_count < 8) begin
                data[bit_count] <= rx_sync;
                bit_count <= bit_count + 1'b1;
                count <= CLKS_PER_BIT - 1;
            end else begin
                busy <= 0;
                if (rx_sync) begin
                    if (leaderboard_mode) begin
                        if (data == 8'h0D || data == 8'h0A) restart <= 1;
                    end else if (game_over) begin
                        case (data)
                            8'h0D, 8'h0A: begin
                                if (name_length == 0) begin
                                    name_required_error <= 1;
                                    error_timer <= 0;
                                end else begin name_valid <= 1; save_entry <= 1; end
                            end
                            8'h08, 8'h7F: if (name_length != 0) begin name_length <= name_length-1'b1; name_text[(name_length-1)*8 +: 8] <= 0; end
                            default: if (data >= 8'h20 && data <= 8'h7E && name_length < 8) begin name_text[name_length*8 +: 8] <= data; name_length <= name_length+1'b1; end
                        endcase
                    end else begin
                        case (data)
                            "w","W": begin p1_up<=1; p1_down<=0; end
                            "s","S": begin p1_down<=1; p1_up<=0; end
                            "a","A": begin p2_up<=1; p2_down<=0; end
                            "d","D": begin p2_down<=1; p2_up<=0; end
                            "x","X": begin p1_up<=0; p1_down<=0; p2_up<=0; p2_down<=0; end
                            8'h0D,8'h0A: restart<=1;
                            default: ;
                        endcase
                    end
                end
            end
        end
    end
endmodule

