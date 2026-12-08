# Pong in Verilog

**Author:** Németh Bertalan Hunor

## Vivado project portability note

The original `pong.xpr` (Vivado 2022.2) contains two file references to the author's Desktop:

- `$PPRDIR/../Desktop/Pong/pong_top.v`
- `$PPRDIR/../Desktop/Pong/pong_video_timing.v`

Both Verilog files are included in [the archived sources](pong.srcs/sources_1/imports/Pong/). When opening the project on another computer, replace the external `pong_top.v` reference with the archived copy and remove the duplicate external `pong_video_timing.v` reference, retaining its existing local reference. No HDL source files have been modified.

## Bitstream

The submitted [pong_top.bit](pong.runs/impl_1/pong_top.bit) is available for direct programming of the compatible FPGA. The bitstream has not been independently tested on hardware.
