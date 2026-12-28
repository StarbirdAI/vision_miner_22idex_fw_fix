# Vision Miner 22 IDEX V4 firmware fixes

Fixes for the touchscreen menus, prompts and network setup of the Vision Miner 22 IDEX V4, plus a Starbird startup screen.

- **Based on:** Vision Miner 4.1.8 (RepRapFirmware 3.5.4, PanelDue firmware 3.5.2-v3-5.0)
- **Not an official Vision Miner release.** The original files belong to Vision Miner and Duet3D.
- The first commit holds the original files, so `git diff` against it shows every change.

## Changelog

### 2026-12-28

#### Fixed
- **WiFi names and passwords were limited to 10 characters.** *Connect to new WiFi* now accepts names up to 32 characters and passwords up to 63. The two prompts had no maximum length (`H`) set.
- **HTML codes shown as text.** Removed `<br>`, `<b>`, links and similar codes from the on-screen messages. The touchscreen does not support HTML.
- **Garbled blocks on the touchscreen.** Removed emoji, bullets, arrows and similar symbols from the messages.
- **Buttons cut off.** Shortened the choices to 8 characters or fewer in about 118 prompts. Some had been impossible to tell apart, such as `Right Tool is Hot` and `Right Tool NOT Hot`, now `Hot` and `Not hot`.
- **Network reset screen.** Rewrote the message so the whole warning fits, with `Erase` and `Cancel` buttons.
- **Change Filament could not run Cold Pull.** It called the macro at an old location. This affects filaments printed at 380 °C or hotter, and changes to a filament more than 160 °C cooler.
- **Heating Test.** The "Heater Fault During Soak" message was missing its braces, so the log file name was not inserted.

#### Changed
- **Menu names that were too long or contained arrows** were renamed, and every macro that calls them was updated:

| Before | After |
|---|---|
| Connect to new WiFi network | Connect to new WiFi |
| Enable WiFi - Access Point Mode | Enable WiFi - AP Mode |
| Movement Without Homing | Move Without Homing |
| Rotate holder to a set degree | Rotate holder to angle |
| Rotate Z - Probe to Default 0 Position | Rotate Probe to 0 |
| Temp Sensor Tuning Chamber | Temp Sensor Chamber |
| Tool Height Auto Calibration | Tool Height Auto Cal |
| Bed & Chamber Heaters Test | Bed & Chamber Heaters |
| Live XY Offset Adjustment (folder) | Live XY Offset |
| ← ↑ → ↓ Move T1 Left / Forward / Right / Backward | Move T1 Left / Forward / Right / Backward |
| Rear ↑ Up, Rear ↓ Down | Rear Up, Rear Down |
| ↓_↑ RHS Up, ↑_↓ RHS Down | RHS Up, RHS Down |
| Adjust ↓↑ CCW, Adjust ↑↓ CW | Adjust CCW, Adjust CW |

#### Added
- **Starbird logo on the startup screen**, in `firmware/PanelDueFirmware-starbird.bin`. Only the picture attached to the end of the file changed; the program is identical to the original.

![Startup screen with the Starbird logo](logo/starbird-screen.png)

### Button meanings worth knowing

| Where | Button | Meaning |
|---|---|---|
| Chamber or mesh warning at print start | Abort | Cancel the print |
| Heater fault | Shutdown / Stay on | Turn the printer off / keep it powered |
| After cancelling a print | Keep / Off | Keep the bed and chamber hot / turn the heat off |
| Chamber sensor calibration | NoDetect | Runs with heater fault detection **off** |
| Network mode prompts | Later | Apply at the next restart |

## Testing status

- Every changed file was uploaded to one printer and read back to confirm it matches.
- Checked in use: the network reset screen, joining the office WiFi after a restart, and installing the touchscreen firmware.
- **Not tested:** calibration, heating, filament change, Cold Pull, and pause/resume during a print. Stay with the printer the first time you use each one.

## Known issues

- Some long messages are still cut off, because the touchscreen shows only three lines (165 characters at most). The web page shows the full text.
- The web page uses the same messages, so they no longer have line breaks, bold text or clickable links there.
- `sys/networktest.g` calls a macro named *Enable Ethernet to PC Mode*, which does not exist in 4.1.8. Not fixed.

## Installing

Use these files only on a 22 IDEX V4 running Vision Miner 4.1.8, while the printer is idle. Back up the SD card first.

**Menus and prompts**
1. Copy `macros` and `sys` to the SD card, replacing the existing files. Do not delete the printer's `sys/user` folder: it holds that printer's own settings and calibration.
2. Delete the old names listed in the table above, or they will appear next to the new ones.

**Startup logo**
1. On the touchscreen's **Setup** page, check that the version is `3.5.2-v3-5.0`.
2. Upload `firmware/PanelDueFirmware-starbird.bin` to `0:/firmware`.
3. Send `M997 S4 P"PanelDueFirmware-starbird.bin"` and keep the power on until the screen restarts.
4. To go back to the original, send `M997 S4`.

A Vision Miner update may overwrite these fixes or bring the old menu names back.

> **Do not rename files with the `rr_move` web request without its `deleteexisting` option.** A request like that crashed and restarted the printer (RepRapFirmware 3.5.4). `M471` works.

## Not included

WiFi credentials, event logs, and the calibration and settings of our own printer (`sys/user`, `heightmap.csv`) are left out on purpose. See `.gitignore`.
