# FPGA Desk Clock with Alarm

This project was created for the **Logic Design Using Hardware Description Language** course.
It implements a desk clock with an alarm on the Digilent Nexys A7-100T FPGA board, written in
Verilog and built with Xilinx Vivado.

The clock shows the month, day, hour, minute and second on the 7-segment display, and the time,
date and alarm can be set with the on-board buttons and switches. When the alarm goes off, the
LEDs flash and a beep plays on the audio output. The current date and time is also sent to a PC
terminal every second over USB-UART (115200 baud).
