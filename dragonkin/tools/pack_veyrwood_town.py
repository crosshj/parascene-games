#!/usr/bin/env python3
"""Veyrwood town from the editor seed in docs/veyrwood-town-buildings.html.

The picture is the plan, nearest-neighbor down to the 32x30 field, with the
seed stamps blitted on top. Collision is the 16x16 grid: plan walls are solid,
path stamps reopen the gates, a building's full cells are solid, and the right
8px shadow stays open. Props stay open. Kael's house is the far upper-left
cottage. He stands on the path cell south of its door.

Battles start on the forest, so this map is not held to the Mode 7 byte limit.
It still has to fit in the field's 640 characters and the 160 BG colors.
"""
import json
import struct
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
FARM_ROAD = (0, 3)
FARM_ROAD_RETURN = (1, 3)
SHIPPING_BIN = (2, 4)
QUEST_BOARD = (13, 14)
# Stair check walks off the well warp onto these town cells.
STAIR_LANDINGS = ((2, 11), (2, 13), (3, 12))
BG_COLORS = 160
BG_TILES = 640
# Puny tiles that are road, not props or towers. A stamp of one of these
# reopens the cell under its center.
PATH_TILES = {(8, 1), (10, 2), (12, 2), (11, 2), (5, 3), (16, 1), (10, 0), (12, 0), (10, 1), (12, 1)}
WELL_TILE = (4, 30)

OUTER = [2, 6, 10, 14, 19, 23, 27, 31]
INNER = [2, 6, 10, 23, 27]


def quantize(rgb):
    return tuple(channel & 0xF8 for channel in rgb[:3])


def sheet_path(sheet):
    docs = ROOT / "docs"
    if sheet == "puny":
        return docs / "veyrwood-town-puny.png"
    if sheet == "ff1-cottage":
        return docs / "ff1-town" / "building-cottage.png"
    if sheet.startswith("ff1-cottage-"):
        return docs / "ff1-town" / f"building-cottage-{sheet[len('ff1-cottage-'):]}.png"
    if sheet == "ff1-inn":
        return docs / "ff1-town" / "building-inn.png"
    if sheet == "ff1-inn-red":
        return docs / "ff1-town" / "building-inn-red.png"
    raise ValueError(f"unknown town sheet {sheet}")


class Sheets:
    def __init__(self):
        self._cache = {}

    def get(self, sheet):
        image = self._cache.get(sheet)
        if image is None:
            width, height, pixels = pack_sprites.read_png(sheet_path(sheet))
            image = (width, height, pixels)
            self._cache[sheet] = image
        return image


def cottage_sheet(index, row, col):
    """Same color pins as the editor. The column is the original one, before shifts."""
    pinned = {
        23: {2: "wn", 6: "nc", 10: "cw", 14: "wc", 19: "cn", 23: "np", 27: "nn", 31: "cc"},
        17: {2: "nw", 6: "cn", 10: "wc", 23: "nn", 27: "np"},
        10: {6: "np", 23: "cn", 27: "nc"},
        5: {31: "np"},
        0: {10: "np"},
    }.get(row)
    pair = pinned.get(col) if pinned else None
    if pair:
        sheet = "ff1-cottage" if pair == "nn" else "ff1-cottage-" + pair
    else:
        wall = "wnc"[(index + row) % 3]
        roof = "ncw"[(index * 2 + row) % 3]
        sheet = "ff1-cottage" if wall == "n" and roof == "n" else "ff1-cottage-" + wall + roof
    plain = {
        (0, 14): "l", (0, 27): "r", (5, 6): "r", (5, 19): "l", (10, 10): "l",
        (10, 27): "l", (17, 2): "r", (17, 23): "l", (23, 6): "l", (23, 14): "r",
        (23, 31): "l",
    }
    side = plain.get((row, col))
    if side:
        sheet = "ff1-cottage-plain" if sheet == "ff1-cottage" else sheet + "-plain"
        if side == "r":
            sheet += "-r"
    return sheet


