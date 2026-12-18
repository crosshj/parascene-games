#!/usr/bin/env python3
"""Pack the battle pictures, enemy sheet and field charts.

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


def pack_sheet(out, lines, name, filename, size):
    from PIL import Image
    image = Image.open(ROOT / 'assets' / filename).convert('RGBA')
    if image.size != size:
        raise ValueError(f'{filename} must be {size}')
    palette = [None]
    tiles = bytearray()
    for y in range(0, image.height, 8):
        for x in range(0, image.width, 8):
            indices = []
            for r, g, b, alpha in image.crop((x, y, x+8, y+8)).getdata():
                color = poster((r, g, b)) if alpha else None
                if color not in palette:
                    palette.append(color)
                indices.append(palette.index(color))
            tiles.extend(pack_field_assets._planar_tile(indices))
    if len(palette) > 16:
        raise ValueError(f'{filename} needs {len(palette)-1} colors, maximum 15')
    words = [0] + [r | g << 5 | b << 10 for r,g,b in palette[1:]]
    for suffix, data in [('Pal', struct.pack('<16H', *(words+[0]*(16-len(words))))), ('Chr', tiles)]:
        label = name + suffix
        path = out / (label + '.bin')
        path.write_bytes(data)
        lines.extend([f'.section "{label}" superfree', label+':', f'\t.incbin "{path.resolve().as_posix()}"', '.ends'])


def pack_enemy_atlas(out, lines):
    """Pack variable-size enemies as deduplicated 4bpp tiles plus bit stencils."""
    import json
    from PIL import Image

    enemies_dir = ROOT / "assets/enemies"
    enemies = []
    for path in sorted((ROOT / "data/enemies").glob("*.json")):
        record = json.loads(path.read_text(encoding="utf-8"))
        if "sheet_cell" in record:
            enemies.append(record)
    enemies.sort(key=lambda record: record["sheet_cell"])
    if [record["sheet_cell"] for record in enemies] != list(range(len(enemies))) or len(enemies) > 16:
        raise ValueError("enemy atlas cells must be sequential from zero (maximum 16)")

    def encode_4bpp(pixels):
        low = bytearray(16)
        high = bytearray(16)
        for y in range(8):
            plane0 = plane1 = plane2 = plane3 = 0
            for x in range(8):
                value = pixels[y * 8 + x]
                bit = 0x80 >> x
                if value & 1:
                    plane0 |= bit
                if value & 2:
                    plane1 |= bit
                if value & 4:
                    plane2 |= bit
                if value & 8:
                    plane3 |= bit
            low[y * 2] = plane0
            low[y * 2 + 1] = plane1
            high[y * 2] = plane2
            high[y * 2 + 1] = plane3
        return bytes(low + high)

    tile_data = [bytes(32)]  # Tile 0 is the dedicated transparent stencil hole ($5020).
    species_chr_offsets = []
    species_unique_counts = []
    unique_count_by_id = {}
    masks = bytearray()
    refs = bytearray()
    mask_offsets = []
    ref_offsets = []
    widths = []
    heights = []
    anchors_x = []
    anchors_y = []
    counts = []
    palettes = []
    for record in enemies:
        sprite = record.get("sprite")
        if not isinstance(sprite, dict):
            raise ValueError(f"{record['id']}: sprite metadata required")
        width, height = sprite.get("width"), sprite.get("height")
        anchor = sprite.get("foot_anchor")
        if (type(width) is not int or type(height) is not int or
                width < 8 or height < 8 or width > 96 or height > 96 or width % 8 or height % 8 or
                not isinstance(anchor, list) or len(anchor) != 2 or
                any(type(value) is not int for value in anchor) or
                not 0 <= anchor[0] < width or not 0 <= anchor[1] < height):
            raise ValueError(f"{record['id']}: invalid sprite dimensions or foot anchor")
        sprite_path = enemies_dir / f"{record['id']}.png"
        if not sprite_path.is_file():
            raise ValueError(f"{record['id']}: missing sprite image {sprite_path.relative_to(ROOT).as_posix()}")
        frame = Image.open(sprite_path).convert("RGBA")
        if frame.size != (width, height):
            raise ValueError(
                f"{record['id']}: {sprite_path.relative_to(ROOT).as_posix()} is {frame.size[0]}x{frame.size[1]}, "
                f"expected {width}x{height}"
            )
        colors = [poster(pixel[:3]) if pixel[3] else None for pixel in frame.getdata()]
        opaque = sorted({color for color in colors if color is not None})
        if len(opaque) > 15:
            counts_by_color = {color: colors.count(color) for color in opaque}
            reps = median_cut(opaque, [counts_by_color[color] for color in opaque], 15)
            color_index = {color: nearest(color, reps) + 1 for color in opaque}
            palette_colors = [None] + reps
        else:
            palette_colors = [None] + opaque
            color_index = {color: index + 1 for index, color in enumerate(opaque)}
        indexed = [0 if color is None else color_index[color] for color in colors]
        palette_words = [0]
        palette_words.extend(color[0] | color[1] << 5 | color[2] << 10 for color in palette_colors[1:])
        palette_words.extend([0] * (16 - len(palette_words)))
        normal_palette = struct.pack("<16H", *palette_words)
        # The two existing palette pulses become per-instance BG palette writes.
        hit_palette = struct.pack("<16H", 0, *([0x7fff] * 15))
        attack_palette = struct.pack("<16H", 0, 0x7fff, *([0] * 14))
        palettes.extend((normal_palette, hit_palette, attack_palette))
        width_tiles, height_tiles = width // 8, height // 8
        mask_offset, ref_offset = len(masks), len(refs)
        mask_offsets.append(mask_offset)
        ref_offsets.append(ref_offset)
        widths.append(width_tiles)
        heights.append(height_tiles)
        anchors_x.append(anchor[0] // 8)
        anchors_y.append(anchor[1] // 8)
        species_chr_offsets.append(len(tile_data) * 32)
        species_tile_ids = {}
        species_unique = 0
        mask = bytearray((width_tiles * height_tiles + 7) // 8)
        for ty in range(height_tiles):
            for tx in range(width_tiles):
                tile = [indexed[(ty * 8 + py) * width + tx * 8 + px]
                        for py in range(8) for px in range(8)]
                if not any(tile):
                    continue
                slot = ty * width_tiles + tx
                mask[slot >> 3] |= 1 << (slot & 7)
                encoded = encode_4bpp(tile)
                if encoded not in species_tile_ids:
                    species_tile_ids[encoded] = species_unique
                    species_unique += 1
                    tile_data.append(encoded)
                refs.append(species_tile_ids[encoded])
        if species_unique > 125:
            raise ValueError(f"{record['id']}: needs {species_unique} unique tiles; battle BG reserve holds 125 art tiles")
        species_unique_counts.append(species_unique)
        unique_count_by_id[record["id"]] = species_unique
        masks.extend(mask)
        counts.append(sum(bin(byte).count("1") for byte in mask))

    # WoodChr is indexed with a 16-bit byte offset inside one 32 KB LoROM bank.
    if len(tile_data) * 32 > 0x8000:
        raise ValueError(f"enemy atlas CHR is {len(tile_data) * 32} bytes; exceeds one 32 KB LoROM bank")

    # VRAM $5020-$57FF holds ($5800 - $5020) / 16 = 126 4bpp tiles (1 blank + 125 art).
    # UploadWood loads only the active encounter's distinct enemy types (max 3).
    formations = json.loads((ROOT / "data/battle-formations.json").read_text(encoding="utf-8"))
    for encounter in formations.get("encounters", []):
        types = encounter.get("types", [])
        if not 1 <= len(types) <= 3:
            raise ValueError(f"{encounter.get('id')}: encounters support 1..3 enemy types in VRAM")
        needed = 1 + sum(unique_count_by_id[group["enemy"]] for group in types)
        if needed > 126:
            raise ValueError(
                f"{encounter.get('id')}: needs {needed} VRAM tiles including the empty stencil tile; "
                f"battle BG reserve holds 126"
            )

    outputs = {
        "WoodChr.bin": b"".join(tile_data),
        "WoodPal.bin": b"".join(palettes),
        "WoodMasks.bin": bytes(masks),
        "WoodRefs.bin": bytes(refs),
    }
    for filename, data in outputs.items():
        (out / filename).write_bytes(data)
    lines.extend([
        '.section "WoodEnemyChr" superfree',
        "WoodChr:", f'\t.incbin "{(out / "WoodChr.bin").resolve().as_posix()}"', "WoodChrEnd:",
        ".ends",
        '.section "WoodEnemyData" superfree',
        "WoodPal:", f'\t.incbin "{(out / "WoodPal.bin").resolve().as_posix()}"', "WoodPalEnd:",
        "WoodMasks:", f'\t.incbin "{(out / "WoodMasks.bin").resolve().as_posix()}"', "WoodMasksEnd:",
        "WoodRefs:", f'\t.incbin "{(out / "WoodRefs.bin").resolve().as_posix()}"', "WoodRefsEnd:",
        "WoodMaskOffset:", "\t.dw " + ", ".join(map(str, mask_offsets)),
        "WoodRefOffset:", "\t.dw " + ", ".join(map(str, ref_offsets)),
        "WoodSpeciesChrOffset:", "\t.dw " + ", ".join(map(str, species_chr_offsets)),
        "WoodSpeciesUniqueCount:", "\t.db " + ", ".join(map(str, species_unique_counts)),
        "WoodWidth:", "\t.db " + ", ".join(map(str, widths)),
        "WoodHeight:", "\t.db " + ", ".join(map(str, heights)),
        "WoodAnchorX:", "\t.db " + ", ".join(map(str, anchors_x)),
        "WoodAnchorY:", "\t.db " + ", ".join(map(str, anchors_y)),
        "WoodTileCount:", "\t.db " + ", ".join(map(str, counts)),
        f"WoodUniqueTileCount = {len(tile_data)}",
        f"WoodSpeciesCount = {len(enemies)}",
        ".ends", "",
    ])


def pack_charts(out, lines):
    # Mode 1 BG1 uses a linear 32x28 tilemap. OBJ names 0 and 2 are
    # the search halo and the party pin, with a stride of sixteen tiles.
    for name in ('Village', 'Forest'):
        pack_sheet(out, lines, name, name.lower() + '-chart.png', (256, 224))
    pixels = bytearray(128 * 16)
    for y in range(16):
        for x in range(16):
            dx, dy = abs(x-7), abs(y-7)
            distance = dx*dx + dy*dy
            offset = y*128 + x
            if 23 <= distance <= 55:
                pixels[offset] = 1 if distance < 30 or distance > 45 else 2
            if dx + dy <= 4:
                pixels[offset+16] = 3 if dx+dy == 4 else 4 if dx+dy >= 2 else 5
    data = bytearray()
    for y in (0, 8):
        for x in range(0, 128, 8):
            data.extend(pack_field_assets._planar_tile(
                [pixels[row*128+col] for row in range(y,y+8) for col in range(x,x+8)]))
    path = out / 'chart-obj.chr'
    path.write_bytes(data)
    lines.extend(['.section "ChartObj" superfree', 'ChartObj:', f'\t.incbin "{path.resolve().as_posix()}"', '.ends'])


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
    pack_charts(out, lines)
    pack_enemy_atlas(out, lines)
    (out / "battle.inc").write_text("\n".join(lines), encoding="ascii")
    print(f"battle picture {len(chr_bytes)} bytes, {len(first)}+{len(second)}")


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: pack_battle.py OUTDIR")
    bake(Path(sys.argv[1]))


if __name__ == "__main__":
    main()
