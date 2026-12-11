# Dragonkin ROM Development on Windows

The macOS 12 toolchain, including headless run and debug, is in [development-macos.md](development-macos.md).

## Toolchain
- Install Visual Studio 2022 Build Tools with the **Desktop development with C++** workload, MSVC x64/x86 build tools, and a Windows SDK. Use the Visual Studio Installer from [Microsoft](https://visualstudio.microsoft.com/downloads/).
- Install stable CMake from [cmake.org](https://cmake.org/download/) and Ninja from the [official Ninja releases](https://github.com/ninja-build/ninja/releases).
- Install Python 3, Git for Windows, and Rust via [rustup](https://rust-lang.org/tools/install/). Rustup's Windows MSVC setup uses the Visual Studio C++ linker and libraries.
- Install the current Windows release of [MesenCE](https://github.com/nesdev-org/MesenCE/releases) for interactive SNES inspection. Use its standalone Windows ZIP; no commercial game ROM or system BIOS is needed for this project.
- Keep portable tooling and pinned source builds under the repo-local ignored `.tools/` directory. The installer scripts pin WLA-DX 10.6 and TAD v0.4.2 to known revisions.
- Open **Developer PowerShell for VS 2022** after installing Build Tools so `cl.exe` and the Windows SDK are available to CMake and Cargo.

- This checkout already contains portable tools in `.tools/`. From the repository root, activate them with:

```powershell
$toolRoot = Join-Path (Get-Location) '.tools'
$env:WLA_DX = Join-Path $toolRoot 'wla-dx'
$env:TAD = Join-Path $toolRoot 'tad'
$env:PATH = "$toolRoot\cmake\distribution\bin;$toolRoot\ninja;$env:WLA_DX\bin;$env:TAD\bin;$env:PATH"
```

## One-Time Setup
- From the repository root, verify the native tools:

```powershell
python --version
git --version
cmake --version
ninja --version
cl
rustc --version
cargo --version
```

- Add the repo-local portable tools, install Rust into `.tools/`, and install the pinned assemblers:

```powershell
$toolRoot = Join-Path (Get-Location) '.tools'
$env:WLA_DX = Join-Path $toolRoot 'wla-dx'
$env:TAD = Join-Path $toolRoot 'tad'
$env:RUSTUP_HOME = Join-Path $toolRoot 'rustup'
$env:CARGO_HOME = Join-Path $toolRoot 'cargo'
$env:PATH = "$toolRoot\cmake\distribution\bin;$toolRoot\ninja;$env:CARGO_HOME\bin;$env:PATH"
python scripts/ci/install_dragonkin_sdk.py --destination $env:WLA_DX
python scripts/ci/install_tad.py --destination $env:TAD
$env:PATH = "$env:WLA_DX\bin;$env:TAD\bin;$env:PATH"
```

- Download/extract portable CMake, Ninja, and MesenCE from their official release sources into `.tools/cmake`, `.tools/ninja`, and `.tools/mesence`; verify the MesenCE ZIP against the release SHA-256 before extracting. Install Rust with the official `rustup-init.exe`, `-y --profile minimal --default-host x86_64-pc-windows-msvc --default-toolchain stable`, after setting `RUSTUP_HOME` and `CARGO_HOME` as above.
- The installers need network access on first run. They validate the pinned WLA archive checksum and TAD Git commit; later runs reuse the installed tools.
- The WLA and TAD installers add the `.exe` suffix on Windows. Keep the repo version of these scripts so native Windows installations are found by CMake.
- If the tools are installed in another location, set `WLA_DX`, `TAD`, `RUSTUP_HOME`, and `CARGO_HOME` before configuring the build; avoid spaces in custom install paths when troubleshooting tool discovery.

## Configure and Build
- Run from the repository root in Developer PowerShell:

```powershell
cmake -S dragonkin -B dragonkin/build -G Ninja
cmake --build dragonkin/build
```

- CMake generates packed graphics and audio assets, assembles and links the ROM, fixes and checks the SNES header/checksum, then copies the output to `build/dragonkin.sfc`.
- Successful output locations:
  - `dragonkin/build/dragonkin.sfc` — build-local ROM
  - `build/dragonkin.sfc` — emulator/distribution ROM
  - `dragonkin/build/*-expected.png` — expected splash/title stills used by the ROM checker
- Reconfigure after changing CMake inputs or tool locations. For a clean rebuild, remove only `dragonkin/build` and rerun the configure/build commands.

## Run and Inspect in MesenCE
- Launch MesenCE and open `build/dragonkin.sfc` with **File → Open**. Keep the emulator window visible while inspecting; reload the ROM after rebuilding.
- Use the emulator's configured SNES controller mapping. For the current title, any button advances the prompt; gameplay controls will be documented alongside the first playable loop.
- Inspect the ROM from power-on, not only by loading a save state. Check splash/title order, transitions, controller response, frame stability, and audio.
- For the playable loop, record a short walkthrough from a fresh start: scroll the route beyond one screen, enter the marked encounter square, complete battle, verify reward and level-up, enter town, inspect party status, use a potion, change equipment, rest or buy supplies, save, reset, reload, and return to the route.
- From the repository root, run `dragonkin\tools\capture-field.bat` to rebuild and launch MesenCE headlessly. It saves title, field, and directional movement captures in `.output`; `.output\field-movement.log` records the player and camera coordinates checked at each checkpoint. The Lua driver lives in `dragonkin\tools\mesen_field_capture.lua`.
- The capture helper temporarily enables MesenCE Lua file output, restores the original setting afterward, and copies the screenshot from MesenCE's Lua data folder into `.output`.
- The automated directional pass moves right and left, then down and up, reaching the camera edges and returning to the starting position. It stops with an error if the player or camera coordinates differ from expected values.
- Review each capture at native size and enlarged pixels. The directional assertions verify field movement and camera tracking; they do not cover map events, battles, or town interactions.

## Build and Runtime Checks
- The ROM build runs `dragonkin/tools/check_rom.py` to verify its header/checksum and that splash/title frame data matches packed reference images.
- After each gameplay change, rebuild and run the ROM in MesenCE; manually exercise the changed control/state path and inspect the resulting screen.
- Check the build output for assembler, linker, asset-packing, and size errors. A successful link alone does not verify gameplay.
- Verify save persistence by saving in-game, resetting the emulated console, and loading the saved progress. Do not rely on emulator save states as evidence of the game's SRAM save system.
- Keep generated files in `dragonkin/build`; only the final `.sfc` belongs in the repository-level `build` output folder.

## Troubleshooting
- `cl` is not found: reopen Developer PowerShell for VS 2022 and confirm the C++ workload and Windows SDK are installed.
- `wla-65816`, `wla-spc700`, `wlalink`, or `tad-compiler` is not found: set `WLA_DX` and `TAD`, add their `bin` directories to `PATH`, and reconfigure CMake.
- Python reports installer download/build failures: check network access, Git access to GitHub, CMake/Ninja availability, Rustup/MSVC setup, and the printed failing command; do not skip checksum or pinned-commit validation.
- ROM checker fails on a splash/title: inspect the generated expected PNGs and rebuild packed data; do not treat a passing assembler invocation as a passing ROM build.
- Emulator starts to a blank screen: verify the selected file is `build/dragonkin.sfc`, reset from power-on, inspect the ROM header/checksum, and capture the first failing state for diagnosis.

## References
- For this checkout, the direct build output is `dragonkin/build/dragonkin.sfc`; the repository-level `build/dragonkin.sfc` appears only after CMake finishes its copy step. Do not use `C:\Users\aileen\build\dragonkin.sfc`.
- The field packer writes `dragonkin/build/field-preview.png` and field data files during the build.
- Launch the included portable MesenCE from the repository root with `& .tools\mesence\Mesen.exe`, then open `dragonkin/build/dragonkin.sfc`.
- [Microsoft C++ Build Tools](https://learn.microsoft.com/en-us/cpp/overview/acquire-msvc)
- [CMake downloads](https://cmake.org/download/)
- [Ninja releases](https://github.com/ninja-build/ninja/releases)
- [Rust installation](https://rust-lang.org/tools/install/)
- [MesenCE releases](https://github.com/nesdev-org/MesenCE/releases)
