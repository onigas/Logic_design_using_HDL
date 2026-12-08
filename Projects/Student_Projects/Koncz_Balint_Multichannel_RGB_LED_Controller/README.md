# Multichannel RGB LED Controller (Nexys A7-100T)

An advanced, FPGA-based 9-channel Pulse Width Modulation (PWM) controller designed for the Digilent Nexys A7-100T development board. This project was developed as part of a Master's degree (MSc) "Logic Design Using Hardware Description Language" course using Verilog HDL and Vivado 2022.

## Features

*   **9-Channel Independent PWM:** Controls the two onboard RGB LEDs (LD16, LD17) and an optional 3rd external RGB LED via the Pmod JA port.
*   **Hardware Gamma Correction:** A switchable 256-byte Look-Up Table (LUT) implementing a $\gamma = 2.2$ curve for biologically accurate, linear perceived brightness.
*   **ROM Color Presets:** 8 predefined 72-bit color palettes (e.g., Cyberpunk, Tricolor, Arctic) instantly loadable into the registers.
*   **Automated FSM Effects:**
    *   *Smooth Fading:* 120° phase-shifted HSV rainbow transitions.
    *   *Brightness Pulsing:* Triangular envelope breathing on active colors.
    *   *Carousel:* Cyclic color rotation across the 3 hardware targets.
*   **Real-time Hex Diagnostic Display:** An 8-digit 7-segment display driver showing the active target, mode, ROM preset, and hexadecimal RGB values.
*   **Safety Integrated:** Hardcoded 50% max duty cycle limit on onboard LEDs to prevent excessive brightness, while preserving full 8-bit (256-step) resolution using a 9-bit comparator base.

## Repository Structure

*   `src/` - Verilog HDL source files
    *   `rgb_controller_top.v` - Top-level FSM and datapath integration
    *   `pwm_core_9ch.v` - Shared timebase and parallel comparators
    *   `gamma_lut_rom.v` - Pipelined Gamma 2.2 correction ROM
    *   `color_preset_rom.v` - 72-bit preset data memory
    *   `btn_debouncer.v` - Synchronizer and 10ms debounce filter
    *   `seven_seg_driver.v` - Multiplexed hexadecimal display driver
*   `constraints/`
    *   `nexys_a7_rgb_extra.xdc` - Full I/O pin mapping for switches, LEDs, Buttons, 7-Seg, and Pmod JA
*   `sim/`
    *   `tb_pwm_core.v` - Functional testbench for the PWM core

## Hardware Setup

1.  **Board:** Digilent Nexys A7-100T (Artix-7 XC7A100TCSG324-1)
2.  **External LED (Optional):** Connect a common-cathode RGB LED to **Pmod JA** (Top row: JA1=Red, JA2=Green, JA3=Blue, JA5=GND). *Note: The JA port features built-in 200Ω series protection resistors.*
3.  **Clock:** 100 MHz global system clock.

## User Interface Guide

### Switches (`SW[15:0]`)
| Switch | Function | Description |
|---|---|---|
| **SW[15]** | Gamma | `0`: Linear Bypass | `1`: Gamma 2.2 LUT Active |
| **SW[14]** | Speed | `0`: Normal | `1`: 4x Fast Mode |
| **SW[13:12]** | Mode | `00`: Manual/ROM | `01`: Fade | `10`: Pulse | `11`: Carousel |
| **SW[11:10]** | Target | `00`: LD16 | `01`: LD17 | `10`: EXT Pmod | `11`: Master (All) |
| **SW[9:8]** | Channel | `00`: Red | `01`: Green | `10`: Blue | `11`: RGB All |
| **SW[7:0]** | PWM Value | 8-bit manual intensity (`00` to `FF`) |
| **SW[2:0]** | ROM Preset| Select preset ID (`0` to `7`) for BTNR loading |

### Push Buttons
*   **BTNC (Center):** Load manual `SW[7:0]` value to the targeted channel.
*   **BTNR (Right):** Load the 72-bit ROM preset defined by `SW[2:0]`.
*   **BTNU / BTND:** Fine-tune target channel intensity (+8 / -8).
*   **BTNL (Left):** Master System Reset.

## Synthesis Results (Vivado 2022.2)

The design is highly optimized, utilizing pipelined multipliers and ROM primitives to ensure timing closure (WNS > 0 ns) at 100 MHz.
*   **Slice LUTs:** ~280 (< 0.5%)
*   **Slice Registers (FFs):** ~200 (< 0.2%)
*   **DSP48E1 Blocks:** 3 (Envelope modulators)
