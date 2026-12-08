`timescale 1ns / 1ps

module color_preset_rom (
    input  wire [2:0]  preset_addr, // SW[2:0] választja ki (0..7)
    output reg  [71:0] preset_data  // {R1,G1,B1, R2,G2,B2, R3,G3,B3}
);
    // 8 darab elõre definiált 72-bites színpaletta (3 RGB LED x 24 bit)
    always @(*) begin
        case (preset_addr)
            // 0: Alap RGB trió (LD16 = Piros, LD17 = Zöld, EXT = Kék)
            3'd0: preset_data = {8'hFF, 8'h00, 8'h00,  8'h00, 8'hFF, 8'h00,  8'h00, 8'h00, 8'hFF};
            
            // 1: Cyberpunk (Cián, Magenta, Elektromos Lila)
            3'd1: preset_data = {8'h00, 8'hFF, 8'hFF,  8'hFF, 8'h00, 8'h80,  8'h80, 8'h00, 8'hFF};
            
            // 2: Magyar Trikolór (Piros, Fehér, Zöld)
            3'd2: preset_data = {8'hFF, 8'h00, 8'h00,  8'hFF, 8'hFF, 8'hFF,  8'h00, 8'hFF, 8'h00};
            
            // 3: Naplemente / Sunset (Mélypiros, Narancs, Arany-sárga)
            3'd3: preset_data = {8'hFF, 8'h10, 8'h00,  8'hFF, 8'h60, 8'h00,  8'hFF, 8'hD0, 8'h00};
            
            // 4: Óceán / Sarkvidék (Mélykék, Türkiz, Jégfehér)
            3'd4: preset_data = {8'h00, 8'h15, 8'hFF,  8'h00, 8'hFF, 8'hA0,  8'h80, 8'hE0, 8'hFF};
            
            // 5: Erdõ & Természet (Smaragdzöld, Lime, Borostyán)
            3'd5: preset_data = {8'h00, 8'hC0, 8'h20,  8'h80, 8'hFF, 8'h00,  8'hFF, 8'h80, 8'h00};
            
            // 6: Sürgõsségi / Rendõrségi (Piros, Kék, Fehér villanófény)
            3'd6: preset_data = {8'hFF, 8'h00, 8'h00,  8'h00, 8'h00, 8'hFF,  8'hFF, 8'hFF, 8'hFF};
            
            // 7: Meleg Fehér / Stúdió (Lágy pasztell árnyalatok)
            3'd7: preset_data = {8'hFF, 8'hB0, 8'h70,  8'h70, 8'hFF, 8'hB0,  8'hB0, 8'h70, 8'hFF};
            
            default: preset_data = 72'd0;
        endcase
    end
endmodule