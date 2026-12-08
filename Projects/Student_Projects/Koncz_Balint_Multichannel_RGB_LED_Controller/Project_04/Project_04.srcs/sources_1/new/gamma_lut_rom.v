`timescale 1ns / 1ps

module gamma_lut_rom (
    input  wire       clk,      // Szinkron órajel a Timing (WNS) javításához
    input  wire       en_gamma, // SW[15]: 1 = Gamma 2.2 aktív, 0 = Lineáris bypass
    input  wire [7:0] lin_in,   // Lineáris 8 bites bemenet (0..255)
    output reg  [7:0] pwm_out = 8'd0 // Regisztrált 8 bites kimenet
);
    reg [7:0] gamma_rom [0:255];

    initial begin
        gamma_rom[  0]=8'd0;   gamma_rom[  1]=8'd0;   gamma_rom[  2]=8'd0;   gamma_rom[  3]=8'd0;
        gamma_rom[  4]=8'd0;   gamma_rom[  5]=8'd0;   gamma_rom[  6]=8'd0;   gamma_rom[  7]=8'd0;
        gamma_rom[  8]=8'd0;   gamma_rom[  9]=8'd0;   gamma_rom[ 10]=8'd0;   gamma_rom[ 11]=8'd0;
        gamma_rom[ 12]=8'd0;   gamma_rom[ 13]=8'd0;   gamma_rom[ 14]=8'd0;   gamma_rom[ 15]=8'd1;
        gamma_rom[ 16]=8'd1;   gamma_rom[ 17]=8'd1;   gamma_rom[ 18]=8'd1;   gamma_rom[ 19]=8'd1;
        gamma_rom[ 20]=8'd1;   gamma_rom[ 21]=8'd1;   gamma_rom[ 22]=8'd1;   gamma_rom[ 23]=8'd1;
        gamma_rom[ 24]=8'd1;   gamma_rom[ 25]=8'd2;   gamma_rom[ 26]=8'd2;   gamma_rom[ 27]=8'd2;
        gamma_rom[ 28]=8'd2;   gamma_rom[ 29]=8'd2;   gamma_rom[ 30]=8'd2;   gamma_rom[ 31]=8'd2;
        gamma_rom[ 32]=8'd3;   gamma_rom[ 33]=8'd3;   gamma_rom[ 34]=8'd3;   gamma_rom[ 35]=8'd3;
        gamma_rom[ 36]=8'd3;   gamma_rom[ 37]=8'd4;   gamma_rom[ 38]=8'd4;   gamma_rom[ 39]=8'd4;
        gamma_rom[ 40]=8'd4;   gamma_rom[ 41]=8'd5;   gamma_rom[ 42]=8'd5;   gamma_rom[ 43]=8'd5;
        gamma_rom[ 44]=8'd5;   gamma_rom[ 45]=8'd6;   gamma_rom[ 46]=8'd6;   gamma_rom[ 47]=8'd6;
        gamma_rom[ 48]=8'd6;   gamma_rom[ 49]=8'd7;   gamma_rom[ 50]=8'd7;   gamma_rom[ 51]=8'd7;
        gamma_rom[ 52]=8'd8;   gamma_rom[ 53]=8'd8;   gamma_rom[ 54]=8'd8;   gamma_rom[ 55]=8'd9;
        gamma_rom[ 56]=8'd9;   gamma_rom[ 57]=8'd9;   gamma_rom[ 58]=8'd10;  gamma_rom[ 59]=8'd10;
        gamma_rom[ 60]=8'd11;  gamma_rom[ 61]=8'd11;  gamma_rom[ 62]=8'd11;  gamma_rom[ 63]=8'd12;
        gamma_rom[ 64]=8'd12;  gamma_rom[ 65]=8'd13;  gamma_rom[ 66]=8'd13;  gamma_rom[ 67]=8'd13;
        gamma_rom[ 68]=8'd14;  gamma_rom[ 69]=8'd14;  gamma_rom[ 70]=8'd15;  gamma_rom[ 71]=8'd15;
        gamma_rom[ 72]=8'd16;  gamma_rom[ 73]=8'd16;  gamma_rom[ 74]=8'd17;  gamma_rom[ 75]=8'd17;
        gamma_rom[ 76]=8'd18;  gamma_rom[ 77]=8'd18;  gamma_rom[ 78]=8'd19;  gamma_rom[ 79]=8'd20;
        gamma_rom[ 80]=8'd20;  gamma_rom[ 81]=8'd21;  gamma_rom[ 82]=8'd21;  gamma_rom[ 83]=8'd22;
        gamma_rom[ 84]=8'd22;  gamma_rom[ 85]=8'd23;  gamma_rom[ 86]=8'd24;  gamma_rom[ 87]=8'd24;
        gamma_rom[ 88]=8'd25;  gamma_rom[ 89]=8'd25;  gamma_rom[ 90]=8'd26;  gamma_rom[ 91]=8'd27;
        gamma_rom[ 92]=8'd27;  gamma_rom[ 93]=8'd28;  gamma_rom[ 94]=8'd29;  gamma_rom[ 95]=8'd29;
        gamma_rom[ 96]=8'd30;  gamma_rom[ 97]=8'd31;  gamma_rom[ 98]=8'd32;  gamma_rom[ 99]=8'd32;
        gamma_rom[100]=8'd33;  gamma_rom[101]=8'd34;  gamma_rom[102]=8'd34;  gamma_rom[103]=8'd35;
        gamma_rom[104]=8'd36;  gamma_rom[105]=8'd37;  gamma_rom[106]=8'd38;  gamma_rom[107]=8'd38;
        gamma_rom[108]=8'd39;  gamma_rom[109]=8'd40;  gamma_rom[110]=8'd41;  gamma_rom[111]=8'd42;
        gamma_rom[112]=8'd42;  gamma_rom[113]=8'd43;  gamma_rom[114]=8'd44;  gamma_rom[115]=8'd45;
        gamma_rom[116]=8'd46;  gamma_rom[117]=8'd47;  gamma_rom[118]=8'd48;  gamma_rom[119]=8'd49;
        gamma_rom[120]=8'd50;  gamma_rom[121]=8'd51;  gamma_rom[122]=8'd51;  gamma_rom[123]=8'd52;
        gamma_rom[124]=8'd53;  gamma_rom[125]=8'd54;  gamma_rom[126]=8'd55;  gamma_rom[127]=8'd56;
        gamma_rom[128]=8'd57;  gamma_rom[129]=8'd58;  gamma_rom[130]=8'd59;  gamma_rom[131]=8'd60;
        gamma_rom[132]=8'd61;  gamma_rom[133]=8'd63;  gamma_rom[134]=8'd64;  gamma_rom[135]=8'd65;
        gamma_rom[136]=8'd66;  gamma_rom[137]=8'd67;  gamma_rom[138]=8'd68;  gamma_rom[139]=8'd69;
        gamma_rom[140]=8'd70;  gamma_rom[141]=8'd71;  gamma_rom[142]=8'd73;  gamma_rom[143]=8'd74;
        gamma_rom[144]=8'd75;  gamma_rom[145]=8'd76;  gamma_rom[146]=8'd77;  gamma_rom[147]=8'd78;
        gamma_rom[148]=8'd80;  gamma_rom[149]=8'd81;  gamma_rom[150]=8'd82;  gamma_rom[151]=8'd83;
        gamma_rom[152]=8'd85;  gamma_rom[153]=8'd86;  gamma_rom[154]=8'd87;  gamma_rom[155]=8'd88;
        gamma_rom[156]=8'd90;  gamma_rom[157]=8'd91;  gamma_rom[158]=8'd92;  gamma_rom[159]=8'd94;
        gamma_rom[160]=8'd95;  gamma_rom[161]=8'd96;  gamma_rom[162]=8'd98;  gamma_rom[163]=8'd99;
        gamma_rom[164]=8'd100; gamma_rom[165]=8'd102; gamma_rom[166]=8'd103; gamma_rom[167]=8'd105;
        gamma_rom[168]=8'd106; gamma_rom[169]=8'd108; gamma_rom[170]=8'd109; gamma_rom[171]=8'd111;
        gamma_rom[172]=8'd112; gamma_rom[173]=8'd114; gamma_rom[174]=8'd115; gamma_rom[175]=8'd117;
        gamma_rom[176]=8'd118; gamma_rom[177]=8'd120; gamma_rom[178]=8'd121; gamma_rom[179]=8'd123;
        gamma_rom[180]=8'd124; gamma_rom[181]=8'd126; gamma_rom[182]=8'd128; gamma_rom[183]=8'd129;
        gamma_rom[184]=8'd131; gamma_rom[185]=8'd132; gamma_rom[186]=8'd134; gamma_rom[187]=8'd136;
        gamma_rom[188]=8'd137; gamma_rom[189]=8'd139; gamma_rom[190]=8'd141; gamma_rom[191]=8'd142;
        gamma_rom[192]=8'd144; gamma_rom[193]=8'd146; gamma_rom[194]=8'd148; gamma_rom[195]=8'd149;
        gamma_rom[196]=8'd151; gamma_rom[197]=8'd153; gamma_rom[198]=8'd155; gamma_rom[199]=8'd156;
        gamma_rom[200]=8'd158; gamma_rom[201]=8'd160; gamma_rom[202]=8'd162; gamma_rom[203]=8'd164;
        gamma_rom[204]=8'd165; gamma_rom[205]=8'd167; gamma_rom[206]=8'd169; gamma_rom[207]=8'd171;
        gamma_rom[208]=8'd173; gamma_rom[209]=8'd175; gamma_rom[210]=8'd177; gamma_rom[211]=8'd179;
        gamma_rom[212]=8'd181; gamma_rom[213]=8'd182; gamma_rom[214]=8'd184; gamma_rom[215]=8'd186;
        gamma_rom[216]=8'd188; gamma_rom[217]=8'd190; gamma_rom[218]=8'd192; gamma_rom[219]=8'd194;
        gamma_rom[220]=8'd196; gamma_rom[221]=8'd198; gamma_rom[222]=8'd200; gamma_rom[223]=8'd202;
        gamma_rom[224]=8'd204; gamma_rom[225]=8'd207; gamma_rom[226]=8'd209; gamma_rom[227]=8'd211;
        gamma_rom[228]=8'd213; gamma_rom[229]=8'd215; gamma_rom[230]=8'd217; gamma_rom[231]=8'd219;
        gamma_rom[232]=8'd221; gamma_rom[233]=8'd224; gamma_rom[234]=8'd226; gamma_rom[235]=8'd228;
        gamma_rom[236]=8'd230; gamma_rom[237]=8'd232; gamma_rom[238]=8'd235; gamma_rom[239]=8'd237;
        gamma_rom[240]=8'd239; gamma_rom[241]=8'd241; gamma_rom[242]=8'd244; gamma_rom[243]=8'd246;
        gamma_rom[244]=8'd248; gamma_rom[245]=8'd251; gamma_rom[246]=8'd253; gamma_rom[247]=8'd255;
        gamma_rom[248]=8'd255; gamma_rom[249]=8'd255; gamma_rom[250]=8'd255; gamma_rom[251]=8'd255;
        gamma_rom[252]=8'd255; gamma_rom[253]=8'd255; gamma_rom[254]=8'd255; gamma_rom[255]=8'd255;
    end

    always @(posedge clk) begin
        pwm_out <= en_gamma ? gamma_rom[lin_in] : lin_in;
    end
endmodule