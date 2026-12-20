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

Scripts passed with `--script` can combine walking actions (`goto`, `warp`, `pause`, `press`) with scheduled `hold` commands. Scheduled holds add controller buttons to the walking script's input, so a fresh press can be timed relative to `until` during a battle result.

Game integration fixtures use `seed WHEN ADDRESS u8|u16 VALUE` in the script to establish damaged HP, empty inventory, or a starting level. The host writes that value once, immediately before the named video frame runs. It accepts WRAM addresses only and fails if a scheduled seed never runs. For example, `seed until+2 7f0200 u16 14` establishes Kael's HP before opening the item target list. The ROM executes the item, progression, and rest rules; the host only supplies the starting bytes. Readable fixture setup lives in the Node tests and uses the assembly's RAM symbol declarations.

### Diary saves across cold boots

Add `save-sram` to a capture script to export the cartridge's SRAM as `output.srm` in the capture directory after a successful run. Put those bytes in the next capture directory as `input.srm` and add `load-sram` to the next script. The host checks the cartridge memory size and imports the bytes before frame one. The two processes share only the cartridge data. The ROM still checks each diary record's signature, version and checksum.

The Node fixture accepts an SRAM buffer as the fourth argument to `captureRom`. See [the festival tests](../tests/battle/festival.test.mjs) for a write, cold boot and Continue example.

### Walk both festival quests from a new game

From the dragonkin directory, build the normal ROM and run the following commands.

```sh
cmake --build build
python3 tools/festival_walk.py > build/festival-walk.txt
python3 tools/capture.py build/dragonkin.sfc --script build/festival-walk.txt --out build/festival-walk --symbols none
```

The headless host places Kael near each landmark and uses controller inputs
for interactions, warps and fights. The normal route gathers the three parts,
recruits Theron, fights alongside Lyra, meets the elder and Mira, and teaches
the village. It checks the final song flags, party order and bond rewards.
Inspect `build/festival-walk/last.png` for the final screen. The festival tests
cover diary writes and cold boots separately.

For reserve switching, generate the script with
`python3 tools/festival_walk.py --with-bram > build/festival-walk.txt`.
This optional fixture enables Bram in the roster after Mira joins, then
switches him in for Lyra and verifies that Bram receives the bond increase.

See [Field actors and speech](field-actors.md) for sprite and palette ownership
and the emulator tests for adding residents to an overworld map.
