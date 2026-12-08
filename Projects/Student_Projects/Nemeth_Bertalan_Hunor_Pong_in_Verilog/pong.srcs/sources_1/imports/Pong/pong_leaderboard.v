module pong_leaderboard #(
    parameter integer DEPTH = 5,
    parameter integer ADDR_W = 3
) (
    input wire clk,
    input wire reset,
    input wire save,
    input wire [63:0] write_name,
    input wire [7:0] write_name_length,
    input wire [3:0] write_points,
    input wire [ADDR_W-1:0] read_addr,
    output reg [63:0] read_name,
    output reg [7:0] read_name_length,
    output reg [3:0] read_points,
    output reg [ADDR_W:0] count
);
    (* ram_style = "block" *) reg [75:0] entries [0:DEPTH-1];
    integer i;
    integer j;
    integer init_idx;
    reg [75:0] temp;

    // FPGA block RAM supports power-up initialization; zero marks an unused slot.
    initial begin
        for (init_idx = 0; init_idx < DEPTH; init_idx = init_idx + 1)
            entries[init_idx] = 76'b0;
    end

    always @(posedge clk) begin
        if (reset) begin
            count <= 0;
            read_name <= 0;
            read_name_length <= 0;
            read_points <= 0;
        end else begin
            if (save) begin
                if (count < DEPTH) begin
                    entries[count] <= {write_points, write_name_length, write_name};
                    count <= count + 1'b1;
                end else if (write_points > entries[DEPTH-1][75:72]) begin
                    entries[DEPTH-1] <= {write_points, write_name_length, write_name};
                end
                // Sort descending by score difference (best score at index 0).
                for (i = DEPTH-1; i > 0; i = i-1) begin
                    if ((i < count && entries[i][75:72] > entries[i-1][75:72]) ||
                        (i == count && count < DEPTH && write_points > entries[i-1][75:72])) begin
                        temp = entries[i-1];
                        entries[i-1] <= (i == count) ? {write_points, write_name_length, write_name} : entries[i];
                        entries[i] <= temp;
                    end
                end
            end
            if (read_addr < count && read_addr < DEPTH) begin
                {read_points, read_name_length, read_name} <= entries[read_addr];
            end else begin
                read_name <= 0;
                read_name_length <= 0;
                read_points <= 0;
            end
        end
    end
endmodule

