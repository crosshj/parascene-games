#!/usr/bin/env python3
"""Veyrwood town from the authored layout in assets/veyrwood-town.json.

The picture is the plan, nearest-neighbor down to the 32x30 field, with the
saved stamps blitted on top. Collision is the 16x16 grid: plan walls are solid,
path stamps reopen the gates, a building's full cells are solid, and the right
8px shadow stays open. Props stay open. Kael's house is the far upper-left
cottage. He stands on the path cell south of its door.

Battles start on the forest, so this map is not held to the Mode 7 byte limit.
It still has to fit in the field's 640 characters and the 160 BG colors.
"""
import json
import struct
from tile_sheets import SHEETS, TOWN_SIGNS, object_cells
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "runner" / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_field_assets
import pack_sprites

ROOT = Path(__file__).resolve().parents[1]
TILE = 16
WIDTH = 32
HEIGHT = 30
MAP_W = WIDTH * TILE
MAP_H = HEIGHT * TILE
# Screen cells. The house occupies rows 0-2 at columns 2-4. The door column
# is 3, so the solid face is (3, 2) and the path in front of it is (3, 3).
KAEL = (3, 2)
SPAWN = (3, 3)
# Feet are an 8x4 box at (player + 4, player + 11). This origin keeps that
# box inside the spawn cell, and facing up names the kael cell.
SPAWN_AT = (SPAWN[0] * TILE, SPAWN[1] * TILE + 1)
WELL = (1, 12)
# Open grass east of the well. The chamber stair returns here.
WELL_RETURN = (2, 12)
GATE = ((15, 29), (16, 29))
GATE_INSIDE = ((15, 28), (16, 28))
# Stair check walks off the well warp onto these town cells.
STAIR_LANDINGS = ((2, 11), (2, 13), (3, 12))
BG_COLORS = 160
BG_TILES = 640
# Puny tiles that are road, not props or towers. A stamp of one of these
# reopens the cell under its center.
PATH_TILES = {(8, 1), (10, 2), (12, 2), (11, 2), (5, 3), (16, 1), (10, 0), (12, 0), (10, 1), (12, 1)}
WELL_TILE = (4, 30)

def quantize(rgb):
    return tuple(channel & 0xF8 for channel in rgb[:3])


class Sheets:
    def __init__(self):
        self._cache = {}

    def get(self, sheet):
        image = self._cache.get(sheet)
        if image is None:
            width, height, pixels = pack_sprites.read_png(ROOT / SHEETS[sheet]["path"])
            image = (width, height, pixels)
            self._cache[sheet] = image
        return image


def composite(stamps, sheets):
    """512x480 RGB plus a mask of pixels that came from a building sheet."""
    plan_w, plan_h, plan = pack_sprites.read_png(ROOT / "docs" / "veyrwood-town-plan.png")
    if plan_w != MAP_W * 4 or plan_h != MAP_H * 4:
        raise ValueError(f"town plan is {plan_w}x{plan_h}; expected {MAP_W * 4}x{MAP_H * 4}")
    image = [(0, 0, 0)] * (MAP_W * MAP_H)
    building = bytearray(MAP_W * MAP_H)
    for y in range(MAP_H):
        src_row = y * 4 * plan_w
        dst = y * MAP_W
        for x in range(MAP_W):
            image[dst + x] = plan[src_row + x * 4][:3]
    for stamp in stamps:
        width, _height, pixels = sheets.get(stamp["sheet"])
        is_building = stamp["sheet"] == "FF1"
        for y in range(stamp["h"]):
            dy = stamp["y"] + y
            if not 0 <= dy < MAP_H:
                continue
            sy = stamp["sy"] + (stamp["h"]-1-y if stamp.get("flipY") else y)
            for x in range(stamp["w"]):
                dx = stamp["x"] + x
                if not 0 <= dx < MAP_W:
                    continue
                sx = stamp["sx"] + (stamp["w"]-1-x if stamp.get("flipX") else x)
                pixel = pixels[sy * width + sx]
                if pixel[3] < 128:
                    continue
                image[dy * MAP_W + dx] = pixel[:3]
                if is_building:
                    building[dy * MAP_W + dx] = 1
    return image, building