def seed_stamps(sheets):
    """Editor seed(), including the two-cell crop that makes the map 32 wide."""
    stamps = []
    crop = 2 * TILE

    def place(fields):
        fields["x"] -= crop
        if fields["x"] + fields["w"] <= 0 or fields["x"] >= MAP_W:
            return
        stamps.append(fields)

    def put(pcol, prow, col, row):
        for qy in range(2):
            for qx in range(2):
                place({
                    "sheet": "puny",
                    "sx": pcol * TILE + qx * 8,
                    "sy": prow * TILE + qy * 8,
                    "w": 8,
                    "h": 8,
                    "x": col * TILE + qx * 8,
                    "y": row * TILE + qy * 8,
                })

    def lane(row, doors):
        west = east = doors[0]
        opening = set()
        for door in doors:
            opening.add(door)
            west = min(west, door)
            east = max(east, door)
        for col in range(west, east + 1):
            if col in (17, 18):
                put(8, 1, col, row)
            elif col == west:
                put(10, 2, col, row)
            elif col == east:
                put(12, 2, col, row)
            elif col in opening:
                put(11, 2, col, row)
            else:
                put(5, 3, col, row)
        for door in doors:
            put(16, 1, door, row - 1)

    def kept_doors(cols, skip, shift):
        doors = []
        for col in cols:
            if skip and col in skip:
                continue
            at = col + shift[col] if shift and col in shift else col
            doors.append(at + 1)
        return doors

    def with_left(shift):
        # Kael's house, one more cell right of the inner wall.
        merged = {2: 2}
        if shift:
            merged.update(shift)
        return merged

    def slide_door(door):
        return {3: 4, 28: 27, 32: 31}.get(door, door)

    def slide_bottom(door):
        return {3: 5, 7: 8, 28: 27, 32: 30}.get(door, door)

    def with_right(shift):
        merged = {31: -1}
        if shift:
            merged.update(shift)
        return merged

    def cottages(cols, rows, drop, skip, shift):
        for index, col in enumerate(cols):
            if skip and col in skip:
                continue
            at = col + shift[col] if shift and col in shift else col
            for row in rows:
                sheet = cottage_sheet(index, row, col)
                _width, height, _pixels = sheets.get(sheet)
                width = _width
                nudge = drop[col] if drop and col in drop else 0
                place({
                    "sheet": sheet,
                    "sx": 0,
                    "sy": 0,
                    "w": width,
                    "h": height,
                    "x": at * TILE,
                    "y": row * TILE + nudge,
                })

    def extend_path(cols, row, which):
        for col in cols:
            if col not in which:
                continue
            extra = 0
            if col == 2:
                extra = 2
            elif col == 27:
                extra = -1
            elif col == 31:
                extra = -2
            put(16, 1, col + 1 + extra, row)

    skip_top = {6, 14, 19, 31}
    skip_under = {2, 23}
    upper_right = {27: 1}
    lane(4, kept_doors(OUTER, skip_top, with_left(upper_right)))
    joined = with_right({6: -1, 10: -1, 14: -1, 19: 1, 27: -1, 31: -2})
    lane(9, kept_doors(OUTER, skip_under, joined))
    lane(21, [slide_door(col + 1) for col in INNER])
    lane(27, [slide_bottom(col + 1) for col in OUTER])
    for door in (col + 1 for col in INNER):
        at = slide_door(door)
        put(16, 1, at, 13)
        put(8, 1, at, 14)
    put(10, 0, 17, 2)
    put(12, 0, 18, 2)
    put(10, 1, 17, 29)
    put(12, 1, 18, 29)

    def tower(pcol, prow, cells):
        for col, row in cells:
            put(pcol, prow, col, row)

    tower(20, 28, [(16, 29)])
    tower(18, 28, [(19, 29)])
    tower(20, 28, [(4, 29), (13, 29), (23, 29), (33, 29)])
    tower(18, 28, [(9, 29), (28, 29)])
    tower(18, 26, [(8, 0), (2, 4), (2, 14), (2, 24)])
    tower(20, 26, [(32, 0), (33, 6), (33, 17), (33, 27)])
    tower(18, 28, [(2, 9), (2, 19)])
    tower(20, 28, [(33, 11), (33, 22)])
    cottages(OUTER, [0], None, skip_top, with_left(upper_right))
    _inn_w, inn_h, _inn = sheets.get("ff1-inn-red")
    inn_w = _inn_w
    place({"sheet": "ff1-inn-red", "sx": 0, "sy": 0, "w": inn_w, "h": inn_h, "x": 232, "y": 0})
    place({"sheet": "ff1-inn", "sx": 112, "sy": 24, "w": 8, "h": 8, "x": 344, "y": 8})
    place({"sheet": "ff1-inn", "sx": 112, "sy": 24, "w": 8, "h": 8, "x": 344, "y": 16})
    cottages(OUTER, [5], None, skip_under, joined)
    cottages(INNER, [10], {2: -32}, None, {2: 1, 27: -1})
    risen = {2: -16, 10: -16, 23: -16, 31: -48}
    risen_above = {6: -16, 27: -16}
    cottages(OUTER, [23], risen, None, with_right({2: 2, 6: 1, 27: -1, 31: -2}))
    cottages(INNER, [17], risen_above, None, {2: 1, 27: -1})
    extend_path(OUTER, 25, risen)
    extend_path(INNER, 19, risen_above)
    put(16, 1, 30, 23)
    put(16, 1, 30, 24)
    put(16, 1, 4, 11)
    put(16, 1, 4, 12)
    for qx, qy in ((0, 0), (8, 0), (0, 8), (8, 8)):
        place({
            "sheet": "puny",
            "sx": 4 * TILE + qx,
            "sy": 30 * TILE + qy,
            "w": 8,
            "h": 8,
            "x": 48 + qx,
            "y": 192 + qy,
        })
    put(2, 26, 4, 5)
    put(1, 26, 3, 7)
    put(3, 26, 24, 5)
    put(0, 26, 25, 7)
    put(0, 26, 32, 1)
    put(1, 27, 34, 2)
    for col, row in (
        (29, 12), (30, 12), (31, 12), (32, 12), (29, 13), (29, 16),
        (29, 17), (30, 17), (31, 17), (32, 17),
    ):
        put(1, 27, col, row)
    put(2, 26, 29, 11)
    put(3, 26, 30, 11)
    put(2, 27, 31, 11)
    put(2, 27, 32, 11)
    put(3, 26, 29, 18)
    put(2, 27, 30, 18)
    put(2, 26, 31, 18)
    put(2, 26, 32, 18)
    for col, row in (
        (16, 11), (19, 11), (16, 18), (19, 18), (14, 13), (14, 16), (21, 13), (21, 16),
    ):
        put(1, 26, col, row)
    for x in range(FARM_ROAD[0], SPAWN[0]):
        put(5, 3, x + 2, FARM_ROAD[1])
    put(10, 30, SHIPPING_BIN[0] + 2, SHIPPING_BIN[1])
    put(7, 30, QUEST_BOARD[0] + 2, QUEST_BOARD[1])
    return stamps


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
        is_building = stamp["sheet"].startswith("ff1-")
        for y in range(stamp["h"]):
            dy = stamp["y"] + y
            if not 0 <= dy < MAP_H:
                continue
            sy = stamp["sy"] + y
            for x in range(stamp["w"]):
                dx = stamp["x"] + x
                if not 0 <= dx < MAP_W:
                    continue
                sx = stamp["sx"] + x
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


