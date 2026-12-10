
`timescale 1ns / 1ps

// ADT7420 I2C reader
// 100 MHz system clock
// ADT7420 address: 0x4B
// Temperature register: 0x00
// Open-drain SDA control

module adt7420_reader (
    input  wire              clk,
    input  wire              rst,
    input  wire              start,

    output reg signed [15:0] temp_raw,
    output reg               done,
    output reg               error,

    output reg               TMP_SCL,
    inout  wire              TMP_SDA
);

    localparam integer CLK_DIV = 250;

    localparam [7:0] ADT_WRITE = 8'h96;
    localparam [7:0] ADT_READ  = 8'h97;
    localparam [7:0] TEMP_REG  = 8'h00;

    reg [7:0] div_cnt;
    wire i2c_tick = (div_cnt == CLK_DIV - 1);

    reg  sda_drive_low;
    wire sda_in;

    assign TMP_SDA = sda_drive_low ? 1'b0 : 1'bz;
    assign sda_in  = TMP_SDA;

    localparam [5:0]
        ST_IDLE          = 6'd0,
        ST_START_A       = 6'd1,
        ST_START_B       = 6'd2,
        ST_START_C       = 6'd3,
        ST_WRITE_LOW     = 6'd4,
        ST_WRITE_HIGH    = 6'd5,
        ST_WRITE_END     = 6'd6,
        ST_ACK_LOW       = 6'd7,
        ST_ACK_HIGH      = 6'd8,
        ST_ACK_SAMPLE    = 6'd9,
        ST_RESTART_A     = 6'd10,
        ST_RESTART_B     = 6'd11,
        ST_RESTART_C     = 6'd12,
        ST_RESTART_D     = 6'd13,
        ST_READ_LOW      = 6'd14,
        ST_READ_HIGH     = 6'd15,
        ST_READ_SAMPLE   = 6'd16,
        ST_MASTER_ACK_L  = 6'd17,
        ST_MASTER_ACK_H  = 6'd18,
        ST_MASTER_ACK_E  = 6'd19,
        ST_MASTER_NACK_L = 6'd20,
        ST_MASTER_NACK_H = 6'd21,
        ST_MASTER_NACK_E = 6'd22,
        ST_STOP_A        = 6'd23,
        ST_STOP_B        = 6'd24,
        ST_STOP_C        = 6'd25,
        ST_DONE          = 6'd26;

    reg [5:0] state;
    reg [7:0] shift_reg;
    reg [7:0] temp_msb;
    reg [7:0] temp_lsb;
    reg [2:0] bit_count;
    reg [1:0] ack_phase;
    reg       reading_lsb;

    always @(posedge clk) begin
        if (rst)
            div_cnt <= 8'd0;
        else if (i2c_tick)
            div_cnt <= 8'd0;
        else
            div_cnt <= div_cnt + 1'b1;
    end

    always @(posedge clk) begin
        if (rst) begin
            state         <= ST_IDLE;
            TMP_SCL       <= 1'b1;
            sda_drive_low <= 1'b0;
            temp_raw      <= 16'sd0;
            temp_msb      <= 8'd0;
            temp_lsb      <= 8'd0;
            shift_reg     <= 8'd0;
            bit_count     <= 3'd0;
            ack_phase     <= 2'd0;
            reading_lsb   <= 1'b0;
            done          <= 1'b0;
            error         <= 1'b0;
        end else begin
            done <= 1'b0;

            // Accept start independently of I2C tick.
            if ((state == ST_IDLE) && start) begin
                error         <= 1'b0;
                TMP_SCL       <= 1'b1;
                sda_drive_low <= 1'b0;
                state         <= ST_START_A;
            end else if (i2c_tick) begin

                case (state)

                    ST_IDLE: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b0;
                    end

                    // START condition
                    ST_START_A: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b0;
                        state         <= ST_START_B;
                    end

                    ST_START_B: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b1;
                        state         <= ST_START_C;
                    end

                    ST_START_C: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b1;
                        shift_reg     <= ADT_WRITE;
                        bit_count     <= 3'd7;
                        ack_phase     <= 2'd0;
                        state         <= ST_WRITE_LOW;
                    end

                    // Transmit byte, MSB first
                    ST_WRITE_LOW: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= ~shift_reg[bit_count];
                        state         <= ST_WRITE_HIGH;
                    end

                    ST_WRITE_HIGH: begin
                        TMP_SCL <= 1'b1;
                        state   <= ST_WRITE_END;
                    end

                    ST_WRITE_END: begin
                        TMP_SCL <= 1'b0;

                        if (bit_count == 3'd0) begin
                            sda_drive_low <= 1'b0;
                            state         <= ST_ACK_LOW;
                        end else begin
                            bit_count <= bit_count - 1'b1;
                            state     <= ST_WRITE_LOW;
                        end
                    end

                    // Slave ACK
                    ST_ACK_LOW: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b0;
                        state         <= ST_ACK_HIGH;
                    end

                    ST_ACK_HIGH: begin
                        TMP_SCL <= 1'b1;
                        state   <= ST_ACK_SAMPLE;
                    end

                    ST_ACK_SAMPLE: begin
                        TMP_SCL <= 1'b0;

                        if (sda_in != 1'b0) begin
                            error <= 1'b1;
                            state <= ST_STOP_A;
                        end else begin

                            case (ack_phase)

                                // ACK after write address
                                2'd0: begin
                                    shift_reg <= TEMP_REG;
                                    bit_count <= 3'd7;
                                    ack_phase <= 2'd1;
                                    state     <= ST_WRITE_LOW;
                                end

                                // ACK after register address
                                2'd1: begin
                                    state <= ST_RESTART_A;
                                end

                                // ACK after read address
                                2'd2: begin
                                    shift_reg   <= 8'd0;
                                    bit_count   <= 3'd7;
                                    reading_lsb <= 1'b0;
                                    state       <= ST_READ_LOW;
                                end

                                default: begin
                                    error <= 1'b1;
                                    state <= ST_STOP_A;
                                end

                            endcase
                        end
                    end

                    // Repeated START
                    ST_RESTART_A: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b0;
                        state         <= ST_RESTART_B;
                    end

                    ST_RESTART_B: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b0;
                        state         <= ST_RESTART_C;
                    end

                    ST_RESTART_C: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b1;
                        state         <= ST_RESTART_D;
                    end

                    ST_RESTART_D: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b1;
                        shift_reg     <= ADT_READ;
                        bit_count     <= 3'd7;
                        ack_phase     <= 2'd2;
                        state         <= ST_WRITE_LOW;
                    end

                    // Read byte, MSB first
                    ST_READ_LOW: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b0;
                        state         <= ST_READ_HIGH;
                    end

                    ST_READ_HIGH: begin
                        TMP_SCL <= 1'b1;
                        state   <= ST_READ_SAMPLE;
                    end

                    ST_READ_SAMPLE: begin
                        TMP_SCL <= 1'b0;

                        if (bit_count == 3'd0) begin

                            if (!reading_lsb) begin
                                temp_msb <= {shift_reg[7:1], sda_in};
                                reading_lsb <= 1'b1;
                                state <= ST_MASTER_ACK_L;
                            end else begin
                                temp_lsb <= {shift_reg[7:1], sda_in};
                                state <= ST_MASTER_NACK_L;
                            end

                        end else begin
                            shift_reg[bit_count] <= sda_in;
                            bit_count <= bit_count - 1'b1;
                            state <= ST_READ_LOW;
                        end
                    end

                    // Master ACK after first byte
                    ST_MASTER_ACK_L: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b1;
                        state         <= ST_MASTER_ACK_H;
                    end

                    ST_MASTER_ACK_H: begin
                        TMP_SCL <= 1'b1;
                        state   <= ST_MASTER_ACK_E;
                    end

                    ST_MASTER_ACK_E: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b0;
                        shift_reg     <= 8'd0;
                        bit_count     <= 3'd7;
                        state         <= ST_READ_LOW;
                    end

                    // Master NACK after second byte
                    ST_MASTER_NACK_L: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b0;
                        state         <= ST_MASTER_NACK_H;
                    end

                    ST_MASTER_NACK_H: begin
                        TMP_SCL <= 1'b1;
                        state   <= ST_MASTER_NACK_E;
                    end

                    ST_MASTER_NACK_E: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b0;
                        state         <= ST_STOP_A;
                    end

                    // STOP condition
                    ST_STOP_A: begin
                        TMP_SCL       <= 1'b0;
                        sda_drive_low <= 1'b1;
                        state         <= ST_STOP_B;
                    end

                    ST_STOP_B: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b1;
                        state         <= ST_STOP_C;
                    end

                    ST_STOP_C: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b0;
                        temp_raw      <= {temp_msb, temp_lsb};
                        state         <= ST_DONE;
                    end

                    ST_DONE: begin
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end

                    default: begin
                        TMP_SCL       <= 1'b1;
                        sda_drive_low <= 1'b0;
                        error         <= 1'b1;
                        state         <= ST_IDLE;
                    end

                endcase
            end
        end
    end

endmodule