def _kind(rgb):
    red, green, blue = rgb
    if green > red + 20 and green > blue + 40:
        return "grass"
    if red > 150 and red > blue + 30 and green > 120 and abs(red - green) < 50:
        return "road"
    return "stone"


def plan_walls():
    plan_w, _plan_h, plan = pack_sprites.read_png(ROOT / "docs" / "veyrwood-town-plan.png")
    walls = [[False] * WIDTH for _ in range(HEIGHT)]
    for cy in range(HEIGHT):
        for cx in range(WIDTH):
            counts = Counter()
            x0 = cx * TILE * 4
            y0 = cy * TILE * 4
            for y in range(y0, y0 + TILE * 4, 4):
                row = y * plan_w
                for x in range(x0, x0 + TILE * 4, 4):
                    counts[_kind(plan[row + x][:3])] += 1
            walls[cy][cx] = counts.most_common(1)[0][0] == "stone"
    return walls


def _cell_covered(x, y, w, h, cx, cy):
    return x <= cx * TILE and x + w >= (cx + 1) * TILE and y <= cy * TILE and y + h >= (cy + 1) * TILE


HALF_CODES = {0b0011: 2, 0b1100: 4, 0b0101: 6, 0b1010: 8}


def building_subtile(buildings, grid):
    """Return half-cell collision flags (bits 1..3) for 8px-offset building edges."""
    quads = {}
    for stamp in buildings:
        box_w = stamp["w"] if stamp["style"] == "garden" else stamp["w"] - 8
        x0, y0 = stamp["x"], stamp["y"]
        x1, y1 = x0 + box_w, y0 + stamp["h"]
        for cy in range(max(0, y0 // TILE), min(HEIGHT, (y1 + TILE - 1) // TILE)):
            for cx in range(max(0, x0 // TILE), min(WIDTH, (x1 + TILE - 1) // TILE)):
                if not _open(grid, cx, cy):
                    continue
                ox0 = max(x0, cx * TILE) - cx * TILE
                ox1 = min(x1, (cx + 1) * TILE) - cx * TILE
                oy0 = max(y0, cy * TILE) - cy * TILE
                oy1 = min(y1, (cy + 1) * TILE) - cy * TILE
                mask = quads.get((cx, cy), 0)
                if ox0 < 8 and oy0 < 8:
                    mask |= 1
                if ox1 > 8 and oy0 < 8:
                    mask |= 2
                if ox0 < 8 and oy1 > 8:
                    mask |= 4
                if ox1 > 8 and oy1 > 8:
                    mask |= 8
                quads[cx, cy] = mask
    return {pos: HALF_CODES.get(mask, 1) for pos, mask in quads.items() if mask}


def _covers_center(stamp, cx, cy):
    px = cx * TILE + TILE // 2
    py = cy * TILE + TILE // 2
    return stamp["x"] <= px < stamp["x"] + stamp["w"] and stamp["y"] <= py < stamp["y"] + stamp["h"]


def collision_grid(stamps, buildings, services):
    solid = plan_walls()
    for cy in range(HEIGHT):
        for cx in range(WIDTH):
            for stamp in stamps:
                if stamp["sheet"] != "puny":
                    continue
                tile = (stamp["sx"] // TILE, stamp["sy"] // TILE)
                if tile in PATH_TILES and _covers_center(stamp, cx, cy):
                    solid[cy][cx] = False
                    break
    # Painted roads can remain underneath a repaired wall. Only the south
    # gate connects town to the outside, regardless of buried path stamps.
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if x in (0, WIDTH - 1) or y in (0, HEIGHT - 1):
                solid[y][x] = (x, y) not in GATE
    for stamp in buildings:
        # The right 8px is the ground shadow. That cell stays walkable.
        box_w = stamp["w"] if stamp["style"] == "garden" else stamp["w"] - 8
        for cy in range(HEIGHT):
            for cx in range(WIDTH):
                overlaps_x = stamp["x"] < (cx + 1) * TILE and stamp["x"] + box_w > cx * TILE
                if overlaps_x and _cell_covered(stamp["x"], stamp["y"], box_w, stamp["h"], cx, cy):
                    solid[cy][cx] = True
    for x, y in services.values():
        if solid[y][x]:
            raise ValueError(f"town service at {(x, y)} overlaps a building or wall")
        solid[y][x] = True
    kael_x, kael_y = KAEL
    if not solid[kael_y][kael_x]:
        raise ValueError("Kael's house does not cover its door cell")
    spawn_x, spawn_y = SPAWN
    if solid[spawn_y][spawn_x]:
        raise ValueError("Kael's spawn cell is solid")
    for cx, cy in GATE + GATE_INSIDE + (WELL_RETURN,) + STAIR_LANDINGS:
        if solid[cy][cx]:
            raise ValueError(f"town cell {(cx, cy)} has to stay open")
    grid = [["keepn" if solid[y][x] else "G" for x in range(WIDTH)] for y in range(HEIGHT)]
    grid[kael_y][kael_x] = "kael"
    _connected(grid)
    return grid


def _open(grid, x, y):
    return 0 <= x < WIDTH and 0 <= y < HEIGHT and grid[y][x] not in ("keepn", "kael")


def _connected(grid, doors=()):
    start = SPAWN
    if not _open(grid, *start):
        raise ValueError("spawn is walled in")
    seen = {start}
    wave = [start]
    while wave:
        x, y = wave.pop()
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if (nx, ny) in seen or not _open(grid, nx, ny):
                continue
            seen.add((nx, ny))
            wave.append((nx, ny))
    needed = GATE + GATE_INSIDE + (WELL_RETURN,) + STAIR_LANDINGS + tuple(doors)
    missing = [cell for cell in needed if cell not in seen]
    if missing:
        raise ValueError(f"town path does not reach {missing}")


def _reduce(colors, protected, limit):
    """Merge nearest colors until `limit` remain. Building colors go last."""
    palette = set(colors)
    protected = {color for color in protected if color in palette}
    alias = {}

    def resolve(color):
        seen = set()
        while color in alias:
            if color in seen:
                break
            seen.add(color)
            color = alias[color]
        return color

    while len(palette) > limit:
        items = list(palette)
        best = None
        best_d = None
        both_protected = True
        for index, left in enumerate(items):
            for right in items[index + 1:]:
                guarded = left in protected and right in protected
                if guarded and not both_protected:
                    continue
                dist = sum((a - b) * (a - b) for a, b in zip(left, right))
                if best_d is None or (not guarded and both_protected) or dist < best_d:
                    if guarded and not both_protected:
                        continue
                    best = (left, right)
                    best_d = dist
                    both_protected = guarded
        if best is None:
            raise ValueError("town palette cannot be reduced")
        left, right = best
        if left in protected and right not in protected:
            drop, keep = right, left
        elif right in protected and left not in protected:
            drop, keep = left, right
        else:
            drop, keep = right, left
        alias[drop] = keep
        palette.remove(drop)
        protected.discard(drop)
    return {color: resolve(color) for color in colors}


def _snes_word(tile_x, tile_y):
    return (
        (tile_y // 32) * 2048
        + (tile_x // 32) * 1024
        + (tile_y % 32) * 32
        + (tile_x % 32)
    )


def pack_graphics(image, building, extra_tiles):
    used = Counter(quantize(pixel) for pixel in image)
    used.update(quantize(pixel) for tile in extra_tiles for pixel in tile)
    protected = {quantize(pixel) for pixel, flag in zip(image, building) if flag}
    protected.discard((0, 0, 0))
    # Index 0 is black, including the nametable border. 159 colors remain
    # before the menu palettes at CGRAM 160.
    reduced = _reduce(set(used) - {(0, 0, 0)}, protected, BG_COLORS - 1)
    palette = [(0, 0, 0)] + sorted(reduced[color] for color in reduced)
    # sorted() of the values can repeat after merges. Unique, stable order.
    seen = []
    for color in palette:
        if color not in seen:
            seen.append(color)
    if len(seen) > BG_COLORS:
        raise ValueError(f"town palette is {len(seen)} colors; menu palettes start at {BG_COLORS}")
    lookup = {color: index for index, color in enumerate(seen)}
    remap = {color: lookup[reduced.get(color, color)] for color in used}
    remap[(0, 0, 0)] = 0
    indexed = bytearray(MAP_W * MAP_H)
    for index, pixel in enumerate(image):
        indexed[index] = remap[quantize(pixel)]
    border = tuple([0] * 64)
    tiles = {border: 0}
    ordered = [border]
    tilemap = bytearray(64 * 64 * 2)

    def block(char_x, char_y):
        pixels = []
        x0 = char_x * 8
        y0 = char_y * 8
        for y in range(8):
            row = (y0 + y) * MAP_W + x0
            pixels.extend(indexed[row:row + 8])
        return tuple(pixels)

    for char_y in range(HEIGHT * 2):
        for char_x in range(WIDTH * 2):
            blob = block(char_x, char_y)
            index = tiles.get(blob)
            if index is None:
                index = len(ordered)
                if index >= BG_TILES:
                    raise ValueError(f"town needs more than {BG_TILES} characters")
                tiles[blob] = index
                ordered.append(blob)
            struct.pack_into("<H", tilemap, _snes_word(char_x, char_y) * 2, index)
    # Append service signs and lit lamps using the same town palette.
    for tile in extra_tiles:
        for top in (0, 8):
            for left in (0, 8):
                ordered.append(tuple(remap[quantize(tile[y * TILE + x])]
                                     for y in range(top, top + 8) for x in range(left, left + 8)))
    if len(ordered) > BG_TILES:
        raise ValueError(f"town needs {len(ordered)} characters; VRAM allows {BG_TILES}")
    chr_bytes = b"".join(pack_field_assets.encode_8bpp_tile(tile) for tile in ordered)
    if len(chr_bytes) != len(ordered) * 64:
        raise ValueError("town character bytes do not match the tile count")
    pal = b"".join(struct.pack("<H", pack_field_assets.snes_color(color)) for color in seen)
    pal += bytes(512 - len(pal))
    return bytes(tilemap), chr_bytes, pal, len(ordered), len(seen)


def town_stamps(layout, sheets):
    """Expand the ordered FF1 tile layer for the shared pixel compositor."""
    for layer in layout["stamps"]:
        if "cells" in layer:
            for stamp in object_cells(layer):
                stamp["x"] += layer["x"]
                stamp["y"] += layer["y"]
                yield stamp
            continue
        if layer["sheet"] != "FF1":
            yield layer
            continue
        width, height, _ = sheets.get("FF1")
        cols = width // 8
        rows = layer["tiles"]
        if len(rows) != MAP_H // 8 or any(len(row) != MAP_W // 8 for row in rows):
            raise ValueError("FF1 tilemap dimensions do not match Veyrwood")
        for y, row in enumerate(rows):
            for x, tile in enumerate(row):
                if type(tile) is not int or not -1 <= tile < cols * (height // 8):
                    raise ValueError(f"Invalid FF1 tile at {(x, y)}")
                if tile >= 0:
                    yield dict(sheet="FF1", sx=tile % cols * 8, sy=tile // cols * 8,
                               x=x * 8, y=y * 8, w=8, h=8)


# Authored 16px field icons. Dots leave the underlying ground intact.
FESTIVAL_COLORS = dict(k=(48, 24, 32), b=(136, 64, 32), o=(224, 120, 40),
                       y=(248, 208, 88), w=(248, 248, 192), t=(40, 104, 120))
BRAM = (
    ".....kkkkkk.....", "....kboooobk....", "...kboyyyyobk...",
    "...kttkwwkttk...", "...kyykyykyyk...", "...kbbbbbbbbk...",
    "...kokwyywkok...", "...kobkyykbok...", "....koyyyook....",
    "..kkkboooobkkk..", ".kttkkboobkkttk.", ".kyyktybbytkyyk.",
    "..kkkttttttkkk..", "....kbbkkbbk....", "...kbbbkkbbbk...", "...kkkk..kkkk...")
LIO = (
    "................", "................", ".....kkkkkk.....", "....kttttttkk...",
    "...kttttttttkyk.", "...ktyyyttyyko..", "...ktykyyykyk...", "....kyyyoyyk....",
    ".....kooyok.....", "....koyyyook....", "...kykttttkyk...", "....kktyytkk....",
    ".....kttttk.....", ".....kbbbbk.....", ".....kbkkbk.....", "....kkk..kkk....")
ELDER = (
    ".....kkkkkk.....", "....kwwwwwwk....", "...kwwyyyywwk...", "...kwyyyyyywk...",
    "...kwykyykywk...", "...kwywwwwywk.k.", "....kwwbbwwk.kok", "....ktwwwwtk..k.",
    "...kttkwwkttkkb.", "..ktttykkyttkyk.", "..kykttyyttkk.b.", "...ktttyytttk.b.",
    "...ktttyytttk.b.", "...kttyyyyttk.b.", "...kkkkkkkkkk.b.", "....kkk..kkk..k.")
YARD = (
    "......kkkk......", ".....kyyyyk.....", ".....kykkyk.....", ".....koyyok.....",
    "......kbbk......", ".kkkkkkkkkkkkkk.", "kbbbooyyyyoobbbk", ".kkkkoyyyookkkk.",
    "....kyyttyyk....", "....koyyyyok....", ".....kkkkkk.....", ".......bb.......",
    ".......bb.......", "......kbbk......", "....kkboobkk....", "...kkkkkkkkkk...")
FESTIVAL_ACTORS = dict(bram=BRAM, lio=LIO)
FESTIVAL_OBJECTS = tuple(FESTIVAL_ACTORS)
FESTIVAL_LAMPS = ("lamp0", "lamp1", "lamp2", "lamp3")

CRATE = (
    ".......w........", "......wyw.......", ".......w........", "..kkkkkkkkkkkk..",
    ".koyyyyyyyyyyok.", ".kobbbbbbbbbbok.", ".kkkkkkyykkkkkk.", ".kyoooywwyoooyk.",
    ".kyboookkooobyk.", ".kybboooooobbyk.", ".kybbbboobbbbyk.",
    ".kybboobboobbyk.", ".kyoobbbbooooyk.",
    ".koyyyyyyyyyyok.", "..kkkkkkkkkkkk..", "................")
LAMP = (
    "......kkkk......", ".....kb..bk.....", "....kkkkkkkk....", "...koyyyyyyok...",
    "..kbbbbbbbbbbk..", "..koyyyyyyyyok..", "..kywwyyyywwyk..", "..kywwwwwwwyyk..",
    "..kyywwwwwwyyk..", "..koyyyyyyyyok..", "...kboooooobk...", "....kkkkkkkk....",
    "......kbbk......", "......kyyk......", "......kook......", "......kkkk......")
# Same post, with the glass left dark until the festival is mended.
DARK_LAMP = (
    "......kkkk......", ".....kb..bk.....", "....kkkkkkkk....", "...kbbbbbbbbk...",
    "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..", "..kbkkkkkkkkbk..", "..kbkkkkkkkkbk..",
    "..kbkkkkkkkkbk..", "..kbbbbbbbbbbk..", "...kbbbbbbbbk...", "....kkkkkkkk....",
    "......kbbk......", "......kbbk......", "......kbbk......", "......kkkk......")


def paint_icon(image, cell, icon):
    x, y = cell
    for row, line in enumerate(icon):
        for col, pixel in enumerate(line):
            if pixel != ".":
                image[(y * TILE + row) * MAP_W + x * TILE + col] = FESTIVAL_COLORS[pixel]


def building_role(entry, obj):
    """Sign IDs always refer to native 16px FF1 cells, even on 8px cottages."""
    home = (entry["x"], entry["y"]) == (32, 8)
    if "sign" not in entry:
        return "kael" if home else entry.get("role", "house")
    sign = entry["sign"]
    if home or type(sign) is not int or sign not in TOWN_SIGNS or obj["sheet"] != "FF1":
        raise ValueError(f"Invalid shop sign on {entry['object']} at {entry['x']},{entry['y']}")
    return TOWN_SIGNS[sign]


def story_map(layout=None, definitions=None):
    sheets = Sheets()
    if layout is None:
        layout = json.loads((ROOT / "assets/veyrwood-town.json").read_text(encoding="utf-8"))
    if definitions is None:
        definitions = json.loads((ROOT / "assets/tile-objects.json").read_text(encoding="utf-8"))
    library = {obj["id"]: obj for obj in definitions if "id" in obj}
    layers = []
    buildings = list(layout.get("buildings", []))
    garden_door = None
    services = {}
    signs = []
    # Match the editor's mapLayers order, preserving paint order within each layer.
    def foreground(stamp):
        return "object" in stamp or (stamp.get("sheet") == "FF1" and "cells" in stamp)

    for entry in sorted(layout["stamps"], key=foreground):
        if "object" not in entry:
            layers.append(entry)
            continue
        obj = library.get(entry["object"])
        if obj is None:
            raise ValueError(f"Unknown town object {entry['object']}")
        size = obj.get("tileSize", SHEETS[obj["sheet"]]["size"])
        x, y = entry["x"], entry["y"]
        w, h = len(obj["cells"][0]) * size, len(obj["cells"]) * size
        if type(x) is not int or type(y) is not int or min(x,y) < 0 or x+w > MAP_W or y+h > MAP_H:
            raise ValueError(f"{obj['name']} is outside the town")
        layers.append(dict(obj, x=x, y=y))
        if "sign" in entry and "buildingStyle" not in obj:
            raise ValueError("Signs belong on buildings")
        if entry["object"] in ("shipping-bin", "job-board"):
            if entry["object"] in services or x % TILE or y % TILE or (w, h) != (TILE, TILE):
                raise ValueError(f"Place one {obj['name']} aligned to the 16px grid")
            services[entry["object"]] = (x // TILE, y // TILE)
        if entry["object"] == "garden":
            # The arch straddles two columns. Store the left approach cell.
            if garden_door is not None or (x + w // 2) % TILE or (y + h) % TILE:
                raise ValueError("Place one garden aligned to the 16px grid")
            garden_door = ((x + w // 2) // TILE - 1, (y + h) // TILE)
            buildings.append(dict(style="garden", x=x, y=y, w=w, h=h))
        if "buildingStyle" in obj:
            role = building_role(entry, obj)
            offset = 48 if obj["buildingStyle"].startswith("ff1-inn") else 16
            buildings.append(dict(style=obj["buildingStyle"], role=role, x=x, y=y, w=w, h=h))
            if "sign" in entry:
                signs.append(dict(sheet="FF1", tileSize=16, cells=[[entry["sign"]]],
                                  x=x + offset, y=y + h - 32))
    layers.extend(signs)
    stamps = list(town_stamps({"stamps": layers}, sheets))
    for stamp in stamps:
        width, height, _ = sheets.get(stamp["sheet"])
        sx, sy, w, h = (stamp[key] for key in ("sx", "sy", "w", "h"))
        if min(sx, sy) < 0 or min(w, h) < 1 or sx + w > width or sy + h > height:
            raise ValueError(f"stamp outside {stamp['sheet']} at {(sx, sy, w, h)}")
    image, building = composite(stamps, sheets)
    if len(services) != 2:
        raise ValueError("Veyrwood needs a shipping bin and a job board")
    lamps = []
    festival = layout["festival"]
    for name in FESTIVAL_OBJECTS:
        x, y = festival[name]
        if not (0 <= x < WIDTH and 0 <= y < HEIGHT - 1):
            raise ValueError(f"Invalid festival cell for {name}")
        services[name] = (x, y)
        paint_icon(image, (x, y), FESTIVAL_ACTORS[name])
    for name in FESTIVAL_LAMPS:
        x, y = festival[name]
        if not (0 <= x < WIDTH and 0 <= y < HEIGHT - 1):
            raise ValueError(f"Invalid festival cell for {name}")
        services[name] = (x, y)
        paint_icon(image, (x, y), DARK_LAMP)
    # One lit lamp graphic is reused at all four square corners.
    lamp_x, lamp_y = festival["lamp0"]
    lamps.append([
        image[(lamp_y * TILE + row) * MAP_W + lamp_x * TILE + col] if pixel == "."
        else FESTIVAL_COLORS[pixel]
        for row, line in enumerate(LAMP) for col, pixel in enumerate(line)
    ])
    grid = collision_grid([s for s in stamps if s["sheet"] == "puny"], buildings, services)
    subtile = building_subtile(buildings, grid)
    doors = {}
    for stamp in buildings:
        sheet = stamp["style"]
        if sheet == "garden":
            continue
        inn = sheet.startswith("ff1-inn")
        door_px = stamp["x"] + (48 if inn else 16)
        x = door_px // TILE
        y = (stamp["y"] + stamp["h"]) // TILE
        half = bool(door_px % TILE)
        if (x, y) in doors or _open(grid, x, y - 1):
            raise ValueError(f"invalid Veyrwood building face at {(x, y - 1)}")
        role = stamp["role"]
        doors[x, y] = (role, sheet, half)
    if doors.get(SPAWN, (None,))[0] != "kael":
        raise ValueError("Keep Kael's home at its starting door")
    if garden_door is None:
        raise ValueError("Veyrwood needs a garden entrance")
    gx, gy = garden_door
    _connected(grid, (*doors, *((x + 1, y) for (x, y), (_, _, half) in doors.items() if half),
                      garden_door, (gx + 1, gy),
                      *((x, y + 1) for x, y in services.values())))
    # The compact inn borrows the town hall facade, which has no shop sign.
    # Keep the lamp tiles last for the festival animation.
    sign = next(i for i, role in TOWN_SIGNS.items() if role == "inn")
    width, _, pixels = sheets.get("FF1")
    sy, sx = divmod(sign, width // TILE)
    inn = [pixels[(sy*TILE+y)*width + sx*TILE+x][:3]
           for y in range(TILE) for x in range(TILE)]
    extras = [inn, *lamps]
    tilemap, chr_bytes, pal, tiles, colors = pack_graphics(image, building, extras)
    if grid[KAEL[1]][KAEL[0]] != "kael":
        raise ValueError("town is missing the kael cell")
    if grid[SPAWN[1]][SPAWN[0]] == "kael" or grid[SPAWN[1]][SPAWN[0]] == "keepn":
        raise ValueError("town spawn is solid")
    return {
        "name": "veyrwood-town",
        "garden_door": garden_door,
        "services": services,
        "lamps": [festival[name] for name in FESTIVAL_LAMPS],
        "region": "woods",
        "grid": grid,
        "subtile": subtile,
        "spawn": SPAWN,
        "spawn_at": SPAWN_AT,
        "warps": [],
        "signs": [],
        "tilemap": tilemap,
        "chr": chr_bytes,
        "pal": pal,
        "tiles": tiles,
        "inn_sign": tiles - 4*len(extras),
        "colors": colors,
        "stamps": stamps,
        "doors": doors,
    }


def main():
    town = story_map()
    print(
        f"town {town['tiles']} characters, {town['colors']} colors, "
        f"chr {len(town['chr'])} bytes, {len(town['stamps'])} stamps"
    )
    grid = town["grid"]
    for y, row in enumerate(grid):
        text = []
        for x, cell in enumerate(row):
            if (x, y) == KAEL:
                text.append("K")
            elif (x, y) == SPAWN:
                text.append("S")
            elif (x, y) in GATE:
                text.append("G")
            elif cell == "G":
                text.append(".")
            else:
                text.append("#")
        print("".join(text))


if __name__ == "__main__":
    main()
