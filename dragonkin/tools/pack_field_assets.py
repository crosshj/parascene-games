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
from tile_sheets import resolve_grid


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


def compose_overworld(source_atlas, source_map=SOURCE_MAP, definitions=None):
    atlas_w, atlas_h, atlas = pack_sprites.read_png(source_atlas)
    if atlas_w % TILE or atlas_h % TILE:
        raise ValueError("Puny World atlas dimensions must align to 16x16 cells")
    columns = atlas_w // TILE
    map_data = resolve_grid(json.loads(source_map.read_text(encoding="utf-8")), "Overworld", definitions)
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

    animations = load_animations() if map_data["patches"] else {}
    for (x,y),(sx,sy,fx,fy) in map_data["patches"].items():
        if map_data["tiles"][y//16][x//16][0] in animations:
            raise ValueError("A partial tile overlaps animated terrain")
        for dy in range(8):
            for dx in range(8):
                pixel = atlas[(sy+(7-dy if fy else dy))*atlas_w + sx+(7-dx if fx else dx)]
                if pixel[3] >= 128:
                    canvas[(y+dy)*out_w+x+dx] = pixel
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


def load_animations(tsx_path=None):
    """Tile id -> [(frame tile id, duration ms), ...] for tiles that define an animation."""
    if tsx_path is None:
        tsx_path = TSX_PATH
    import xml.etree.ElementTree as ET

    root = ET.parse(tsx_path).getroot()
    animations = {}
    for tile in root.findall("tile"):
        animation = tile.find("animation")
        if animation is None:
            continue
        frames = [
            (int(frame.attrib["tileid"]), int(frame.attrib["duration"]))
            for frame in animation.findall("frame")
        ]
        animations[int(tile.attrib["id"])] = frames
    return animations


def render_cell(atlas, atlas_w, tile_id, hflip=False, vflip=False):
    """One atlas cell over grass tile 0, matching the static field composite."""
    columns = atlas_w // TILE
    grass = tile_image(atlas, 0, columns, atlas, atlas_w, 0, 0)
    cell = tile_image(atlas, tile_id, columns, atlas, atlas_w, 0, 0)
    out = []
    for py in range(TILE):
        for px in range(TILE):
            sx = TILE - 1 - px if hflip else px
            sy = TILE - 1 - py if vflip else py
            color = cell[sy * TILE + sx]
            out.append(color if color[3] >= 128 else grass[py * TILE + px])
    return out


def placed_animations(map_data, animations):
    """Animations whose defining tile id is actually placed. Later frames alone stay static."""
    used = {}
    for row in map_data["tiles"]:
        for tile_id, hflip, vflip in row:
            if tile_id in animations and tile_id not in used:
                used[tile_id] = animations[tile_id]
            if hflip or vflip:
                # The shared character slots below assume the placed cells are unflipped.
                if tile_id in animations and (hflip or vflip):
                    raise ValueError(f"animated tile {tile_id} is placed with a flip; that needs its own frames")
    if not used:
        raise ValueError("field map places no tileset animation")
    lengths = {len(frames) for frames in used.values()}
    durations = {duration for frames in used.values() for _, duration in frames}
    if len(lengths) != 1 or len(durations) != 1:
        raise ValueError(
            f"placed tileset animations disagree: lengths {sorted(lengths)}, durations {sorted(durations)}"
        )
    return used


def bake_tiles(width, height, rgba, extra_colors=(), skip=frozenset()):
    colors = sorted({tuple(pixel[:3]) for pixel in rgba if pixel[3] >= 128} | set(extra_colors))
    if len(colors) > 255:
        raise ValueError(f"scene uses {len(colors)} opaque colors; 8bpp BG allows at most 255 plus transparency")
    palette = [(0, 0, 0)] + colors
    lookup = {color: i + 1 for i, color in enumerate(colors)}
    chr_tiles = []
    tile_ids = {}
    map_entries = []
    for tile_y in range(0, height, 8):
        for tile_x in range(0, width, 8):
            if (tile_x // 8, tile_y // 8) in skip:
                map_entries.append(0)
                continue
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
    return chr_data, map_data, pal_data, len(chr_tiles), len(colors), lookup


# Human-Worker-Cyan.png is 24 columns by 8 rows of 32x32.
# Rows are the eight directions, clockwise from south: S SE E NE N NW W SW.
# Columns 0 and 2 are the two walk strides. Column 1 is the standing pose and
# column 3 repeats it, which is the walk cycle Shade added for RPG Maker.
# Order matches facing: down, up, right, left.
WALK_CELLS = ((0, 0), (2, 0), (0, 4), (2, 4), (0, 2), (2, 2), (0, 6), (2, 6))


# Corner materials from punyworld-overworld-tiles.tsx, Wang set "overworld".
# Grass, dirt, and sand are the ground. Everything else in that set blocks.
BLOCKING_CORNERS = {
    "cliff",
    "air",
    "trees",
    "river",
    "seawater-light",
    "seawater-medium",
    "seawater-deep",
    "cliff-transparent",
    "trees2",
}
TSX_PATH = Path(__file__).resolve().parents[1] / "assets" / "PUNY_WORLD_v1" / "Tiled" / "punyworld-overworld-tiles.tsx"


def load_terrain(tsx_path=TSX_PATH):
    """Tile id to ('corner', names) or ('edge', names), plus animation-frame aliases."""
    import xml.etree.ElementTree as ET

    root = ET.parse(tsx_path).getroot()
    frame_base = {}
    for tile in root.findall("tile"):
        animation = tile.find("animation")
        if animation is None:
            continue
        base = int(tile.attrib["id"])
        for frame in animation.findall("frame"):
            frame_base[int(frame.attrib["tileid"])] = base
    terrain = {}
    for wangset in root.iter("wangset"):
        names = ["none"] + [color.attrib["name"] for color in wangset.findall("wangcolor")]
        kind = wangset.attrib.get("type")
        for wangtile in wangset.findall("wangtile"):
            parts = [int(part) for part in wangtile.attrib["wangid"].split(",")]
            if kind == "corner":
                # Tiled order is top, top-right, right, bottom-right, bottom, bottom-left, left, top-left.
                chosen = [names[parts[index]] for index in (1, 3, 5, 7)]
            else:
                chosen = [names[parts[index]] for index in (0, 2, 4, 6)]
            terrain[int(wangtile.attrib["tileid"])] = (kind, chosen)
    return terrain, frame_base


def ground_fill(pixels):
    """A fully painted grass or sand cell that the Wang set does not list."""
    opaque = [pixel for pixel in pixels if pixel[3] >= 128]
    if len(opaque) != TILE * TILE:
        return False
    red = sum(pixel[0] for pixel in opaque) // len(opaque)
    green = sum(pixel[1] for pixel in opaque) // len(opaque)
    blue = sum(pixel[2] for pixel in opaque) // len(opaque)
    return green > blue + 40 and red > 90 and blue < 110


def terrain_blocks(kind, names):
    if kind == "edge":
        # "water-paths" is the animated river autotile. Dirt and sand paths are ground.
        return "water-paths" in names
    blocking = sum(name in BLOCKING_CORNERS for name in names)
    return blocking >= 3


def collision_bytes(atlas, atlas_w, map_data, terrain, frame_base):
    columns = atlas_w // TILE
    out = bytearray()
    for row in map_data["tiles"]:
        for tile_id, _hflip, _vflip in row:
            looked = terrain.get(tile_id)
            if looked is None:
                looked = terrain.get(frame_base.get(tile_id, tile_id))
            if looked is not None:
                out.append(1 if terrain_blocks(*looked) else 0)
                continue
            cell = tile_image(atlas, tile_id, columns, atlas, atlas_w, 0, 0)
            # The wooden bridge (tile 848) is not in either Wang set. It is a floor.
            if tile_id == 848:
                out.append(0)
                continue
            # Buildings, trees, and trunks are the cells the Wang sets leave out.
            # A full grass-colored fill stays open. A sparse decal stays open.
            opaque = sum(pixel[3] >= 128 for pixel in cell)
            out.append(0 if ground_fill(cell) or opaque < 48 else 1)
    return bytes(out)


def bake_actor(source, cells=WALK_CELLS):
    width, height, pixels = pack_sprites.read_png(source)
    # Puny Characters uses 32x32 animation cells with a 16x16 sprite centered
    # inside each cell. Crop the complete pose for the SNES OBJ.
    cell = 32
    if width < cell or height < cell:
        raise ValueError("actor sheet has no 32x32 animation cell")
    x0 = (cell - 16) // 2
    y0 = (cell - 16) // 2
    first = [pixels[y * width + x] for y in range(y0, y0 + 16) for x in range(x0, x0 + 16)]
    colors = sorted({tuple(pixel[:3]) for pixel in first if pixel[3] >= 128})
    if len(colors) > 15:
        raise ValueError(f"first walk pose uses {len(colors)} colors; SNES OBJ 4bpp allows 15 plus transparency")
    lookup = {color: i + 1 for i, color in enumerate(colors)}

    def nearest(rgb):
        known = lookup.get(rgb)
        if known is not None:
            return known
        best = min(colors, key=lambda color: sum((a - b) * (a - b) for a, b in zip(color, rgb)))
        return lookup[best]

    chr_data = bytearray(32 * 32)
    preview = bytearray()
    if len(cells) > 8:
        raise ValueError(f"actor has {len(cells)} frames; the 32-tile OBJ block holds 8")
    for frame, (col, row) in enumerate(cells):
        x0 = col * cell + (cell - 16) // 2
        y0 = row * cell + (cell - 16) // 2
        if x0 + 16 > width or y0 + 16 > height:
            raise ValueError(f"walk cell {(col, row)} is outside the actor sheet")
        crop = [pixels[(y0 + y) * width + x0 + x] for y in range(16) for x in range(16)]
        indices = [0 if pixel[3] < 128 else nearest(tuple(pixel[:3])) for pixel in crop]
        if frame == 0:
            color_map = {0: (0, 0, 0), **{i + 1: color for i, color in enumerate(colors)}}
            for index in indices:
                preview.extend(color_map[index])
        name = frame * 2
        for tile_y, tile_x, tile_id in ((0, 0, name), (0, 8, name + 1), (8, 0, name + 16), (8, 8, name + 17)):
            tile = [indices[(tile_y + y) * 16 + tile_x + x] for y in range(8) for x in range(8)]
            planar = bytearray(32)
            for y in range(8):
                for x in range(8):
                    color = tile[y * 8 + x]
                    mask = 0x80 >> x
                    for plane in range(4):
                        if color & (1 << plane):
                            planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
            chr_data[tile_id * 32:tile_id * 32 + 32] = planar
    palette = [(0, 0, 0)] + colors + [(0, 0, 0)] * (15 - len(colors))
    pal_data = b"".join(struct.pack("<H", snes_color(color)) for color in palette)
    return bytes(chr_data), pal_data, bytes(preview), len(colors), colors


def stamp_frames(chr_data, source, cells, colors, start_frame):
    """Write more poses into an 8-frame block using a palette that is already built.

    The indices match that palette, so a walker swing can live in the peon
    block and still be drawn with the walker colors.
    """
    width, height, pixels = pack_sprites.read_png(source)
    data = bytearray(chr_data)
    cell = 32
    lookup = {color: i + 1 for i, color in enumerate(colors)}

    def nearest(rgb):
        known = lookup.get(rgb)
        if known is not None:
            return known
        best = min(colors, key=lambda color: sum((a - b) * (a - b) for a, b in zip(color, rgb)))
        return lookup[best]

    for offset, (col, row) in enumerate(cells):
        frame = start_frame + offset
        if frame > 7:
            raise ValueError("an actor block holds 8 frames")
        x0 = col * cell + (cell - 16) // 2
        y0 = row * cell + (cell - 16) // 2
        if x0 + 16 > width or y0 + 16 > height:
            raise ValueError(f"pose {(col, row)} is outside the actor sheet")
        crop = [pixels[(y0 + y) * width + x0 + x] for y in range(16) for x in range(16)]
        indices = [0 if pixel[3] < 128 else nearest(tuple(pixel[:3])) for pixel in crop]
        name = frame * 2
        for tile_y, tile_x, tile_id in ((0, 0, name), (0, 8, name + 1), (8, 0, name + 16), (8, 8, name + 17)):
            tile = [indices[(tile_y + y) * 16 + tile_x + x] for y in range(8) for x in range(8)]
            planar = bytearray(32)
            for y in range(8):
                for x in range(8):
                    color = tile[y * 8 + x]
                    mask = 0x80 >> x
                    for plane in range(4):
                        if color & (1 << plane):
                            planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
            data[tile_id * 32:tile_id * 32 + 32] = planar
    return bytes(data)


# West stand, windup, strike, the raised sword (sixth cell across, third down),
# and the sheet's last, prone defeat pose. Keep the same cells for all four.
PARTY_CELLS = ((1, 6), (4, 6), (7, 6), (5, 2), (23, 6))
# First 16-aligned OBJ slot after the gauge tiles. Each party member owns a
# row-pair: five poses across, bottoms sixteen tiles later.
PARTY_BASES = (224, 256, 288, 320)


def _planar_tile(indices):
    planar = bytearray(32)
    for y in range(8):
        for x in range(8):
            color = indices[y * 8 + x]
            mask = 0x80 >> x
            for plane in range(4):
                if color & (1 << plane):
                    planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
    return planar


def bake_party(sheets, cells=PARTY_CELLS):
    """Battle poses for all party members, on one shared OBJ palette.

    Active fighters and reserves share OBJ palette 5. Each pose is a 16x16 sprite, so the top pair of tiles
    and the bottom pair live sixteen tile names apart. Each hero has two strips of ten tiles, top then bottom.
    """
    import pack_battle

    crops = []
    counts = {}
    for source in sheets:
        width, _height, pixels = pack_sprites.read_png(source)
        sheet = []
        for frame, (col, row) in enumerate(cells):
            x0 = col * 32 + 8
            y0 = row * 32 + 8
            if x0 + 16 > width or y0 + 16 > len(pixels) // width:
                raise ValueError(f"pose {(col, row)} is outside {source.name}")
            crop = [pixels[(y0 + y) * width + x0 + x] for y in range(16) for x in range(16)]
            if frame == 3:
                # The authored raised-sword cell faces east; battle party
                # sprites face west, so mirror just this celebration pose.
                crop = [crop[y * 16 + x] for y in range(16) for x in range(15, -1, -1)]
            sheet.append(crop)
            for pixel in crop:
                if pixel[3] < 128:
                    continue
                color = tuple(channel >> 3 for channel in pixel[:3])
                counts[color] = counts.get(color, 0) + 1
        crops.append(sheet)
    colors = list(counts)
    reps = pack_battle.median_cut(colors, [counts[color] for color in colors], 15)
    if len(reps) > 15:
        raise ValueError(f"party palette needs {len(reps)} colors")

    # LevelArrowTile in battle.asm uses OBJ palette 5, indices 2 and 3.
    # Keep the original outline and orange even as recruits change median cut.
    outline, orange = (0, 0, 0), (30, 21, 10)
    others = [color for color in reps if color not in (outline, orange)]
    if len(others) > 13:
        colors = [color for color in counts if color not in (outline, orange)]
        others = pack_battle.median_cut(colors, [counts[color] for color in colors], 13)
    reps = [others[0] if others else outline, outline, orange, *others[1:]]

    def nearest(rgb):
        posted = tuple(channel >> 3 for channel in rgb)
        best_index = 0
        best_distance = 1 << 30
        for index, rep in enumerate(reps):
            distance = sum((posted[axis] - rep[axis]) ** 2 for axis in range(3))
            if distance < best_distance:
                best_distance = distance
                best_index = index
        return best_index + 1

    strips = []
    for sheet in crops:
        top = bytearray()
        bottom = bytearray()
        for crop in sheet:
            indices = [0 if pixel[3] < 128 else nearest(tuple(pixel[:3])) for pixel in crop]
            for tile_y, tile_x, dest in ((0, 0, top), (0, 8, top), (8, 0, bottom), (8, 8, bottom)):
                tile = [indices[(tile_y + y) * 16 + tile_x + x] for y in range(8) for x in range(8)]
                dest.extend(_planar_tile(tile))
        if len(top) != len(cells) * 64 or len(bottom) != len(cells) * 64:
            raise ValueError("a party strip is not five 16x16 poses")
        strips.append(bytes(top))
        strips.append(bytes(bottom))
    palette = [(0, 0, 0)] + [(channel << 3 for channel in rep) for rep in reps]
    palette.extend([(0, 0, 0)] * (16 - len(palette)))
    pal_data = b"".join(struct.pack("<H", snes_color(color)) for color in palette[:16])
    return b"".join(strips), pal_data


def snes_word_index(tile_x, tile_y):
    return (
        (tile_y // 32) * 2048
        + (tile_x // 32) * 1024
        + (tile_y % 32) * 32
        + (tile_x % 32)
    )


def cell_tiles(cell, lookup):
    tiles = []
    for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
        tiles.append(tuple(
            0 if cell[(dy * 8 + y) * TILE + dx * 8 + x][3] < 128
            else lookup[tuple(cell[(dy * 8 + y) * TILE + dx * 8 + x][:3])]
            for y in range(8) for x in range(8)
        ))
    return tiles


def write_asm(path, out, map_width, map_height, chr_count, color_count, anim):
    tilemap_width, tilemap_height = map_width * 2, map_height * 2
    frame_count = anim["frames"]
    anim_bytes = anim["bytes"]
    frame_0_offset = anim["frame0_offset"]
    # `.dl` stored the bank as 0 under this slot setup, so the DMA read bank 0
    # and painted the river with unrelated bytes. The low word and `:bank` match
    # the form UploadField already uses.
    def source_line(index):
        if index == 0:
            return f"\t.dw FieldTiles+{frame_0_offset}\n\t.db :FieldTiles\n"
        return f"\t.dw FieldAnimChr+{(index - 1) * anim_bytes}\n\t.db :FieldAnimChr\n"

    sources = "".join(source_line(index) for index in range(frame_count))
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
        f".define FIELD_ANIM_HOLD {anim['hold']}\n"
        f".define FIELD_ANIM_FRAMES {frame_count}\n"
        f".define FIELD_ANIM_BYTES {anim_bytes}\n"
        f".define FIELD_ANIM_VRAM ${anim['vram']:04X}\n"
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
        "FieldActorPaletteEnd:\n"
        "FieldCollision:\n"
        f'\t.incbin "{(out / "field.col").resolve().as_posix()}"\n'
        "FieldCollisionEnd:\n"
        "FieldAnimChr:\n"
        f'\t.incbin "{(out / "field-anim.chr").resolve().as_posix()}"\n'
        "FieldAnimChrEnd:\n"
        "FieldAnimSrc:\n"
        + sources,
        encoding="ascii",
    )


def pack_field(out, source_map=SOURCE_MAP, definitions=None):
    out.mkdir(parents=True, exist_ok=True)
    width, height, rgba, atlas_path = compose_overworld(SOURCE_ATLAS, source_map, definitions)
    map_w, map_h = width // TILE, height // TILE
    map_json = resolve_grid(json.loads(source_map.read_text(encoding="utf-8")), "Overworld", definitions)
    atlas_w, _atlas_h, atlas = pack_sprites.read_png(SOURCE_ATLAS)
    terrain, frame_base = load_terrain()
    collision = collision_bytes(atlas, atlas_w, map_json, terrain, frame_base)
    if len(collision) != map_w * map_h:
        raise ValueError("collision grid does not match the logical map")
    animations = placed_animations(map_json, load_animations())
    duration_ms = next(duration for frames in animations.values() for _, duration in frames)
    frame_count = len(next(iter(animations.values())))
    # NTSC is 60 frames per second. The tileset duration is in milliseconds.
    hold = max(1, (duration_ms * 60 + 500) // 1000)
    extra_colors = set()
    for frames in animations.values():
        for frame_id, _duration in frames:
            for pixel in render_cell(atlas, atlas_w, frame_id):
                if pixel[3] >= 128:
                    extra_colors.add(tuple(pixel[:3]))
    skip = set()
    first_cell = {}
    for map_y, row in enumerate(map_json["tiles"]):
        for map_x, (tile_id, _hflip, _vflip) in enumerate(row):
            if tile_id not in animations:
                continue
            first_cell.setdefault(tile_id, (map_x, map_y))
            for dy in (0, 1):
                for dx in (0, 1):
                    skip.add((map_x * 2 + dx, map_y * 2 + dy))
    chr_data, map_data, pal_data, chr_count, color_count, lookup = bake_tiles(
        width, height, rgba, extra_colors, skip
    )
    order = sorted(animations)
    frame_bytes = []
    for frame_index in range(frame_count):
        block = bytearray()
        for tile_id in order:
            if frame_index == 0:
                map_x, map_y = first_cell[tile_id]
                cell = [
                    rgba[(map_y * TILE + py) * width + map_x * TILE + px]
                    for py in range(TILE) for px in range(TILE)
                ]
            else:
                cell = render_cell(atlas, atlas_w, animations[tile_id][frame_index][0])
            for tile in cell_tiles(cell, lookup):
                block += encode_8bpp_tile(tile)
        frame_bytes.append(bytes(block))
    if any(len(block) != len(frame_bytes[0]) for block in frame_bytes):
        raise ValueError("tileset animation frames do not encode to the same size")
    base_index = chr_count
    chr_data += frame_bytes[0]
    chr_count += len(frame_bytes[0]) // 64
    if chr_count > 1024:
        raise ValueError(f"field needs {chr_count} characters; 8bpp SNES BG limit is 1024")
    map_data = bytearray(map_data)
    for map_y, row in enumerate(map_json["tiles"]):
        for map_x, (tile_id, _hflip, _vflip) in enumerate(row):
            if tile_id not in animations:
                continue
            slot = base_index + order.index(tile_id) * 4
            for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
                word = snes_word_index(map_x * 2 + dx, map_y * 2 + dy)
                struct.pack_into("<H", map_data, word * 2, slot + dy * 2 + dx)
    map_data = bytes(map_data)
    anim_blob = b"".join(frame_bytes[1:])
    anim = {
        "frames": frame_count,
        "bytes": len(frame_bytes[0]),
        "frame0_offset": base_index * 64,
        "hold": hold,
        "vram": 0x1000 + base_index * 32,
        "ids": order,
        "duration_ms": duration_ms,
    }
    if len(chr_data) + len(map_data) + len(pal_data) > 48 * 1024:
        raise ValueError(
            f"field chunk needs {len(chr_data) + len(map_data) + len(pal_data)} bytes; target 48 KiB to leave VRAM for UI"
        )
    if 0x1000 + len(chr_data) // 2 > 0x4000:
        raise ValueError("field characters would overwrite the sprite characters at VRAM $4000")

    (out / "field.chr").write_bytes(chr_data)
    (out / "field.map").write_bytes(map_data)
    (out / "field.pal").write_bytes(pal_data)
    (out / "field.col").write_bytes(collision)
    (out / "field-anim.chr").write_bytes(anim_blob)
    actor_chr, actor_pal, actor_preview, actor_colors, _actor_list = bake_actor(SOURCE_ACTOR)
    (out / "field-actor.chr").write_bytes(actor_chr)
    (out / "field-actor.pal").write_bytes(actor_pal)
    pack_logo.write_png(out / "field-actor-preview.png", 16, 16, actor_preview)
    write_asm(out / "field-assets.inc", out, map_w, map_h, chr_count, color_count, anim)
    rgb = bytearray()
    for r, g, b, a in rgba:
        rgb.extend((r, g, b) if a >= 128 else (0, 0, 0))
    pack_logo.write_png(out / "field-preview.png", width, height, bytes(rgb))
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
        "solid_cells": collision.count(1),
        "animation": {
            "tile_ids": anim["ids"],
            "frames": anim["frames"],
            "duration_ms": anim["duration_ms"],
            "hold_frames": anim["hold"],
            "bytes_per_frame": anim["bytes"],
        },
    }
    (out / "field-assets.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"field chunk {width}x{height}px, {chr_count} unique 8x8 tiles, {color_count} colors, {len(chr_data)} CHR bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    pack_field(parser.parse_args().out)


if __name__ == "__main__":
    main()
