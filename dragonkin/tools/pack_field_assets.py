#!/usr/bin/env python3
"""Bake a Puny World overworld field into SNES-ready graphics."""
import argparse
import json
from pathlib import Path
import struct
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "runner" / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_sprites
import pack_logo


TILE = 16
SOURCE_ATLAS = Path(__file__).resolve().parents[1] / "assets" / "punyworld-overworld-tileset.png"
SOURCE_ACTOR = Path(__file__).resolve().parents[1] / "assets" / "Puny-Characters" / "Human-Worker-Cyan.png"
SOURCE_MAP = Path(__file__).resolve().parents[1] / "assets" / "puny_example_usage" / "g1-map.json"


def tile_image(pixels, tile_id, columns, atlas, width, spacing, margin):
    if tile_id < 0:
        raise ValueError(f"negative tileset id: {tile_id}")
    x0 = margin + (tile_id % columns) * (TILE + spacing)
    y0 = margin + (tile_id // columns) * (TILE + spacing)
    if x0 + TILE > width:
        raise ValueError(f"tileset id {tile_id} exceeds source image")
    return [atlas[(y0 + y) * width + x0 + x] for y in range(TILE) for x in range(TILE)]


def compose_overworld(source_atlas, source_map=SOURCE_MAP):
    atlas_w, atlas_h, atlas = pack_sprites.read_png(source_atlas)
    if atlas_w % TILE or atlas_h % TILE:
        raise ValueError("Puny World atlas dimensions must align to 16x16 cells")
    columns = atlas_w // TILE
    map_data = json.loads(source_map.read_text(encoding="utf-8"))
    width, height = map_data["width"], map_data["height"]
    if len(map_data["tiles"]) != height or any(len(row) != width for row in map_data["tiles"]):
        raise ValueError("Puny example map dimensions do not match its tile data")
    ground = tile_image(atlas, 0, columns, atlas, atlas_w, 0, 0)
    out_w, out_h = width * TILE, height * TILE
    canvas = [ground[(y % TILE) * TILE + (x % TILE)]
              for y in range(out_h) for x in range(out_w)]

    def stamp(map_x, map_y, tile_id, hflip=False, vflip=False):
        cell = tile_image(atlas, tile_id, columns, atlas, atlas_w, 0, 0)
        for py in range(TILE):
            for px in range(TILE):
                sx = TILE - 1 - px if hflip else px
                sy = TILE - 1 - py if vflip else py
                color = cell[sy * TILE + sx]
                if color[3] >= 128:
                    canvas[(map_y * TILE + py) * out_w + map_x * TILE + px] = color

    # Rebuild the example's rendered scene from actual atlas cells. This keeps
    # terrain transitions and multi-tile scenery aligned with the asset's layout.
    for map_y, row in enumerate(map_data["tiles"]):
        for map_x, (tile_id, hflip, vflip) in enumerate(row):
            stamp(map_x, map_y, tile_id, bool(hflip), bool(vflip))

    return out_w, out_h, canvas, source_atlas


def snes_color(rgb):
    r, g, b = rgb
    return (r >> 3) | ((g >> 3) << 5) | ((b >> 3) << 10)


def flip_tile(tile, horizontal, vertical):
    return tuple(
        tile[(7 - y if vertical else y) * 8 + (7 - x if horizontal else x)]
        for y in range(8) for x in range(8)
    )


def encode_8bpp_tile(tile):
    # SNES 8bpp characters store four paired bitplanes in 16-byte groups.
    planar = bytearray(64)
    for y in range(8):
        for pair in range(4):
            byte0 = byte1 = 0
            for x in range(8):
                color = tile[y * 8 + x]
                mask = 0x80 >> x
                if color & (1 << (pair * 2)):
                    byte0 |= mask
                if color & (1 << (pair * 2 + 1)):
                    byte1 |= mask
            offset = pair * 16 + y * 2
            planar[offset] = byte0
            planar[offset + 1] = byte1
    return bytes(planar)


def bake_tiles(width, height, rgba):
    colors = sorted({tuple(pixel[:3]) for pixel in rgba if pixel[3] >= 128})
    if len(colors) > 255:
        raise ValueError(f"scene uses {len(colors)} opaque colors; 8bpp BG allows at most 255 plus transparency")
    palette = [(0, 0, 0)] + colors
    lookup = {color: i + 1 for i, color in enumerate(colors)}
    chr_tiles = []
    tile_ids = {}
    map_entries = []
    for tile_y in range(0, height, 8):
        for tile_x in range(0, width, 8):
            tile = tuple(
                0 if rgba[(tile_y + y) * width + tile_x + x][3] < 128 else lookup[tuple(rgba[(tile_y + y) * width + tile_x + x][:3])]
                for y in range(8) for x in range(8)
            )
            choices = [(flip_tile(tile, h, v), h, v) for h, v in ((False, False), (True, False), (False, True), (True, True))]
            canonical, hflip, vflip = min(choices, key=lambda item: item[0])
            index = tile_ids.get(canonical)
            if index is None:
                index = len(chr_tiles)
                tile_ids[canonical] = index
                chr_tiles.append(canonical)
            if index > 1023:
                raise ValueError(f"field chunk needs {index + 1} unique characters; 8bpp SNES BG limit is 1024")
            entry = index | (0x4000 if hflip else 0) | (0x8000 if vflip else 0)
            map_entries.append(entry)

    chr_data = b"".join(encode_8bpp_tile(tile) for tile in chr_tiles)
    # A 64x64 SNES BG tilemap stores each 32x32 screen block consecutively:
    # top-left, top-right, bottom-left, bottom-right.
    map_data = bytearray(64 * 64 * 2)
    for tile_y in range(height // 8):
        for tile_x in range(width // 8):
            source_index = tile_y * (width // 8) + tile_x
            word_index = (
                (tile_y // 32) * 2048
                + (tile_x // 32) * 1024
                + (tile_y % 32) * 32
                + (tile_x % 32)
            )
            struct.pack_into("<H", map_data, word_index * 2, map_entries[source_index])
    map_data = bytes(map_data)
    pal_data = b"".join(struct.pack("<H", snes_color(color)) for color in palette)
    pal_data += bytes(512 - len(pal_data))
    return chr_data, map_data, pal_data, len(chr_tiles), len(colors)


def bake_actor(source):
    width, height, pixels = pack_sprites.read_png(source)
    # Puny Characters uses 32x32 animation cells with a 16x16 sprite centered
    # inside each cell. Crop the complete first pose for the SNES OBJ.
    cell = 32
    if width < cell or height < cell:
        raise ValueError("actor sheet has no 32x32 animation cell")
    x0 = y0 = (cell - 16) // 2
    frame = [pixels[(y0 + y) * width + x0 + x] for y in range(16) for x in range(16)]
    colors = sorted({tuple(pixel[:3]) for pixel in frame if pixel[3] >= 128})
    if len(colors) > 15:
        raise ValueError(f"first actor frame uses {len(colors)} colors; SNES OBJ 4bpp allows 15 plus transparency")
    lookup = {color: i + 1 for i, color in enumerate(colors)}
    indices = [0 if pixel[3] < 128 else lookup[tuple(pixel[:3])] for pixel in frame]
    tiles = [None] * 18
    # A 16x16 SNES OBJ uses a 16-tile stride between tile rows.
    for tile_y, tile_x, tile_id in ((0, 0, 0), (0, 8, 1), (8, 0, 16), (8, 8, 17)):
        tile = [indices[(tile_y + y) * 16 + tile_x + x] for y in range(8) for x in range(8)]
        planar = bytearray(32)
        for y in range(8):
            for x in range(8):
                color = tile[y * 8 + x]
                mask = 0x80 >> x
                for plane in range(4):
                    if color & (1 << plane):
                        planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
        tiles[tile_id] = bytes(planar)
    chr_data = b"".join(tile if tile is not None else bytes(32) for tile in tiles)
    palette = [(0, 0, 0)] + colors + [(0, 0, 0)] * (15 - len(colors))
    pal_data = b"".join(struct.pack("<H", snes_color(color)) for color in palette)
    preview = bytearray()
    color_map = {0: (0, 0, 0), **{i + 1: color for i, color in enumerate(colors)}}
    for index in indices:
        preview.extend(color_map[index])
    return chr_data, pal_data, bytes(preview), len(colors)


def write_asm(path, out, map_width, map_height, chr_count, color_count):
    tilemap_width, tilemap_height = map_width * 2, map_height * 2
    path.write_text(
        "; Generated by tools/pack_field_assets.py; do not edit.\n"
        f".define FIELD_MAP_W {map_width}\n"
        f".define FIELD_MAP_H {map_height}\n"
        f".define FIELD_CAMERA_MAX_X {map_width * TILE - 256}\n"
        f".define FIELD_CAMERA_MAX_Y {map_height * TILE - 224}\n"
        f".define FIELD_TILEMAP_W {tilemap_width}\n"
        f".define FIELD_TILEMAP_H {tilemap_height}\n"
        f".define FIELD_CHR_COUNT {chr_count}\n"
        f".define FIELD_COLOR_COUNT {color_count}\n"
        '\t.db "FIELD001"\n'
        "FieldTiles:\n"
        f'\t.incbin "{(out / "field.chr").resolve().as_posix()}"\n'
        "FieldTilesEnd:\n"
        "FieldMap:\n"
        f'\t.incbin "{(out / "field.map").resolve().as_posix()}"\n'
        "FieldMapEnd:\n"
        "FieldPalette:\n"
        f'\t.incbin "{(out / "field.pal").resolve().as_posix()}"\n'
        "FieldPaletteEnd:\n"
        "FieldActorTiles:\n"
        f'\t.incbin "{(out / "field-actor.chr").resolve().as_posix()}"\n'
        "FieldActorTilesEnd:\n"
        "FieldActorPalette:\n"
        f'\t.incbin "{(out / "field-actor.pal").resolve().as_posix()}"\n'
        "FieldActorPaletteEnd:\n",
        encoding="ascii",
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    width, height, rgba, atlas_path = compose_overworld(SOURCE_ATLAS)
    map_w, map_h = width // TILE, height // TILE
    chr_data, map_data, pal_data, chr_count, color_count = bake_tiles(width, height, rgba)
    if len(chr_data) + len(map_data) + len(pal_data) > 48 * 1024:
        raise ValueError(f"field chunk needs {len(chr_data) + len(map_data) + len(pal_data)} bytes; target 48 KiB to leave VRAM for UI")

    (args.out / "field.chr").write_bytes(chr_data)
    (args.out / "field.map").write_bytes(map_data)
    (args.out / "field.pal").write_bytes(pal_data)
    actor_chr, actor_pal, actor_preview, actor_colors = bake_actor(SOURCE_ACTOR)
    (args.out / "field-actor.chr").write_bytes(actor_chr)
    (args.out / "field-actor.pal").write_bytes(actor_pal)
    pack_logo.write_png(args.out / "field-actor-preview.png", 16, 16, actor_preview)
    write_asm(args.out / "field-assets.inc", args.out, map_w, map_h, chr_count, color_count)
    rgb = bytearray()
    for r, g, b, a in rgba:
        rgb.extend((r, g, b) if a >= 128 else (0, 0, 0))
    pack_logo.write_png(args.out / "field-preview.png", width, height, bytes(rgb))
    report = {
        "source_atlas": str(atlas_path.relative_to(Path(__file__).resolve().parents[2])) if atlas_path.is_relative_to(Path(__file__).resolve().parents[2]) else str(atlas_path),
        "logical_map": {"width": map_w, "height": map_h, "tile_pixels": TILE},
        "pixels": {"width": width, "height": height},
        "hardware_tilemap": {"width": map_w * 2, "height": map_h * 2},
        "unique_8x8_tiles": chr_count,
        "opaque_colors": color_count,
        "chr_bytes": len(chr_data),
        "map_bytes": len(map_data),
        "palette_bytes": len(pal_data),
        "actor_colors": actor_colors,
        "actor_chr_bytes": len(actor_chr),
    }
    (args.out / "field-assets.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"field chunk {width}x{height}px, {chr_count} unique 8x8 tiles, {color_count} colors, {len(chr_data)} CHR bytes")


if __name__ == "__main__":
    main()
