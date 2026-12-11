# Dragonkin captures on macOS

Command reference for the run-and-debug half of the macOS 12 toolchain. Setup, the build, and the day-to-day loop are in [development-macos.md](development-macos.md).

`dragonkin/tools/capture.py` boots `build/dragonkin.sfc` in the snes9x core built by `dragonkin/tools/install_snes_capture.py`. It can stop on a chosen frame or WRAM value, and it writes PNGs, a CPU and memory report, an instruction profile, and an optional trace. The first run compiles snes9x 1.63 into `.tools/snes-capture` with a macOS 12 deployment target. Later runs reuse that build.

Frame numbers count video frames from power-on. They are not the Windows Mesen script's input-poll counts, and they are not the game's own `frame` counter at `$7E0000`.

```
python3 dragonkin/tools/capture.py build/dragonkin.sfc --out .output/cap \
  --frames 800 \
  --shot 300=brokentoyz.png \
  --until 7e0000:u16=50 --shot until=logo.png \
  --watch until:frame=7e0000:u16 \
  --expect until:7e0000:u16=50 \
  --profile
```

On the current ROM that `until` matches at emulator frame 55, during the Parascene logo. Frame 300 is the brokentoyz splash. Frame 700 is the title screen.

`--hold` is `WHEN:COUNT:BUTTONS`. `760:3:start` holds Start for three frames starting at frame 760. Buttons are `a`, `b`, `x`, `y`, `l`, `r`, `start`, `select`, `up`, `down`, `left`, and `right`, joined with `+`.

`--until` and `--shot until+20=later.png` name a point by a WRAM value instead of an emulator frame. Addresses are hexadecimal (`7e0010`). Compared values and dump lengths are decimal, or `0x`-prefixed. `--expect` fails the run when a value does not match.

Useful WRAM from `dragonkin/src/main.asm`: `frame` is `$7E0000` as a word, `phase` is `$7E0002` as a byte, `player_x` / `player_y` are 16.8 fixed-point positions at `$7E0010` / `$7E0013` (fraction byte, then the pixel word), and `camera_x` / `camera_y` are `$7E0016` / `$7E0018` as words.

The output directory receives:

- One PNG per `--shot`, plus `last.png` from the final frame
- `report.json` with the CPU (PC, A, X, Y, S, flags, scanline), watches, per-frame instruction counts, the eight busiest and eight lightest frames, and the profile
- `run.txt`, the script that was executed
- `trace.log` when `--trace START:END` is set

`--dump WHEN:KIND:OFFSET:LEN=FILE` writes raw bytes. `KIND` is `wram`, `vram`, `oam`, `cgram`, or `fill`. `fill` is snes9x's copy of the `$2000`–`$5FFF` registers, so `2100` is INIDISP. Offsets are hexadecimal. CGRAM is little-endian words.

`--profile` counts every CPU instruction and attributes LoROM addresses to WLA labels. The label file is produced automatically when `dragonkin/build/main.o` and `wlalink` are available. The CPU often runs the bank `$00` mirror of code whose labels live in bank `$80`; the report uses the bank `$80` name. The idle loop at `Hold` is most of a normal frame, so the interesting rows are the ones below it. `--trace` logs every instruction in a frame range. One idle frame is already tens of thousands of lines, so keep the range short.

Exit codes: `0` succeeded, `1` a shot, dump, or expect was missed, `2` the `--until` value never appeared, `3` the ROM or the CPU failed. `snes_host: CPU halted` means snes9x stopped on a deadlock.
