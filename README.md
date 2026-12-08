# FPGA Minecraft Skin Generator
<img width="1400" height="793" alt="demo" src="https://github.com/user-attachments/assets/235cd25c-f777-4df3-82d7-f6151a9db9fa" />

A Minecraft skin editor built entirely in Verilog on the **DE1-SoC FPGA**. Paint all 36 faces of a 64×64 Minecraft skin in 512 colours with a PS/2 mouse, on a 160×120 VGA display, with a live preview of the character that updates after every edit. No soft processor and no software: every part of it, from reading the mouse to drawing the pixels, is digital hardware.

Final project for **ECE241 Digital Systems** at the University of Toronto (Fall 2026), built by a team of two.

<!-- Add a photo or GIF of the project running here, for example:
![The skin generator running on the DE1-SoC](docs/images/demo.jpg) -->

## Features

- **Full 64×64 skin:** head, torso, both arms and both legs, each with all six faces (6 parts × 6 faces = 36 faces), stored in Minecraft's standard skin layout
- **PS/2 mouse input** with an on-screen cursor drawn by the hardware
- **Click to select** a body part on the character, then a face from the face grid (hovered and selected cells are highlighted)
- **Tools:** brush, eraser and bucket fill
- **9-bit colour (RRRGGGBBB, 512 colours)** set on switches `SW[8:0]` and saved with the palette button
- **×4 zoomed edit box** for the selected face
- **Live 2× body preview** that redraws the front of the character after every edit
- **`KEY[0]` reset** clears the whole skin to white

## How it works

```
PS/2 mouse ─► ps2_top ─► cx, cy, left ─┬─► part_select ─┐
                                        ├─► face_select ─┤
                    SW[8:0] ───────────►├─► tool_select ─┤
                                        └─► draw_ctrl ───┴─► skin_editor ─► vga_adapter ─► VGA monitor
                                                              (Skin RAM)     (+ cursor overlay)
```

1. **Mouse input (`ps2_top`).** FSMs start the mouse (send `0xF4`, wait for the `0xFA` acknowledge, retry on timeout), collect its 3-byte movement packets, and turn them into a cursor position with two's-complement arithmetic and wraparound at the screen edges.
2. **Selection (`part_select`, `face_select`, `tool_select`).** Each module checks the cursor against on-screen hitboxes and stores the choice on a click (edge-detected, so one press counts once).
3. **Drawing (`draw_ctrl`).** An FSM turns a click inside the zoomed edit box into a skin-pixel coordinate and a write pulse. For the bucket it sweeps the whole face with the write held high.
4. **Skin memory and rendering (`skin_editor`).** The skin lives in a 64×64×9-bit dual-port RAM. A `region()` lookup maps each (part, face) to where that face is stored in the skin. A scheduler FSM keeps copying skin pixels to the screen: the edit box, the face-grid outlines and the body preview, through a 2-clock pipeline that matches the RAM's read delay.
5. **Display (`vga_adapter`).** The pixels go into a 160×120 video memory, which the VGA controller scans out to the monitor. The cursor is overlaid as the pixels leave memory, delayed 2 clocks to match the video memory's read delay.

Editable block diagrams (open them in [draw.io](https://app.diagrams.net)) are in [`docs/block_diagrams/`](docs/block_diagrams).

## Repository layout

```
rtl/                    Verilog source
  Top.v                 top-level module: connects everything to the board
  ps2/                  mouse input: ps2_top, mouse_init, mouse_packet, mouse_position
    course_ip/          PS/2 core provided by the course (altera_up_ps2)
  control/              part_select, face_select, tool_select, draw_ctrl
  editor/               skin_editor, and Skin_Memory.v (the Skin RAM, generated with the Quartus IP Catalog)
  vga/                  VGA adapter, controller (with the cursor overlay), address translator, PLL
                        (vga_top.v is an early standalone VGA test, not used in the final build)
quartus/                Quartus project: Top.qpf, Top.qsf (DE1-SoC pins), the background image and starting skin (.mif)
sim/                    ModelSim testbenches, one folder each (testbench.v + wave.do)
docs/block_diagrams/    draw.io block diagrams
```

## Building and running

**You need:** a DE1-SoC board, Quartus Prime 18.1 Lite, a PS/2 mouse and a VGA monitor.

1. Open `quartus/Top.qpf` in Quartus Prime.
2. Compile (Processing › Start Compilation).
3. Program the board with `quartus/output_files/Top.sof`.
4. Plug the PS/2 mouse and the VGA monitor into the board, then press `KEY[0]` to reset.

**Controls**

| Input | Action |
|---|---|
| Mouse | Move the cursor; left-click to select or paint |
| `SW[8:0]` | Choose a colour (3 bits red, 3 green, 3 blue), then click the palette button to save it |
| `KEY[0]` | Reset: clears the skin to white |
| `HEX5`–`HEX0`, `LEDR` | Debug readout: cursor x and y, the last byte from the mouse, button and ready flags |

## Simulation

Each folder in `sim/` has a `testbench.v` and a `wave.do` for ModelSim. From inside a testbench folder:

```
vlib work
vlog testbench.v <the module's file(s) from rtl/>
vsim work.testbench
do wave.do
run <time>
```

| Testbench | Module(s) under test | Run time |
|---|---|---|
| `part_select_tb` | `rtl/control/part_select.v` | 450 ns |
| `draw_ctrl_tb` | `rtl/control/draw_ctrl.v` | 17 µs (the bucket fill at the end is long) |
| `cursor_tb` | `rtl/vga/vga_controller.v`, `rtl/vga/vga_address_translator.v` | 9000 ns |
| `mouse_tb` | `rtl/ps2/mouse_packet.v`, `rtl/ps2/mouse_position.v` | 1100 ns |

The comments in each testbench list what every test should show in the waveform.

## Team

| Area | Built by |
|---|---|
| Mouse input (`ps2_top`, `mouse_init`, `mouse_packet`, `mouse_position`) | Kian Rafati |
| Cursor overlay in the VGA controller | Kian Rafati |
| Selection modules (`part_select`, `face_select`, `tool_select`) | Kian Rafati |
| Drawing control (`draw_ctrl`) | Kian Rafati |
| Testbenches | Kian Rafati |
| Skin editor and Skin RAM, body preview, background images, VGA display path | [Partner name], co-developed with Kian |

## Credits

- **PS/2 core** (`altera_up_ps2` and its submodules) and **VGA adapter** (`vga_adapter`, `vga_controller`, `vga_address_translator`, `vga_pll`): provided by the ECE241 course at the University of Toronto. The cursor overlay in `vga_controller.v` is our addition.
- **Skin RAM:** a simple dual-port RAM generated with the Quartus IP Catalog.
- **Skin layout:** Minecraft's standard 64×64 skin format. Minecraft is a trademark of Mojang Studios; this is a student project and is not affiliated with Mojang or Microsoft.
