#!/usr/bin/env python3
"""Fail the build unless the ROM pictures match the packed screens."""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "runner" / "tools"))
import pack_sprites as ps
import snes_rom

SCREEN_W = 256
SCREEN_H = 224


def png_rgb(path):
    width, height, pixels = ps.read_png(path)
    if (width, height) != (SCREEN_W, SCREEN_H):
        raise SystemExit(f"expected picture is {width}x{height}")
    raw = bytearray()
    for r, g, b, _a in pixels:
        raw.extend((r, g, b))
    return raw


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rom", type=Path)
    parser.add_argument("--expect", type=Path, required=True)
    parser.add_argument("--title", type=Path, required=True)
    parser.add_argument("--toy", type=Path, required=True)
    parser.add_argument("--field-chr", type=Path)
    parser.add_argument("--field-map", type=Path)
    parser.add_argument("--field-pal", type=Path)
    parser.add_argument("--actor-chr", type=Path)
    parser.add_argument("--actor-pal", type=Path)
    args = parser.parse_args()
    data = args.rom.read_bytes()
    snes_rom.validate(data)
    for label, path in (("field CHR", args.field_chr), ("field map", args.field_map),
                        ("field palette", args.field_pal), ("field actor CHR", args.actor_chr),
                        ("field actor palette", args.actor_pal)):
        if path is not None and path.read_bytes() not in data:
            raise SystemExit(f"ROM does not contain packed {label}: {path}")
    picture = snes_rom.render(data)
    if picture != png_rgb(args.expect):
        raise SystemExit("ROM logo does not match the packed studio picture")
    if not any(picture):
        raise SystemExit("ROM logo is empty")
    toy = snes_rom.render_marked(data, snes_rom.TOY_MARKER)
    if toy != png_rgb(args.toy):
        raise SystemExit("ROM brokentoyz splash does not match the packed picture")
    if not any(toy):
        raise SystemExit("ROM brokentoyz splash is empty")
    title = snes_rom.render_title(data)
    if title != png_rgb(args.title):
        raise SystemExit("ROM title screen does not match the packed picture")
    if not any(title):
        raise SystemExit("ROM title screen is empty")
    print(f"logo ok {SCREEN_W}x{SCREEN_H}")
    print(f"brokentoyz ok {SCREEN_W}x{SCREEN_H}")
    print(f"title ok {SCREEN_W}x{SCREEN_H}")


if __name__ == "__main__":
    main()
