`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// ADXL362 reader (SPI mode 0)
// - start pulse is latched (a 1-cycle pulse is no longer missed)
// - every SCLK pulse is complete, CSN rises only after SCLK went low
// - one generic 64-bit shift engine for the init write and the burst read
//////////////////////////////////////////////////////////////////////////////////
module adxl362_reader(
    input  wire              clk,
    input  wire              rst,
    input  wire              start,
    output reg signed [15:0] x_raw,
    output reg signed [15:0] y_raw,
    output reg signed [15:0] z_raw,
    output reg               done,
    output reg               error,
    output reg               ACL_CSN,
    output reg               ACL_SCLK,
    output reg               ACL_MOSI,
    input  wire              ACL_MISO
);
    // 100 MHz / 50 -> FSM tick at 2 MHz; one SCLK period = 2 ticks -> SCLK = 1 MHz
    localparam integer DIV = 50;
    reg [5:0] divcnt;
    wire tick = (divcnt == DIV-1);

    localparam [3:0]
        S_BOOT   = 4'd0,
        S_IDLE   = 4'd1,
        S_LOAD   = 4'd2,
        S_LOW    = 4'd3,
        S_HIGH   = 4'd4,
        S_END    = 4'd5,
        S_CS     = 4'd6,
        S_FINISH = 4'd7;

    reg [3:0]  state;
    reg [23:0] bootcnt;
    reg [63:0] tx_shift;
    reg [63:0] rx_shift;
    reg [6:0]  bits_left;
    reg        is_read;
    reg        start_pend;

    always @(posedge clk) begin
        if (rst) begin
            divcnt     <= 0;
            bootcnt    <= 0;
            state      <= S_BOOT;
            ACL_CSN    <= 1'b1;
            ACL_SCLK   <= 1'b0;
            ACL_MOSI   <= 1'b0;
            x_raw      <= 0;
            y_raw      <= 0;
            z_raw      <= 0;
            done       <= 1'b0;
            error      <= 1'b0;
            tx_shift   <= 64'd0;
            rx_shift   <= 64'd0;
            bits_left  <= 7'd0;
            is_read    <= 1'b0;
            start_pend <= 1'b0;
        end else begin
            done <= 1'b0;

            if (tick) divcnt <= 0;
            else      divcnt <= divcnt + 1'b1;

            if (state == S_BOOT) begin
                // ~10 ms wait after reset, then write POWER_CTL (0x2D) = 0x02 (measure mode)
                if (bootcnt == 24'd999999) begin
                    bootcnt   <= 0;
                    tx_shift  <= {8'h0A, 8'h2D, 8'h02, 40'd0};
                    bits_left <= 7'd24;
                    is_read   <= 1'b0;
                    state     <= S_LOAD;
                end else begin
                    bootcnt <= bootcnt + 1'b1;
                end
            end else if (tick) begin
                case (state)
                    S_IDLE: begin
                        ACL_CSN  <= 1'b1;
                        ACL_SCLK <= 1'b0;
                        ACL_MOSI <= 1'b0;
                        if (start_pend) begin
                            start_pend <= 1'b0;
                            // burst read: cmd 0x0B, addr 0x0E (XDATA_L), then 6 data bytes
                            tx_shift  <= {8'h0B, 8'h0E, 48'd0};
                            bits_left <= 7'd64;
                            is_read   <= 1'b1;
                            state     <= S_LOAD;
                        end
                    end

                    S_LOAD: begin
                        ACL_CSN  <= 1'b0;
                        ACL_SCLK <= 1'b0;
                        state    <= S_LOW;
                    end

                    S_LOW: begin
                        ACL_SCLK <= 1'b0;
                        ACL_MOSI <= tx_shift[63];
                        state    <= S_HIGH;
                    end

                    S_HIGH: begin
                        ACL_SCLK  <= 1'b1;                       // rising edge: sample MISO
                        rx_shift  <= {rx_shift[62:0], ACL_MISO};
                        tx_shift  <= {tx_shift[62:0], 1'b0};
                        bits_left <= bits_left - 1'b1;
                        if (bits_left == 7'd1) state <= S_END;
                        else                   state <= S_LOW;
                    end

                    S_END: begin
                        ACL_SCLK <= 1'b0;                        // finish the last clock pulse
                        state    <= S_CS;
                    end

                    S_CS: begin
                        ACL_CSN  <= 1'b1;
                        ACL_MOSI <= 1'b0;
                        if (is_read) state <= S_FINISH;
                        else         state <= S_IDLE;
                    end

                    S_FINISH: begin
                        // rx_shift[47:0] = XL XH YL YH ZL ZH, 12-bit two's complement
                        x_raw <= {{4{rx_shift[35]}}, rx_shift[35:32], rx_shift[47:40]};
                        y_raw <= {{4{rx_shift[19]}}, rx_shift[19:16], rx_shift[31:24]};
                        z_raw <= {{4{rx_shift[3]}},  rx_shift[3:0],   rx_shift[15:8]};
                        done  <= 1'b1;
                        state <= S_IDLE;
                    end

                    default: begin
                        error <= 1'b1;
                        state <= S_BOOT;
                    end
                endcase
            end

            // latch the 1-cycle start pulse (set wins over clear)
            if (start) start_pend <= 1'b1;
        end
    end
endmodule
