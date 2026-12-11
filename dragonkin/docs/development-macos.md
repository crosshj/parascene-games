# Dragonkin on macOS 12

This is the legacy Mac toolchain for the Super Nintendo ROM. It covers assembling the ROM and running it far enough to see a frame, read CPU and WRAM, and profile or trace a stretch of code. The machine this was set up on is macOS 12.5.1 (Monterey), Apple Silicon, with Apple clang 14 and an SDK new enough that an unstamped binary would require a newer OS.

The Windows path, which uses MesenCE, is [development-windows.md](development-windows.md). The two emulators do not share frame numbers. Prebuilt Mesen macOS releases are built on a newer OS and are not part of this toolchain.

The browser prototype in `dragonkin/browser-prototype/` is a separate program. These steps produce and inspect `build/dragonkin.sfc`.

## What is installed

| Piece | Where it lives | Role |
| --- | --- | --- |
| WLA DX 10.6 | `$HOME/wla-dx` | `wla-65816`, `wla-spc700`, `wlalink` |
| Terrific Audio Driver v0.4.2 | `$HOME/tad` | `tad-compiler` for the boot song |
| CMake, Ninja, system clang | on `PATH` | configure and build the ROM |
| snes9x 1.63 capture core | `.tools/snes-capture/` | boot the ROM, screenshot, read memory, profile, trace |

`.tools/` and `.output/` are gitignored. The snes9x sources, the compiled host, and captured PNGs stay on the machine.

WLA and TAD are pinned in `scripts/ci/dragonkin-toolchain.json` and `scripts/ci/install_tad.py`. The capture core is pinned in `dragonkin/tools/install_snes_capture.py` to snes9x 1.63, checksum `84560ce38a734ac8299645883d8e0c0423b7da2430bde5f88276bba1be6d5330`. That installer compiles with `-mmacosx-version-min=12.0` and refuses the binary if `otool` reports a deployment target newer than macOS 12.

## One-time setup

From the repository root, with CMake, Ninja, Python 3, and clang already on `PATH`:

```sh
python3 scripts/ci/install_dragonkin_sdk.py --destination "$HOME/wla-dx"
python3 scripts/ci/install_tad.py --destination "$HOME/tad"
```

Both installers need network access the first time. They check a checksum or a pinned git commit, then reuse the build. CMake finds the binaries under `$HOME/wla-dx/bin` and `$HOME/tad/bin`. Other locations work if `WLA_DX` and `TAD` are set to those prefixes before configuring.

The capture core is not installed here. The first `capture.py` run downloads snes9x, applies a small CPU-loop hook so instructions can be counted, and links `snes_host`. Later runs only recompile files that changed.

## Build

```sh
cmake -S dragonkin -B dragonkin/build -G Ninja
cmake --build dragonkin/build
```

CMake packs the screens and the song, assembles `dragonkin/src/main.asm`, links the ROM, fixes the SNES checksum, and checks the logo, brokentoyz splash, and title against the packed PNGs. Objects stay in `dragonkin/build/`. The ROM you run is `build/dragonkin.sfc`.

Reconfigure after a CMake or tool-path change. To start clean, remove `dragonkin/build` and configure again. Leave the repository `build/` folder for finished ROMs.

## Run and debug

There is no emulator window in this toolchain. A run is a script: boot from power-on, hold buttons, and stop at a video frame or a WRAM value. The command reference, including exit codes and dump kinds, is [captures.md](captures.md).

From the repository root:

```sh
python3 dragonkin/tools/capture.py build/dragonkin.sfc --out .output/cap \
  --frames 800 \
  --shot 300=brokentoyz.png \
  --until 7e0000:u16=50 --shot until=logo.png \
  --watch until:frame=7e0000:u16 \
  --profile
```

On the current ROM, that `--until` matches at emulator frame 55, while the Parascene logo is on screen. Frame 300 is the brokentoyz splash. Frame 700 is the title screen.

Look at the PNG, then `report.json` in the same directory. The report has the CPU (PC, registers, flags, scanline), any watches, how many instructions each frame ran, the eight busiest and eight lightest frames, and, with `--profile`, the instructions that ran most often. `run.txt` is the exact script, so a failing run can be repeated. `last.png` is always the final frame.

A gameplay moment is a WRAM value, not an emulator frame number. The game's own names, from `dragonkin/src/main.asm`:

| Name | Address | Size |
| --- | --- | --- |
| `frame` | `$7E0000` | word |
| `phase` | `$7E0002` | byte |
| `player_x`, `player_y` | `$7E0010`, `$7E0013` | 16.8 fixed point, fraction then pixel word |
| `camera_x`, `camera_y` | `$7E0016`, `$7E0018` | words |

`--expect` turns one of those reads into a failing run when the value is wrong. `--dump` writes WRAM, VRAM, OAM, CGRAM, or the PPU register mirror (`fill`, where `2100` is INIDISP). `--trace START:END` logs every instruction in that frame range. One idle frame is already tens of thousands of lines, because the main loop spends almost all of its time in `Hold`. Keep a trace to a couple of frames.

If `dragonkin/build/main.o` and `wlalink` are present, the capture links a symbol file and the report names PCs from it. WLA labels are in bank `$80`. The CPU often executes the same bytes through the bank `$00` mirror. The report shows the `$80` label either way. `Hold` is most of a normal frame. The rows under it are the code that did the work.

## Day to day

1. Change `dragonkin/src/main.asm` or a packer under `dragonkin/tools/`.
2. `cmake --build dragonkin/build` and read the log for assembler, packer, and checksum errors. A clean link only proves the ROM picture matches the packed stills.
3. Run `capture.py` against `build/dragonkin.sfc` and open the PNG for the screen you changed.
4. When the picture is wrong or the game did not reach the point you named, read `report.json` (PC, phase, watches, lightest frames). Add a short `--trace` or a `--dump` of the memory you suspect, and run the same `run.txt` again.

`--symbols auto` uses the `main.o` from the last successful build. Rebuild before capturing if you want labels for the ROM you just linked.

## Troubleshooting

- `wla-65816` or `tad-compiler` is missing: rerun the two installers above, or set `WLA_DX` and `TAD`, then reconfigure CMake.
- The capture core fails its deployment-target check: it was linked for a macOS newer than 12. Delete `.tools/snes-capture` and run `capture.py` again so it rebuilds with `-mmacosx-version-min=12.0`.
- The first capture cannot download snes9x: it needs network access once. The tarball is cached at `.tools/snes-capture/snes9x-1.63.tar.gz` after a good checksum.
- `symbols unavailable`: install WLA so `wlalink` exists, and build the ROM so `dragonkin/build/main.o` exists. The capture still runs. PCs in the report are raw addresses.
- Exit code 2: the `--until` value never appeared before `--frames`. Raise the frame cap or watch the address one instruction stream actually writes.
- Exit code 3, or `CPU halted`: snes9x stopped on a deadlock. The report's last sample is the place to start.
- A splash or title check fails during the ROM build: compare `dragonkin/build/*-expected.png` with the packed source art. A successful assemble is not a successful picture check.
