# FPGA Fighting Game — VGA Graphics & Real-Time Combat

**A real-time fighting game written in Verilog for the DE1-SoC (Cyclone V) FPGA, featuring local two-player combat and a pseudo-random single-player opponent.** The FPGA generates the graphics, executes the game-state machines, resolves collisions and drives the board's physical controls and displays. No CPU-based game engine is required.

**Verilog · Intel Quartus Prime · FPGA · VGA · RTL · Finite-State Machines · Sprite ROMs · Hardware Verification**

![Two-player game demonstration on the FPGA board](media/gameplay.gif)

[**Watch the silent hardware demonstration (MP4)**](media/hardware-demo.mp4) · [**Controls**](#controls) · [**Architecture**](#hardware-architecture) · [**Verification**](#verification)

The June 2025 hardware demonstration shows local two-player combat, from mode selection to the winner screen. Both game modes use a shared combat engine, with a pseudo-random controller supplying Player 2 inputs in single-player mode. Developed as a team EE314 digital design project at Middle East Technical University (METU).

## Verification highlights

| RTL simulations | Full-match simulation | VGA output verification |
|:---:|:---:|:---:|
| **6 / 6 passed** | **Both modes completed** | **613,440 exact RGB comparisons** |

The full-frame test also checks synchronization and blanking over 840,000 raster positions at the top-level VGA outputs. See [Verification](#verification) for the test conditions.

## At a glance

| Hardware / feature | Configuration |
|---|---|
| FPGA | Intel Cyclone V `5CSEMA5F31C6` (DE1-SoC) |
| Board clock / pixel clock | 50 MHz / 25 MHz |
| Video | 640 × 480 active pixels, 800 × 525 total raster, ~59.52 Hz |
| Game modes | Local 2-player and 1-player with LFSR-based opponent |
| Fighter actions | Movement, normal attack, directional attack, block, hit reaction |
| Combat | AABB collision, three hearts and three shields per fighter |
| Debug | Independent hitbox / hurtbox overlays; manual logic stepping |
| Displays | VGA HUD, 00–99 elapsed time, onboard LEDs and seven-segment displays |
| Graphics | Row-major 3-bit RGB sprite ROMs; original fighter and menu artwork |

## Gameplay

The game begins with a graphical mode selector. After confirmation, the countdown displays 3, 2, 1 and START. During a match, two fighters occupy the bottom of the arena, face each other, and attack within the reach of their current animation frame. A fighter wins when the other player's health reaches zero. The end screen retains the final match state and shows the winning player; another button press returns to the menu for a new match.

| Mode selection (hardware) | Winner screen (hardware) |
|:---:|:---:|
| ![Mode menu](media/hardware-menu.jpg) | ![Player 1 wins](media/hardware-winner.jpg) |

Both modes share `image_2player.v`. The only difference is the source of the second player's three control signals. The single-player controller generates bounded pseudo-random movement and attack commands; it is **not a trained AI model** and does not have access to the opponent's internal state.

### Controls

| Input | Function |
|---|---|
| `SW[0]` | Menu selection: 0 = 1P, 1 = 2P (latched when starting) |
| `KEY[3]` / `KEY[2]` | Player 1 left / right |
| `KEY[1]` | Player 1 attack; combine with a direction for a directional attack |
| `GPIO[3]` / `GPIO[4]` | Player 2 left / right in 2P mode |
| `GPIO[5]` | Player 2 attack in 2P mode |
| `SW[1]` | 0 = smooth gameplay; 1 = manual stepping |
| `KEY[0]` | Advance game logic once in manual stepping mode |
| `SW[8]` | Show hurtbox outlines |
| `SW[9]` | Show active attack hitboxes |
| Any of `KEY[3:1]` | Confirm menu or return from the winner screen |

Pushbuttons and external GPIO control inputs are active low. Connect a 3.3 V-compatible active-low controller with common ground to the specified GPIO signals; do not apply 5 V to the FPGA I/O. Use debounced buttons for clean manual steps. The original pin locations are retained in `EE314VGA.qsf`.

## Hardware architecture

```mermaid
flowchart TD
    C[50 MHz board clock] --> DIV[25 MHz divider]
    DIV --> V[VGA raster counters]
    DIV --> M[Menu and match FSM]
    DIV --> R[Random opponent LFSR]
    K[Player 1 buttons] --> G[Shared combat engine]
    P[Player 2 GPIO] --> X{Control selector}
    R --> X
    M --> X
    X --> G
    M --> G
    G --> F[Player state machines and collision geometry]
    F --> H[Hearts / shields / winner]
    F --> S[Sprite address generator]
    V --> S
    S --> ROM[Sprite ROMs]
    ROM --> COMP[Pixel compositor]
    H --> COMP
    M --> COMP
    V --> COMP
    COMP --> VGA[RGB and VGA output]
    H --> LED[LEDs and seven-segment outputs]
```

The top-level `EE314VGA.v` handles mode selection, countdown completion, timing and match lifecycle. All gameplay, menu and rendering logic uses the divided 25 MHz clock. The round reset restores positions, state-machine registers, three hearts and three shields; game logic is enabled only during the active match. This avoids separate implementations of health management and collision rules for the two modes.

### VGA and graphics pipeline

The VGA timing generator maintains horizontal and vertical raster counters. Horizontal timing is 640 active + 16 front porch + 96 sync + 48 back porch = 800 clocks; vertical timing is 480 active + 10 front porch + 2 sync + 33 back porch = 525 lines. Both sync signals are active low. A 25 MHz pixel clock yields 31.25 kHz horizontal scan and about 59.52 frames/s.

For a sprite positioned at `(x0, y0)`, a visible pixel `(x, y)` addresses the row-major ROM as `address = (y - y0) * width + (x - x0)`. Color code `7` is transparent for fighter, menu and HUD layers. The remaining three-bit codes map their individual bits to full-scale red, green and blue outputs. Synchronous ROM reads and registered pixel composition align address validity with the returned data; sync and blanking are correspondingly delayed at the top level. The renderer prioritizes the winner graphic when a round ends, the enabled debug outlines, fighter sprites, HUD and background. The timer is overlaid during gameplay only.

### Original on-screen animation frames

The photographs below show the fighter rendered on a VGA monitor in the EE314 milestone demonstration (report, Figures 4–7, p. 5). Each group illustrates the same pose with the debug outlines disabled and enabled.

| Idle | Normal attack startup |
|:---:|:---:|
| ![Idle with and without hurtbox](media/report/idle-hurtbox.png) | ![Attack startup with and without hurtbox](media/report/attack-startup-hurtbox.png) |

| Directional attack | Normal attack active |
|:---:|:---:|
| ![Directional attack with hitbox and hurtbox](media/report/directional-attack-hitbox.png) | ![Normal attack with hitbox and hurtbox](media/report/normal-attack-hitbox.png) |

[**Complete fighter sprite atlas**](media/sprite-atlas.png) — rendered from the ROM data.

The fighter's width and height depend on the current state. Player 1 is left-anchored and Player 2 is right-anchored so attack-frame width changes extend in the appropriate direction without shifting the rear of the character. Movement is clamped at the screen boundaries, and inward movement accounts for both players' requested advances to avoid passing through each other while idle.

## Combat engine

### Attack timing and finite-state machines

Each fighter has an independent FSM. Movement is permitted in the idle state. Pressing attack selects a normal attack; attack plus a direction selects the directional sequence. Both sequences have three phases: startup, active and recovery. A hit or block can interrupt an attack. Holding the attack input can start another attack once the fighter returns to idle.

![Normal and directional attack timing](media/attack-timing.png)

| Phase | Normal attack | Directional attack | Collision enabled? |
|---|---:|---:|:---:|
| Startup | 83.3 ms / 5 steps | 66.7 ms / 4 steps | No |
| Active | 33.3 ms / 2 steps | 50.0 ms / 3 steps | Yes |
| Recovery | 266.7 ms / 16 steps | 250.0 ms / 15 steps | No |

In smooth mode, movement advances at the configured 250,000-clock interval (10 ms at 25 MHz). The nominal inward speed is 3 pixels per update and outward speed is 2. In manual mode, the same state transitions use the smaller step counts shown above and each detected `KEY[0]` rising control edge advances logic once. VGA refresh continues while the game is paused between steps. The elapsed-time display measures wall-clock match time, including manual-step pauses, and saturates at 99.

### Hitboxes, hurtboxes and damage

A **hurtbox** is the current fighter rectangle; a **hitbox** is the attack region used only in an active attack state. Normal attacks use a 50 × 30 rectangle, while directional attacks use 96 × 102. For Player 1 the hitbox is anchored at the lower right of the attacking sprite; for Player 2 it is anchored at the lower left. Debug switches expose these regions on VGA without changing combat decisions.

For axis-aligned rectangles `A` and `B`, contact is detected when:

```text
A.x < B.x + B.w    and    B.x < A.x + A.w
A.y < B.y + B.h    and    B.y < A.y + A.h
```

All four inequalities must hold. Simply touching an edge does not count as a hit. This check is evaluated from fighter geometry independently of the current raster pixel. A contact latch per attacker prevents an active attack from consuming multiple hearts or shields. If a simultaneous final hit removes both players' last hearts, the existing winner graphics use Player 1 priority, yielding one deterministic winner.

![Hit, miss and shield consumption illustrated with actual sprite assets](media/collision-geometry.png)

*Geometric illustration of the current combat rules; the original on-screen debug photographs are shown above.*

| Outcome | Condition | Result |
|---|---|---|
| Miss | No overlap, or inactive attack phase | No damage |
| Hit | Active hitbox overlaps hurtbox; no valid guard | Defender loses one heart, enters hit state |
| Block | Defender idle, holding away, shield available | Defender loses one shield, enters block state |
| Repeated contact | Attacker has already registered contact during this active phase | No additional damage |
| Round end | Either fighter has no hearts remaining | Freeze combat, show winner, capture elapsed time |

The HUD uses the existing heart and shield ROM assets, not a software overlay. The outer groups of three red LEDs mirror player health during gameplay; all LEDs blink after a win. The seven-segment displays show FIGHT during gameplay and `P1-` or `P2-` with the final two-digit time after the round.

## Single-player opponent

`random_opponent.v` implements a 16-bit Fibonacci LFSR. The feedback uses bits 15, 13, 12 and 10; the nonzero seed is `16'hACE1`. Every 5,000,000 pixel-clock cycles (200 ms), the controller advances its state and maps three low bits to a control command. The controller produces a single coherent direction or no movement, optionally combined with attack. The seed resets on a new match so tests are reproducible. In manual mode the opponent advances its action sequence on a step event, with the selected command applied to subsequent logic through the same input synchronizers as the human controls.

| LFSR bits `[2:0]` | Command |
|---|---|
| 0, 1, 2 | Move left (toward Player 1) |
| 3 | Move right |
| 4 | Attack |
| 5 | Direction + attack (left) |
| 6 | Direction + attack (right) |
| 7 | Idle |

This produces a lightweight autonomous opponent using a shift register and combinational decoding, without duplicating any sprite rendering or fight logic. It is intentionally pseudo-random rather than a strategic opponent.

## Build and run

![DE1-SoC board in the original demonstration](media/hardware-board.jpg)

**Requirements:** Quartus Prime Lite with Cyclone V support, DE1-SoC, a VGA monitor and USB-Blaster. Use the root of the repository as the project working directory because the ROM initialization paths are relative.

1. Open `EE314VGA.qpf` in Quartus Prime.
2. Confirm target `5CSEMA5F31C6` and top-level `EE314VGA`.
3. Run **Processing → Start Compilation**. Check Fitter and TimeQuest, including the generated 25 MHz pixel clock in `report_clocks`.
4. Open Programmer, select USB-Blaster, add the newly generated `EE314VGA.sof`, enable Program/Configure and start programming.
5. Test the mode selector, countdown, gameplay, debug overlays, winner and rematch; repeat for both mode settings.

For command-line compilation from the project directory (with Quartus on PATH):

```bash
quartus_sh --flow compile EE314VGA
```

Program the bitstream generated from the current source revision.

## Verification

Six self-checking RTL testbenches and two independent Python checks cover the combat engine, both game modes, random controller, ROM assets and VGA output. **All six RTL testbenches pass with Icarus Verilog 12.0.** Tests use manual steps or reduced timer parameters while preserving the hardware defaults.

**Hardware demonstration and RTL verification.** The two-player game was implemented and demonstrated on the DE1-SoC FPGA in June 2025, including VGA graphics, physical controls, combat, health management and the winner screen. The current shared combat engine is verified through self-checking RTL simulation in both local multiplayer and pseudo-random opponent modes.

| Test | Coverage |
|---|---|
| `tests/tb_combat.sv` | Movement, manual stepping, both attack types, hit/miss, one-hit rule, shield depletion, winner, debug pixels and reset |
| `tests/tb_top.sv` | Both menu selections, GPIO routing, random controller routing, timer saturation, winner and rematch |
| `tests/tb_rounds.sv` | Complete human-controlled and pseudo-random-opponent matches through KEY/GPIO and LFSR inputs, winner and round reset (no forced state) |
| `tests/tb_random.sv` | Full 65,535-state LFSR cycle, all commands, pause and reset |
| `tests/tb_vga.sv` | One full 800 × 525 raster, counter rollover, sync widths and blanking |
| `tests/tb_video_output.sv` | Two full top-level frames: menu and idle gameplay, sync/blanking, defined RGB and exact ROM/background comparisons |
| `tests/verify_assets.py` | ROM lengths, pixel value ranges, dimensions, Quartus source paths |
| `tests/reference_checks.py` | Independent geometry, damage, pseudo-random sequence and VGA calculations |

**RTL simulation results (Icarus Verilog 12.0)**

| Test | Result |
|---|---|
| Top-level Verilog-2005 compilation | Pass |
| Combat and debug pixels | Pass |
| Random controller, full LFSR period | Pass |
| Top-level routing and timer | Pass |
| Complete two-player match | Pass; 55 attack steps after approach |
| Complete single-player match | Pass; 242 manual steps, 89 random attack commands, final health 1–0 |
| VGA timing | Pass; all 420,000 raster positions |
| Top-level RGB, menu | Pass; 307,200 exact visible-pixel comparisons |
| Top-level RGB, gameplay | Pass; 306,240 exact visible-pixel comparisons; 960 timer-region pixels checked for valid colors |

The full-match tests use accelerated menu timing and manual stepping, with actual control inputs and no forced health or winner state. See the [simulation log](docs/rtl-simulation.txt) for the recorded results.

**Independent check results**

| Check | Result |
|---|---:|
| ROM assets | 30 files, 32 initializers; all lengths and pixel values match |
| Geometry vs. explicit pixel intersections | 1,000 randomized comparisons + 3 edge cases passed |
| Damage and guard rules | 96 combinations passed |
| LFSR mathematical period | 65,535 unique nonzero states |
| Raster arithmetic | 420,000 positions; 307,200 visible |

Run the asset and reference checks with Python 3. For actual RTL execution, install Icarus Verilog (`iverilog` and `vvp`) and run the third command. A GitHub Actions workflow runs all three commands on an Ubuntu runner.

```bash
python tests/verify_assets.py
python tests/reference_checks.py
python tests/run_hdl.py
```

The top-level video test checks two stable frames at the delayed RGB output coordinates. It compares all menu pixels and all gameplay pixels outside the dynamic timer region against the sprite and HUD ROMs or the expected background. Every visible RGB value must be defined, and HSYNC, VSYNC and blanking must match the corresponding delayed raster coordinate.

### Hardware build record

The June 26, 2025 Quartus 23.1std.1 build reports for the two-player hardware demonstration record successful Analysis & Synthesis and Fitter stages, with the following resource utilization.

| Resource | Original build | Utilization |
|---|---:|---:|
| ALMs | 8,704 / 32,070 | 27% |
| Registers | 708 | — |
| Pins | 132 / 457 | 29% |
| DSP blocks | 16 / 87 | 18% |
| Block memory bits | 0 / 4,065,280 | 0% |

The June 2025 build recorded +12.474 ns setup slack on the 50 MHz `CLOCK_50` clock at the slow 85 °C corner. See the [build summaries](docs/).

## Design development

The EE314 milestone report documented the initial fighter FSM and VGA/ROM datapath. The diagrams below capture that stage of the project; the shared-engine architecture diagram above describes the current RTL.

| Milestone state diagram (Fig. 1) | Milestone block diagram (Fig. 2) |
|:---:|:---:|
| ![Original detailed fighter state diagram](media/report/fsm-milestone.png) | ![Original VGA datapath block diagram](media/report/block-diagram-milestone.png) |

The project draws inspiration from [FOOTSIES](https://hifight.github.io/footsies/). The original EE314 report also references the [DE1-SoC VGA driver notes](https://vanhunteradams.com/DE1/VGA_Driver/Driver.html).

## Repository structure

```text
EE314VGA.qpf / .qsf / .sdc       Quartus project, pin map and clock constraints
EE314VGA.v                      Top-level controller and output routing
image_2player.v                 Shared combat and sprite rendering engine
random_opponent.v               LFSR-based Player 2 controller
menu_system.v                   Mode selector and countdown FSM
vga_timing.v                    VGA timing generator
clk_25MHz_generator.v           Clock divider
image_memory*.v                 Fighter, HUD and menu ROM modules
display_number.v / font_rom.v   On-screen timer
seven_segment_decoder.v         Board digit patterns
ss_images/                     Fighter sprite ROMs
ss_pngs/                       Original artwork source PNGs
hearts_and_shields/             HUD artwork and ROM data
menu_sprites/                   Menu and countdown ROMs
game_over_sprites/              Winner artwork and ROM data
media/                         Hardware footage and asset illustrations
tests/                         RTL testbenches and independent checks
tools/                         ROM conversion and documentation rendering
docs/                          Original Quartus build summaries
```

The optional artwork converter writes one hexadecimal value per pixel in row-major order. Alpha below 128 is mapped to transparent code 7; opaque white also maps to that reserved code, so use non-white colors for visible sprite pixels. All ROMs needed by the RTL are already included. To regenerate the documentation illustrations, install Pillow and run `python tools/render_assets.py` from the repository root.
