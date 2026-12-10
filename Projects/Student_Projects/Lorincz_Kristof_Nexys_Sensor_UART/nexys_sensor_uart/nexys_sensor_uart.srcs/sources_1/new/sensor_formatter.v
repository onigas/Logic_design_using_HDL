`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Formats: "T=+25.3C X=+0.012g Y=-0.003g Z=+1.001g\r\n"  (40 characters)
// Proper valid/busy handshake with uart_tx: after a byte is issued we wait one
// cycle so that busy has risen before the next byte is considered.
//////////////////////////////////////////////////////////////////////////////////
module sensor_formatter(
    input  wire              clk,
    input  wire              rst,
    input  wire              start,
    input  wire signed [15:0] temp_raw,
    input  wire signed [15:0] x_raw,
    input  wire signed [15:0] y_raw,
    input  wire signed [15:0] z_raw,
    output reg  [7:0]        data,
    output reg               valid,
    input  wire              busy,
    output reg               done
);
    reg [7:0] msg [0:39];
    reg [5:0] idx;
    reg [1:0] st;
    localparam [1:0] F_IDLE = 2'd0, F_SEND = 2'd1, F_NEXT = 2'd2;

    integer t10, xmg, ymg, zmg, a;

    task putg;
        input integer v;
        input integer p;
        begin
            a = (v < 0) ? -v : v;
            msg[p]   = (v < 0) ? "-" : "+";
            msg[p+1] = "0" + (a/1000)%10;
            msg[p+2] = ".";
            msg[p+3] = "0" + (a/100)%10;
            msg[p+4] = "0" + (a/10)%10;
            msg[p+5] = "0" + a%10;
        end
    endtask

    always @(posedge clk) begin
        if (rst) begin
            valid <= 1'b0;
            done  <= 1'b0;
            st    <= F_IDLE;
            idx   <= 6'd0;
            data  <= 8'd0;
        end else begin
            valid <= 1'b0;
            done  <= 1'b0;
            case (st)
                F_IDLE: if (start) begin
                    // ADT7420 13-bit mode: raw16 / 128 = degC  -> tenths of degC
                    t10 = ($signed(temp_raw) * 10) / 128;
                    // ADXL362 +/-2g: 1 mg/LSB
                    xmg = $signed(x_raw);
                    ymg = $signed(y_raw);
                    zmg = $signed(z_raw);

                    a = (t10 < 0) ? -t10 : t10;
                    msg[0]="T"; msg[1]="="; msg[2]=(t10<0)?"-":"+";
                    msg[3]="0"+(a/100)%10; msg[4]="0"+(a/10)%10; msg[5]="."; msg[6]="0"+a%10;
                    msg[7]="C"; msg[8]=" ";
                    msg[9]="X"; msg[10]="="; putg(xmg,11); msg[17]="g"; msg[18]=" ";
                    msg[19]="Y"; msg[20]="="; putg(ymg,21); msg[27]="g"; msg[28]=" ";
                    msg[29]="Z"; msg[30]="="; putg(zmg,31); msg[37]="g";
                    msg[38]=8'h0D; msg[39]=8'h0A;
                    idx <= 6'd0;
                    st  <= F_SEND;
                end

                F_SEND: if (!busy) begin
                    data  <= msg[idx];
                    valid <= 1'b1;
                    st    <= F_NEXT;
                end

                F_NEXT: begin               // valid is visible to uart_tx in this cycle
                    if (idx == 6'd39) begin
                        done <= 1'b1;
                        st   <= F_IDLE;
                    end else begin
                        idx <= idx + 1'b1;
                        st  <= F_SEND;      // busy is already 1 when F_SEND is evaluated
                    end
                end

                default: st <= F_IDLE;
            endcase
        end
    end
endmodule