def _covers_center(stamp, cx, cy):
    px = cx * TILE + TILE // 2
    py = cy * TILE + TILE // 2
    return stamp["x"] <= px < stamp["x"] + stamp["w"] and stamp["y"] <= py < stamp["y"] + stamp["h"]


def collision_grid(stamps):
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
    for stamp in stamps:
        if not stamp["sheet"].startswith("ff1-") or stamp["w"] < TILE or stamp["h"] < TILE:
            continue
        # The right 8px is the ground shadow. That cell stays walkable.
        box_w = stamp["w"] - 8
        for cy in range(HEIGHT):
            for cx in range(WIDTH):
                if _cell_covered(stamp["x"], stamp["y"], box_w, stamp["h"], cx, cy):
                    solid[cy][cx] = True
    well_ok = False
    for cy in range(HEIGHT):
        for cx in range(WIDTH):
            covered = False
            for stamp in stamps:
                if stamp["sheet"] != "puny":
                    continue
                if (stamp["sx"] // TILE, stamp["sy"] // TILE) != WELL_TILE:
                    continue
                if _covers_center(stamp, cx, cy):
                    covered = True
            if covered:
                solid[cy][cx] = True
                if (cx, cy) == WELL:
                    well_ok = True
    if not well_ok:
        raise ValueError("the well is not a solid cell at (1, 12)")
    for x, y in (SHIPPING_BIN, QUEST_BOARD):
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
    needed = GATE + GATE_INSIDE + (WELL_RETURN, FARM_ROAD, FARM_ROAD_RETURN) + STAIR_LANDINGS + tuple(doors)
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


def pack_graphics(image, building):
    used = Counter(quantize(pixel) for pixel in image)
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
    if len(ordered) > BG_TILES:
        raise ValueError(f"town needs {len(ordered)} characters; VRAM allows {BG_TILES}")
    chr_bytes = b"".join(pack_field_assets.encode_8bpp_tile(tile) for tile in ordered)
    if len(chr_bytes) != len(ordered) * 64:
        raise ValueError("town character bytes do not match the tile count")
    pal = b"".join(struct.pack("<H", pack_field_assets.snes_color(color)) for color in seen)
    pal += bytes(512 - len(pal))
    return bytes(tilemap), chr_bytes, pal, len(ordered), len(seen)


def story_map():
    sheets = Sheets()
    stamps = seed_stamps(sheets)
    if not stamps:
        raise ValueError("town seed produced no stamps")
    image, building = composite(stamps, sheets)
    grid = collision_grid(stamps)
    doors = {}
    for stamp in stamps:
        sheet = stamp["sheet"]
        # Sign fragments and fortifications are separate stamps. Only full
        # cottage and inn stamps depict doors on the building's south face.
        if stamp["sx"] or not sheet.startswith(("ff1-cottage", "ff1-inn")):
            continue
        inn = sheet.startswith("ff1-inn")
        x = (stamp["x"] + (56 if inn else 24)) // TILE
        y = (stamp["y"] + stamp["h"]) // TILE
        if (x, y) in doors or _open(grid, x, y - 1):
            raise ValueError(f"invalid Veyrwood building face at {(x, y - 1)}")
        role = "inn" if inn else "kael" if (x, y) == SPAWN else "house"
        doors[x, y] = (role, sheet)
    _connected(grid, doors)
    tilemap, chr_bytes, pal, tiles, colors = pack_graphics(image, building)
    if grid[KAEL[1]][KAEL[0]] != "kael":
        raise ValueError("town is missing the kael cell")
    if grid[SPAWN[1]][SPAWN[0]] == "kael" or grid[SPAWN[1]][SPAWN[0]] == "keepn":
        raise ValueError("town spawn is solid")
    return {
        "name": "veyrwood-town",
        "region": "woods",
        "grid": grid,
        "spawn": SPAWN,
        "spawn_at": SPAWN_AT,
        "warps": [],
        "signs": [],
        "tilemap": tilemap,
        "chr": chr_bytes,
        "pal": pal,
        "tiles": tiles,
        "colors": colors,
        "stamps": stamps,
        "doors": doors,
    }


def export_layout(path, stamps):
    payload = {
        "id": "veyrwood-town",
        "width": WIDTH,
        "height": HEIGHT,
        "ground": "docs/veyrwood-town-plan.png",
        "kael": list(KAEL),
        "spawn": list(SPAWN),
        "spawn_at": list(SPAWN_AT),
        "well": list(WELL),
        "well_return": list(WELL_RETURN),
        "stamps": [
            {
                "sheet": stamp["sheet"],
                "file": sheet_path(stamp["sheet"]).relative_to(ROOT).as_posix(),
                "sx": stamp["sx"],
                "sy": stamp["sy"],
                "w": stamp["w"],
                "h": stamp["h"],
                "x": stamp["x"],
                "y": stamp["y"],
            }
            for stamp in stamps
        ],
    }
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")


def main():
    town = story_map()
    export_layout(ROOT / "assets" / "veyrwood-town.json", town["stamps"])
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
            elif (x, y) == WELL:
                text.append("W")
            elif (x, y) in GATE:
                text.append("G")
            elif cell == "G":
                text.append(".")
            else:
                text.append("#")
        print("".join(text))


if __name__ == "__main__":
    main()
