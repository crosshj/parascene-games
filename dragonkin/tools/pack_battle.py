#!/usr/bin/env python3
"""Pack the battle pictures.

The screen is 256x224. The menu owns the bottom 64 pixels, so a picture
is 256x160 and sits above it. The forest is the only picture packed.
Sand, stone, path, and water all point at it until each ground has its own.

The menu uses all eight background palettes, colors 0-127, one per row.
The picture keeps colors 129-191. Color 0 stays transparent. The two
actor palettes stay at 224.
"""
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_field_assets

ROOT = Path(__file__).resolve().parents[1]
FOREST = ROOT / "screens" / "battle" / "forest.png"
SCREEN_W = 256
PICTURE_H = 160
COLORS = 63


def poster(rgb):
    return tuple(channel >> 3 for channel in rgb)


def median_cut(colors, counts, limit):
    """Split the most spread bucket until `limit` representatives remain."""
    order = list(range(len(colors)))
    buckets = [order]
    while len(buckets) < limit:
        choice = None
        spread = -1
        channel = 0
        for index, bucket in enumerate(buckets):
            if len(bucket) < 2:
                continue
            for axis in range(3):
                values = [colors[item][axis] for item in bucket]
                span = max(values) - min(values)
                if span > spread:
                    spread = span
                    choice = index
                    channel = axis
        if choice is None or spread <= 0:
            break
        bucket = buckets.pop(choice)
        bucket.sort(key=lambda item: (colors[item][channel], colors[item]))
        total = sum(counts[item] for item in bucket)
        running = 0
        split = len(bucket) // 2
        for offset, item in enumerate(bucket):
            running += counts[item]
            if running >= total / 2 and 0 < offset < len(bucket) - 1:
                split = offset
                break
        split = max(1, min(len(bucket) - 1, split))
        buckets.append(bucket[:split])
        buckets.append(bucket[split:])
    reps = []
    for bucket in buckets:
        weight = sum(counts[item] for item in bucket)
        total = [0, 0, 0]
        for item in bucket:
            for axis in range(3):
                total[axis] += colors[item][axis] * counts[item]
        reps.append(tuple(channel // weight for channel in total))
    return reps


def nearest(color, reps):
    best_index = 0
    best_distance = 1 << 30
    for index, rep in enumerate(reps):
        distance = sum((color[axis] - rep[axis]) ** 2 for axis in range(3))
        if distance < best_distance:
            best_distance = distance
            best_index = index
    return best_index


def bake_picture(path):
    from PIL import Image

    image = Image.open(path).convert("RGB")
    if image.size != (SCREEN_W, PICTURE_H):
        raise SystemExit(f"{path.name} is {image.size[0]}x{image.size[1]}, expected {SCREEN_W}x{PICTURE_H}")
    pixels = [poster(image.getpixel((x, y))) for y in range(PICTURE_H) for x in range(SCREEN_W)]
    seen = {}
    for color in pixels:
        seen[color] = seen.get(color, 0) + 1
    colors = list(seen)
    counts = [seen[color] for color in colors]
    reps = median_cut(colors, counts, COLORS)
    if len(reps) > COLORS:
        raise SystemExit(f"{path.name} needs {len(reps)} colors")
    index_of = {color: nearest(color, reps) + 1 for color in colors}
    indices = [index_of[color] for color in pixels]
    palette = [(0, 0, 0)] + reps
    palette.extend([(0, 0, 0)] * (64 - len(palette)))
    # Tile 0 is empty so the menu rows can be transparent. The picture is
    # tile 1 onward, row by row.
    tiles = [tuple(0 for _ in range(64))]
    for row in range(PICTURE_H // 8):
        for col in range(SCREEN_W // 8):
            tile = []
            for y in range(8):
                start = ((row * 8 + y) * SCREEN_W) + col * 8
                tile.extend(index + 128 for index in indices[start:start + 8])
            tiles.append(tuple(tile))
    chr_bytes = b"".join(pack_field_assets.encode_8bpp_tile(tile) for tile in tiles)
    tilemap = bytearray(32 * 32 * 2)
    for row in range(PICTURE_H // 8):
        for col in range(32):
            struct.pack_into("<H", tilemap, (row * 32 + col) * 2, 1 + row * 32 + col)
    pal = b"".join(struct.pack("<H", color[0] | (color[1] << 5) | (color[2] << 10)) for color in palette)
    preview = []
    for index in indices:
        red, green, blue = palette[index]
        preview.append((red << 3, green << 3, blue << 3))
    return chr_bytes, bytes(tilemap), pal, preview


def write_png(path, rgb, width):
    import zlib

    height = len(rgb) // width

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            raw.extend(rgb[y * width + x])
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.write_bytes(png)


def bake(out):
    chr_bytes, tilemap, pal, preview = bake_picture(FOREST)
    # One DMA cannot cross a LoROM bank, so the characters are split at 32KB.
    split = 0x8000
    if len(chr_bytes) <= split:
        raise SystemExit("battle picture is unexpectedly small")
    first, second = chr_bytes[:split], chr_bytes[split:]
    (out / "battle-a.chr").write_bytes(first)
    (out / "battle-b.chr").write_bytes(second)
    (out / "battle.map").write_bytes(tilemap)
    (out / "battle.pal").write_bytes(pal)
    write_png(out / "battle-preview.png", preview, SCREEN_W)

    def source(name):
        return (out / name).resolve().as_posix()

    lines = [
        "; Generated by tools/pack_battle.py; do not edit.",
        "; Picture 0 is the forest. The other grounds use it until they have art.",
        "",
        ".bank 13 slot 0",
        ".org $0000",
        '.section "BattleChrA" force',
        "BattleChrA:",
        f'\t.incbin "{source("battle-a.chr")}"',
        "BattleChrAEnd:",
        ".ends",
        "",
        ".bank 14 slot 0",
        ".org $0000",
        '.section "BattleChrB" force',
        "BattleChrB:",
        f'\t.incbin "{source("battle-b.chr")}"',
        "BattleChrBEnd:",
        "BattleMap:",
        f'\t.incbin "{source("battle.map")}"',
        "BattleMapEnd:",
        "BattlePal:",
        f'\t.incbin "{source("battle.pal")}"',
        "BattlePalEnd:",
        ".ends",
        "",
    ]
    (out / "battle.inc").write_text("\n".join(lines), encoding="ascii")
    print(f"battle picture {len(chr_bytes)} bytes, {len(first)}+{len(second)}")


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: pack_battle.py OUTDIR")
    bake(Path(sys.argv[1]))


if __name__ == "__main__":
    main()
