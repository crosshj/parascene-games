#!/usr/bin/env python3
"""Run a Dragonkin ROM to chosen frames and save screenshots, watches, and a profile.

The emulator is snes9x, compiled for this Mac on first use. Frame numbers count
presented video frames from power-on. A point in the game can also be named with
--until, which waits until a WRAM value matches.

  python3 dragonkin/tools/capture.py build/dragonkin.sfc --out .output/cap \\
    --frames 800 --shot 140=logo.png --until 7e0000:u16=50 --shot until=at-50.png \\
    --watch until:frame=7e0000:u16 --expect until:7e0000:u16=50 --profile

Addresses are hexadecimal. Lengths and compared values are decimal (or 0x-prefixed).
--hold is WHEN:COUNT:BUTTONS, for example 500:4:start or until+1:8:right+a.
Buttons are a, b, x, y, l, r, start, select, up, down, left, right.
"""
import argparse
import subprocess
import sys
from pathlib import Path

import install_snes_capture


def _when_shot(spec):
    when, name = spec.split("=", 1)
    if not when or not name:
        raise ValueError(f"shot must look like 140=logo.png ({spec})")
    return f"shot {when} {name}"


def _when_hold(spec):
    when, count, buttons = spec.split(":")
    if not count.isdigit() or int(count) < 1:
        raise ValueError(f"hold count is not a positive number ({spec})")
    return f"hold {when} {count} {buttons}"


def _watch(spec):
    left, right = spec.split("=", 1)
    when, name = left.split(":", 1)
    addr, kind = right.split(":", 1)
    return f"watch {when} {name} {addr} {kind}"


def _dump(spec):
    left, name = spec.split("=", 1)
    when, kind, offset, length = left.split(":")
    return f"dump {when} {kind} {offset} {length} {name}"


def _expect(spec):
    when, rest = spec.split(":", 1)
    addr, tail = rest.split(":", 1)
    kind, value = tail.split("=", 1)
    return f"expect {when} {addr} {kind} {value}"


def _symbols(out, choice):
    if choice == "none":
        return None
    if choice != "auto":
        path = Path(choice)
        if not path.is_file():
            raise ValueError(f"symbol file not found: {path}")
        return path
    wlalink = Path.home() / "wla-dx" / "bin" / "wlalink"
    obj = install_snes_capture.ROOT / "dragonkin" / "build" / "main.o"
    if not wlalink.is_file() or not obj.is_file():
        print("symbols unavailable (no wlalink or dragonkin/build/main.o)")
        return None
    linked = out / ".sym-link.sfc"
    result = subprocess.run(
        [str(wlalink), "-S", "dragonkin/linkfile", str(linked)],
        cwd=install_snes_capture.ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode != 0:
        print(result.stdout)
        print("symbols unavailable (wlalink failed)")
        return None
    if linked.exists():
        linked.unlink()
    sym = out / ".sym-link.sym"
    if not sym.is_file():
        print("symbols unavailable (wlalink wrote no .sym)")
        return None
    return sym


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("rom", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--frames", type=int)
    parser.add_argument("--script", type=Path, help="Extra script lines, appended before the flags below")
    parser.add_argument("--shot", action="append", default=[], metavar="WHEN=FILE")
    parser.add_argument("--hold", action="append", default=[], metavar="WHEN:COUNT:BUTTONS")
    parser.add_argument("--watch", action="append", default=[], metavar="WHEN:NAME=ADDR:u8|u16")
    parser.add_argument("--dump", action="append", default=[], metavar="WHEN:KIND:OFFSET:LEN=FILE")
    parser.add_argument("--log", action="append", default=[], metavar="WHEN")
    parser.add_argument("--until", metavar="ADDR:u8|u16=VALUE")
    parser.add_argument("--expect", action="append", default=[], metavar="WHEN:ADDR:u8|u16=VALUE")
    parser.add_argument("--trace", metavar="START:END")
    parser.add_argument("--profile", action="store_true")
    parser.add_argument("--symbols", default="auto", help="auto, none, or a WLA .sym path")
    args = parser.parse_args()
    rom = args.rom if args.rom.is_absolute() else Path.cwd() / args.rom
    if not rom.is_file():
        raise SystemExit(f"ROM not found: {rom}")
    lines = []
    if args.script:
        lines.extend(args.script.read_text().splitlines())
    if args.frames is not None:
        lines.append(f"frames {args.frames}")
    if not any(line.strip().startswith("frames ") for line in lines):
        raise SystemExit("pass --frames or a script that sets frames")
    for spec in args.hold:
        lines.append(_when_hold(spec))
    for spec in args.shot:
        lines.append(_when_shot(spec))
    for spec in args.watch:
        lines.append(_watch(spec))
    for spec in args.dump:
        lines.append(_dump(spec))
    for spec in args.log:
        lines.append(f"log {spec}")
    if args.until:
        addr, tail = args.until.split(":", 1)
        kind, value = tail.split("=", 1)
        lines.append(f"until {addr} {kind} {value}")
    for spec in args.expect:
        lines.append(_expect(spec))
    if args.trace:
        start, end = args.trace.split(":")
        lines.append(f"trace {start} {end}")
    if args.profile:
        lines.append("profile")

    host, dylib = install_snes_capture.ensure()
    out = args.out if args.out.is_absolute() else Path.cwd() / args.out
    out.mkdir(parents=True, exist_ok=True)
    script = out / "run.txt"
    script.write_text("\n".join(lines) + "\n")
    sym = _symbols(out, args.symbols)
    cmd = [str(host), "--core", str(dylib), "--rom", str(rom), "--script", str(script), "--out", str(out)]
    if sym:
        cmd.extend(["--symbols", str(sym)])
    result = subprocess.run(cmd)
    return result.returncode


if __name__ == "__main__":
    try:
        sys.exit(main())
    except ValueError as exc:
        raise SystemExit(str(exc))
