# Dragonkin ROM builds

The Super Nintendo image is one headerless ROM, `build/dragonkin.sfc`. It
shows the Parascene Games logo, the brokentoyz logo, then the title screen.
A short original loop, written as Terrific Audio Driver MML, starts as the Parascene logo fades in.
It does not use a CD image, a no-music disc, or a separate browser build.

Install the pinned assembler once, then build from the repository root:

```sh
python3 scripts/ci/install_dragonkin_sdk.py --destination "$HOME/wla-dx"
python3 scripts/ci/install_tad.py --destination "$HOME/tad"
cmake -S dragonkin -B dragonkin/build -G Ninja
cmake --build dragonkin/build
```

`dragonkin/build/` keeps the objects and the packed screens. The build copies
`dragonkin.sfc` to the repository root `build/` folder. On macOS 12, build,
run, and debug that ROM with the legacy toolchain in
[development-macos.md](development-macos.md). The Windows MesenCE path is
[development-windows.md](development-windows.md).

`.github/workflows/pages.yml` builds this ROM on pushes to `main`, in parallel
with Runner. Runner's discs are compiled again only when Runner's own sources
change. One release carries both downloads, so the latest address stays
stable:

https://github.com/crosshj/parascene-games/releases/latest/download/dragonkin.zip

The zip contains `dragonkin.sfc` only. `dragonkin.zip.sha256` is its checksum,
and `dragonkin-build.json` records the source commit. The browser prototype is
maintained separately in `dragonkin/browser-prototype/`; it is not compiled
into or served as this ROM.
