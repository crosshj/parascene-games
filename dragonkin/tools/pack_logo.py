#!/usr/bin/env python3
"""Turn the studio logo into Super Nintendo mode-3 tiles.

screens come from the same PNG the PlayStation boot shows. The picture is
quantized to 255 colors plus transparent, then stored as 8bpp bitplane tiles.
The visible screen is 256x224. A 320x240 cover is the same centering the
PlayStation uses, for the browser card.
"""
import struct
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "runner" / "tools"))
import pack_sprites as ps

SCREEN_W = 256
SCREEN_H = 224
COVER_W = 320
COVER_H = 240
MAP_W = 32
MAP_H = 32


def tile_bytes(indices):
    out = bytearray()
    for pair in range(4):
        shift = pair * 2
        for y in range(8):
            low = high = 0
            for x in range(8):
                pixel = indices[y * 8 + x]
                if pixel & (1 << shift):
                    low |= 0x80 >> x
                if pixel & (1 << (shift + 1)):
                    high |= 0x80 >> x
            out.append(low)
            out.append(high)
    return bytes(out)


def quantize(pixels, width, height):
    opaque = [(p[0], p[1], p[2]) for p in pixels if p[3] >= 128]
    if not opaque:
        raise SystemExit("logo has no visible pixels")
    palette = ps.quantize(opaque, 255)
    if len(palette) > 255:
        raise SystemExit("logo quantize produced more than 255 colors")
    cache = {}
    indexed = bytearray(width * height)
    for i, (r, g, b, a) in enumerate(pixels):
        if a < 128:
            continue
        key = (r, g, b)
        index = cache.get(key)
        if index is None:
            index = 1 + ps.nearest(key, palette)
            cache[key] = index
        indexed[i] = index
    return palette, indexed


def center(indexed, width, height, frame_w, frame_h):
    if width > frame_w or height > frame_h:
        raise SystemExit(f"logo is {width}x{height}; it must fit {frame_w}x{frame_h}")
    left = (frame_w - width) // 2
    top = (frame_h - height) // 2
    frame = bytearray(frame_w * frame_h)
    for y in range(height):
        row = indexed[y * width:(y + 1) * width]
        at = (top + y) * frame_w + left
        frame[at:at + width] = row
    return frame


def cgram(palette):
    raw = bytearray(512)
    for i, (r, g, b) in enumerate(palette):
        color = ps.rgb15(r, g, b)
        raw[(i + 1) * 2] = color & 0xFF
        raw[(i + 1) * 2 + 1] = (color >> 8) & 0xFF
    return raw


def pack_tiles(frame):
    tiles = [bytes(64)]
    lookup = {tiles[0]: 0}
    tilemap = bytearray(MAP_W * MAP_H * 2)
    for row in range(SCREEN_H // 8):
        for col in range(SCREEN_W // 8):
            cell = []
            for y in range(8):
                start = ((row * 8 + y) * SCREEN_W) + col * 8
                cell.extend(frame[start:start + 8])
            blob = tile_bytes(cell)
            index = lookup.get(blob)
            if index is None:
                index = len(tiles)
                if index > 1023:
                    raise SystemExit("logo uses more than 1024 tiles")
                lookup[blob] = index
                tiles.append(blob)
            at = (row * MAP_W + col) * 2
            tilemap[at] = index & 0xFF
            tilemap[at + 1] = (index >> 8) & 0xFF
    return b"".join(tiles), bytes(tilemap)


def write_png(path, width, height, rgb):
    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(
            ">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)

    raw = b"".join(b"\x00" + rgb[y * width * 3:(y + 1) * width * 3] for y in range(height))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    path.write_bytes(png)


def paint(indexed, width, height, colors):
    rgb = bytearray(width * height * 3)
    for i, index in enumerate(indexed):
        rgb[i * 3:i * 3 + 3] = bytes(colors[index])
    return rgb


def snes_colors(palette):
    colors = [(0, 0, 0)]
    for r, g, b in palette:
        color = ps.rgb15(r, g, b)

        def channel(value):
            return (value << 3) | (value >> 2)

        colors.append((
            channel(color & 31),
            channel((color >> 5) & 31),
            channel((color >> 10) & 31),
        ))
    colors.extend([(0, 0, 0)] * (256 - len(colors)))
    return colors


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: pack_logo.py LOGO.png OUTPUT_DIR")
    png = Path(sys.argv[1])
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    width, height, pixels = ps.read_png(png)
    palette, indexed = quantize(pixels, width, height)
    colors = snes_colors(palette)
    screen = center(indexed, width, height, SCREEN_W, SCREEN_H)
    cover = center(indexed, width, height, COVER_W, COVER_H)
    tiles, tilemap = pack_tiles(screen)
    pal = cgram(palette)
    # Code, header, and the 14-byte payload prefix share the 32KB bank.
    if 14 + len(tiles) + len(tilemap) + len(pal) > 0x7F00:
        raise SystemExit("logo does not fit in a 32KB LoROM")
    (out / "logo.chr").write_bytes(tiles)
    (out / "logo.map").write_bytes(tilemap)
    (out / "logo.pal").write_bytes(pal)
    chr_path = (out / "logo.chr").as_posix()
    map_path = (out / "logo.map").as_posix()
    pal_path = (out / "logo.pal").as_posix()
    (out / "logo.inc").write_text(
        '\t.db "LOGOPACK"\n'
        "\t.dw LogoTilesEnd-LogoTiles\n"
        "\t.dw LogoMapEnd-LogoMap\n"
        "\t.dw LogoPalEnd-LogoPal\n"
        "LogoTiles:\n"
        f'\t.incbin "{chr_path}"\n'
        "LogoTilesEnd:\n"
        "LogoMap:\n"
        f'\t.incbin "{map_path}"\n'
        "LogoMapEnd:\n"
        "LogoPal:\n"
        f'\t.incbin "{pal_path}"\n'
        "LogoPalEnd:\n"
    )
    write_png(out / "expected.png", SCREEN_W, SCREEN_H, paint(screen, SCREEN_W, SCREEN_H, colors))
    write_png(out / "cover.png", COVER_W, COVER_H, paint(cover, COVER_W, COVER_H, colors))
    print(f"logo: {width}x{height}, {len(palette)} colors, {len(tiles) // 64} tiles")


if __name__ == "__main__":
    main()
