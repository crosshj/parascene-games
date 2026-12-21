#!/usr/bin/env python3
"""Bake the story atlas from existing Puny tiles.

Reads the overworld and dungeon sheets. Writes shifted palettes, tilemaps,
and collision into the build directory. Does not modify the source sheets.
The ROM uploads those files; it does not recolor or restamp them.
"""
import math
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "runner" / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_field_assets
import pack_sprites
import pack_town_interiors
import pack_veyrwood_town
import pack_window

TILE = 16
OVER = Path(__file__).resolve().parents[1] / "assets" / "punyworld-overworld-tileset.png"
DUN = Path(__file__).resolve().parents[1] / "assets" / "PUNY_DUNGEON_v1" / "punyworld-dungeon-tileset.png"
ACTOR = Path(__file__).resolve().parents[1] / "assets" / "Puny-Characters" / "Human-Worker-Cyan.png"
PEON = Path(__file__).resolve().parents[1] / "assets" / "PUNY_DUNGEON_v1" / "Tiled" / "sample-characters.png"
# Sheets follow the permanent hero IDs. Only four fighters occupy VRAM.
PARTY = (
    ACTOR,
    Path(__file__).resolve().parents[1] / "assets" / "Puny-Characters" / "Warrior-Blue.png",
    Path(__file__).resolve().parents[1] / "assets" / "Puny-Characters" / "Archer-Green.png",
    Path(__file__).resolve().parents[1] / "assets" / "Puny-Characters" / "Mage-Cyan.png",
    ACTOR.with_name("Human-Worker-Red.png"),
)
PARTY_NAMES = ("KAEL", "LYRA", "THERON", "MIRA")
# Field wolf sits at tile (1, 0) of sample-characters.png (16x16 body at y=14..29).
PEON_CROP = (16, 14, 32, 30)

# Existing cells. Houses are one cottage. The door is the dungeon entrance.
# The bridge tile is the pier and the river crossing.
# Dirt paths are the "pathways" Wang set (type edge), not the dirt fill.
# The key is top, right, bottom, left, matching Tiled's edge order.
DIRT_PATH = {
    (0, 0, 1, 0): 3,
    (0, 1, 1, 0): 4,
    (0, 1, 1, 1): 5,
    (0, 0, 1, 1): 6,
    (1, 0, 1, 0): 30,
    (1, 1, 1, 0): 31,
    (1, 1, 1, 1): 32,
    (1, 0, 1, 1): 33,
    (1, 0, 0, 0): 57,
    (1, 1, 0, 0): 58,
    (1, 1, 0, 1): 59,
    (1, 0, 0, 1): 60,
    (0, 1, 0, 0): 85,
    (0, 1, 0, 1): 86,
    (0, 0, 0, 1): 87,
}
PATH_JOINS = {"P", "D", "E", "C"}

# Pathways Wang set, type edge. Order is north, east, south, west.
# These are the animated stream tiles from the overworld sheet.
WATER_EDGES = {
    (0, 0, 1, 0): 270,
    (0, 1, 1, 0): 271,
    (0, 1, 1, 1): 272,
    (0, 0, 1, 1): 273,
    (1, 0, 1, 0): 297,
    (1, 1, 1, 0): 298,
    (1, 1, 1, 1): 299,
    (1, 0, 1, 1): 300,
    (1, 0, 0, 0): 324,
    (1, 1, 0, 0): 325,
    (1, 1, 0, 1): 326,
    (1, 0, 0, 1): 327,
    (0, 1, 0, 0): 352,
    (0, 1, 0, 1): 353,
    (0, 0, 0, 1): 354,
}

# Overworld Wang corners: top-right, bottom-right, bottom-left, top-left.
SEA_NAMES = ("grass", "sand", "seawater-light", "seawater-medium", "seawater-deep")

# Overworld Wang set, type corner. Order is top-right, bottom-right, bottom-left, top-left.
# Peer color is air. A bunch continues into tile 217 when every corner is trees.
TREE_CORNERS = {
    (False, False, False, True): 245,
    (False, False, True, False): 191,
    (False, False, True, True): 218,
    (False, True, False, False): 189,
    (False, True, False, True): 250,
    (False, True, True, False): 190,
    (False, True, True, True): 196,
    (True, False, False, False): 243,
    (True, False, False, True): 244,
    (True, False, True, False): 249,
    (True, False, True, True): 223,
    (True, True, False, False): 216,
    (True, True, False, True): 222,
    (True, True, True, False): 195,
    (True, True, True, True): 217,
}

# Grass/sand Wang corners, same order as the trees. Full sand is tile 50.
SAND_CORNERS = {
    (False, False, False, True): 78,
    (False, False, True, False): 24,
    (False, False, True, True): 51,
    (False, True, False, False): 22,
    (False, True, False, True): 79,
    (False, True, True, False): 23,
    (False, True, True, True): 26,
    (True, False, False, False): 76,
    (True, False, False, True): 77,
    (True, False, True, False): 80,
    (True, False, True, True): 53,
    (True, True, False, False): 49,
    (True, True, False, True): 52,
    (True, True, True, False): 25,
    (True, True, True, True): 50,
    # A shore step can be sand without a full 2x2. It stays sand rather than vanishing.
    (False, False, False, False): 50,
}

CELLS = {
    "G": ("over", 0, False),
    # Tufts and flowers are the other two full-grass cells on the sheet.
    "g": ("over", 1, False),
    "f": ("over", 2, False),
    # Full water-path cell. Its four frames are the sheet's animated river.
    "W": ("over", 299, True),
    "S": ("over", 50, False),
    # The sample field's brown signboard. The post at 707 reads as a stump.
    "N": ("over", 817, True),
    # The post on grass is opaque. Indoors, the transparent sign sits on stone.
    "M": ("over", 785, True),
    "Y": ("over", 729, True),
    "R": ("over", 758, True),
    "U": ("over", 730, False),
    "Q": ("over", 704, False),
    "e": ("over", 114, True),
    "o": ("over", 703, False),
    # Sample rooms use the plain floor, not the brick at tile 0.
    "F": ("dun", 4, False),
    "B": ("dun", 26, True),
    # D keeps the sheet's planks, which run across a north-south road.
    # E is that same tile turned so the planks follow an east-west road.
    "D": ("over", 848, False),
    "E": ("over", 848, False),
    "C": ("dun", 462, False),
    # Walkable black outside the wall, used as a sky gate.
    "H": ("dun", 289, False),
    # Stone column beside that opening.
    "I": ("dun", 61, True),
    "a": ("over", 734, True),
    "b": ("over", 735, True),
    "c": ("over", 761, True),
    "d": ("over", 762, True),
}
for _edges, _tile_id in DIRT_PATH.items():
    CELLS["p" + "".join(str(bit) for bit in _edges)] = ("over", _tile_id, False)
for _corners, _tile_id in TREE_CORNERS.items():
    # Three tree corners is the solid mass. The two-corner fringe is the walkable edge.
    _solid = sum(_corners) >= 3
    CELLS["t" + "".join(str(int(bit)) for bit in _corners)] = ("over", _tile_id, _solid)
for _corners, _tile_id in SAND_CORNERS.items():
    CELLS["s" + "".join(str(int(bit)) for bit in _corners)] = ("over", _tile_id, False)

# Floor mix from the sample rooms, counted where the cell is not touching a wall.
# 4 is the plain floor. The rest are the worn stones the example scatters in.
DUNGEON_FLOOR = (4, 4, 4, 4, 4, 4, 78, 78, 33, 85, 32, 59, 31, 57, 83, 56)
# Wall faces from sample-map1. 289 is the black outside the rooms.
DUNGEON_WALL = {
    "nw": 1,
    "ne": 3,
    "sw": 53,
    "se": 55,
    "h": 80,
    "v": 26,
    "fill": 289,
}
for _tile_id in DUNGEON_FLOOR:
    # 78 is the raised gray block. The other ids are cracks in the stone, so they stay floor.
    CELLS[f"d{_tile_id}"] = ("dun", _tile_id, _tile_id == 78)
for _tile_id in DUNGEON_WALL.values():
    CELLS[f"d{_tile_id}"] = ("dun", _tile_id, True)

# The village interior uses the plain castle wall and the clean dirt, not the
# dotted pathway centers. Edge order is north, east, south, west. Plaza corners
# are top-right, bottom-right, bottom-left, top-left, with 2 for dirt.
# Road centers are the warm gold. The sheet's path rim is a greener olive, and
# the sand path is a lighter yellow. Town roads use the warm gold for all three.
# docs/veyrwood-town-plan.png and docs/veyrwood-town-puny.png use this same map.
TOWN_ROAD = (196, 178, 83)
TOWN_ROAD_FROM = {(157, 167, 71), (201, 178, 102), (198, 173, 90)}
TOWN_PATH = {
    (0, 0, 1, 0): 3,
    (0, 1, 1, 0): 4,
    (0, 1, 1, 1): 11,
    (0, 0, 1, 1): 6,
    (1, 0, 1, 0): 30,
    (1, 1, 1, 0): 37,
    (1, 1, 1, 1): 35,
    (1, 0, 1, 1): 39,
    (1, 0, 0, 0): 57,
    (1, 1, 0, 0): 58,
    (1, 1, 0, 1): 65,
    (1, 0, 0, 1): 60,
    (0, 1, 0, 0): 85,
    (0, 1, 0, 1): 86,
    (0, 0, 0, 1): 87,
}
TOWN_PLAZA = {
    (1, 1, 1, 2): 66, (1, 1, 2, 1): 12, (1, 1, 2, 2): 39,
    (1, 2, 1, 1): 10, (1, 2, 1, 2): 67, (1, 2, 2, 1): 11, (1, 2, 2, 2): 14,
    (2, 1, 1, 1): 64, (2, 1, 1, 2): 65, (2, 1, 2, 1): 68, (2, 1, 2, 2): 41,
    (2, 2, 1, 1): 37, (2, 2, 1, 2): 40, (2, 2, 2, 1): 13, (2, 2, 2, 2): 38,
}
TOWN_WALL = {
    "nw": 720, "n": 721, "ne": 722,
    "w": 747, "e": 749,
    "sw": 774, "s": 775, "se": 776,
}
for _edges, _tile_id in TOWN_PATH.items():
    CELLS["path" + "".join(str(bit) for bit in _edges)] = ("over", _tile_id, False)
for _corners, _tile_id in TOWN_PLAZA.items():
    CELLS["plaza" + "".join(str(bit) for bit in _corners)] = ("over", _tile_id, False)
for _name, _tile_id in TOWN_WALL.items():
    CELLS["keep" + _name] = ("over", _tile_id, True)
CELLS["kael"] = ("over", 736, True)
CELLS["basin"] = ("over", 814, True)
CELLS["cottage"] = ("over", 711, True)

TITLES = {
    "veyrwood": "VEYRWOOD",
    "veyrwood-town": "VEYRWOOD",
    "watchtower": "OLD WATCHTOWER",
    "briarwild": "BRIARWILD",
    "ashen-coast": "ASHEN COAST",
    "well-chamber": "OLD WELL",
    "vault": "MEMORY VAULT",
    "hollow-marches": "HOLLOW MARCHES",
    "elarion": "ELARION",
    "undercity": "UNDERCITY",
    "sahr-vey": "SAHR VEY",
    "buried-empire": "BURIED EMPIRE",
    "nivareth": "NIVARETH",
    "kharduum": "KHAR DUUM",
    "thalassar": "THALASSAR",
    "aetherion": "AETHERION",
    "dominion": "THE DOMINION",
}

REGIONS = ("woods", "coast", "heart", "desert", "ice", "under", "sea", "sky")


def quantize(rgb):
    return tuple(channel & 0xF8 for channel in rgb[:3])


def classify(rgb):
    red, green, blue = rgb
    if green > red + 12 and green > blue + 8:
        return "leaf"
    if blue > red + 20 and blue > 80:
        return "water"
    if red > 140 and red > blue + 30 and green > 70:
        return "roof"
    if red > 150 and green > 140 and blue < 130:
        return "sand"
    if abs(red - green) < 20 and abs(green - blue) < 20:
        return "stone"
    return "other"


def clamp(value):
    return max(0, min(255, int(value)))


def shift_color(rgb, region):
    red, green, blue = rgb
    tag = classify(rgb)
    if region in ("woods", "heart"):
        return rgb
    if region == "coast":
        if tag == "leaf":
            return (clamp(red - 8), green, clamp(blue + 16))
        if tag == "water":
            return (red, clamp(green + 8), clamp(blue + 8))
        return rgb
    if region == "desert":
        if tag == "leaf":
            return (clamp(red + 36), clamp(green - 8), blue // 2)
        if tag == "roof":
            return (clamp(red + 12), clamp(green + 16), clamp(blue + 8))
        return rgb
    if region == "ice":
        if tag == "leaf":
            return (188, 208, 214)
        if tag == "water":
            return (168, 208, 222)
        if tag == "roof":
            return (214, 220, 226)
        if tag in ("sand", "stone"):
            return (clamp(red + 16), clamp(green + 20), clamp(blue + 28))
        return rgb
    if region == "under":
        return (red * 2 // 3, green * 2 // 3, blue * 2 // 3)
    if region == "sea":
        if tag == "water":
            return (red // 2, green * 2 // 3, blue)
        if tag == "stone":
            return (red * 2 // 3, clamp(green + 8), clamp(blue + 16))
        return rgb
    if region == "sky":
        if tag in ("stone", "roof", "sand", "leaf"):
            return (clamp(red + 8), green, clamp(blue + 32))
        return rgb
    raise ValueError(region)


def load_sheets():
    over_w, _over_h, over = pack_sprites.read_png(OVER)
    dun_w, _dun_h, dun = pack_sprites.read_png(DUN)
    return {
        "over": (over, over_w, over_w // TILE),
        "dun": (dun, dun_w, dun_w // TILE),
    }


def cell_pixels(sheets, source, tile_id):
    pixels, width, columns = sheets[source]
    x0 = (tile_id % columns) * TILE
    y0 = (tile_id // columns) * TILE
    if x0 + TILE > width or (y0 + TILE) * width > len(pixels):
        raise ValueError(f"{source} tile {tile_id} is outside the sheet")
    return [pixels[(y0 + y) * width + x0 + x] for y in range(TILE) for x in range(TILE)]


# Forest quest sites. Parts stay off the map until Bram's search starts.
FOREST_QUEST_SITES = {
    "wick": (8, 7),
    "glass": (23, 7),
    "frame": (17, 23),
    "well": (18, 21),
    "elder": (17, 21),
}


def _nearest_palette(color, palette):
    return min(range(len(palette)), key=lambda index: sum(
        (left - right) * (left - right) for left, right in zip(color, palette[index])))


def _stamp_field_object(chr_tiles, ground_chars, pixels):
    """BG1 has no layer underneath. Keep the site's terrain wherever art is clear."""
    chars = []
    for name, (top, left) in zip(ground_chars, ((0, 0), (0, 8), (8, 0), (8, 8))):
        block = list(chr_tiles[name & 0x3FF])
        for y in range(8):
            for x in range(8):
                ink = pixels[(top + y) * TILE + left + x]
                if ink is not None:
                    block[y * 8 + x] = ink
        chars.append(len(chr_tiles))
        chr_tiles.append(tuple(block))
    return chars


def _town_well_chars(chr_tiles, palette, ground_chars):
    path = pack_veyrwood_town.ROOT / "docs" / "veyrwood-town-puny.png"
    width, _height, sheet = pack_sprites.read_png(path)
    sx = pack_veyrwood_town.WELL_TILE[0] * TILE
    sy = pack_veyrwood_town.WELL_TILE[1] * TILE
    pixels = []
    for y in range(TILE):
        for x in range(TILE):
            sample = sheet[(sy + y) * width + sx + x]
            pixels.append(None if sample[3] < 128 else _nearest_palette(quantize(sample[:3]), palette))
    return _stamp_field_object(chr_tiles, ground_chars, pixels)


# Elder sprite colors sit in the unused upper half of OBJ palette 6.
# The wolf uses colors 1-9 of that palette.
FOREST_ELDER_COLORS = (
    ("k", 10), ("w", 11), ("y", 12), ("t", 13), ("b", 14), ("o", 15),
)


def _planar_4bpp(indices):
    planar = bytearray(32)
    for y in range(8):
        for x in range(8):
            color = indices[y * 8 + x]
            mask = 0x80 >> x
            for plane in range(4):
                if color & (1 << plane):
                    planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
    return bytes(planar)


def _write_forest_elder(out):
    """Bake the village elder as a transparent 16x16 field sprite."""
    lookup = {letter: index for letter, index in FOREST_ELDER_COLORS}
    pixels = []
    for line in pack_veyrwood_town.ELDER:
        for pixel in line:
            pixels.append(0 if pixel == "." else lookup[pixel])
    tiles = []
    for top, left in ((0, 0), (0, 8), (8, 0), (8, 8)):
        tiles.append(_planar_4bpp([
            pixels[(top + y) * 16 + left + x] for y in range(8) for x in range(8)
        ]))
    (out / "story-elder.chr").write_bytes(b"".join(tiles))
    palette = b"".join(
        struct.pack("<H", pack_field_assets.snes_color(pack_veyrwood_town.FESTIVAL_COLORS[letter]))
        for letter, _index in FOREST_ELDER_COLORS
    )
    actor_pal = bytearray((out / "story-actor.pal").read_bytes())
    actor_pal[20:32] = palette
    (out / "story-actor.pal").write_bytes(actor_pal)


def stamp_veyrwood_quest(maps, map_blobs, col_blobs, chr_tiles, palette):
    """Paint the forest well and elder, and reserve crate tiles for the lantern search."""
    index = next(i for i, item in enumerate(maps) if item["name"] == "veyrwood")
    tilemap = bytearray(map_blobs[index])
    collision = bytearray(col_blobs[index])
    width = len(maps[index]["grid"][0])

    def read_cell(x, y):
        chars = []
        for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
            word = snes_word_index(x * 2 + dx, y * 2 + dy)
            chars.append(struct.unpack_from("<H", tilemap, word * 2)[0])
        return chars

    def write_cell(x, y, chars):
        for (dy, dx), char in zip(((0, 0), (0, 1), (1, 0), (1, 1)), chars):
            word = snes_word_index(x * 2 + dx, y * 2 + dy)
            struct.pack_into("<H", tilemap, word * 2, char)

    crate_pixels = [
        None if pixel == "." else _nearest_palette(pack_veyrwood_town.FESTIVAL_COLORS[pixel], palette)
        for row in pack_veyrwood_town.CRATE for pixel in row
    ]
    grass = []
    crate = []
    variants = {}
    for name in ("wick", "glass", "frame"):
        ground = tuple(read_cell(*FOREST_QUEST_SITES[name]))
        grass.append(ground)
        if ground not in variants:
            variants[ground] = _stamp_field_object(chr_tiles, ground, crate_pixels)
        crate.extend(variants[ground])
    well_x, well_y = FOREST_QUEST_SITES["well"]
    well = _town_well_chars(chr_tiles, palette, read_cell(well_x, well_y))
    write_cell(well_x, well_y, well)
    collision[well_y * width + well_x] |= 1
    # The elder is a field sprite, so his cell keeps the ground under him.
    elder_x, elder_y = FOREST_QUEST_SITES["elder"]
    collision[elder_y * width + elder_x] |= 1
    map_blobs[index] = bytes(tilemap)
    col_blobs[index] = bytes(collision)
    return {"sites": FOREST_QUEST_SITES, "crate": crate, "grass": grass}


def snes_word_index(tile_x, tile_y):
    return (
        (tile_y // 32) * 2048
        + (tile_x // 32) * 1024
        + (tile_y % 32) * 32
        + (tile_x % 32)
    )


def blank(width, height, fill):
    return [[fill for _ in range(width)] for _ in range(height)]


def carve_border(grid, fill, block="T"):
    """Trees are two cells deep so the outer cell can continue and the inner cell can turn."""
    height = len(grid)
    width = len(grid[0])
    depth = 2 if block == "T" else 1
    for y in range(height):
        for x in range(width):
            if x < depth or y < depth or x >= width - depth or y >= height - depth:
                grid[y][x] = block
            else:
                grid[y][x] = fill


def house(grid, x, y):
    grid[y][x] = "a"
    grid[y][x + 1] = "b"
    grid[y + 1][x] = "c"
    grid[y + 1][x + 1] = "d"


def column(grid, x, y0, y1, kind):
    for y in range(y0, y1 + 1):
        grid[y][x] = kind


def sky_gate(grid, x, y):
    """A black opening in the wall, with a stone column on each side."""
    grid[y][x] = "H"
    grid[y][x - 1] = "I"
    grid[y][x + 1] = "I"


def row(grid, y, x0, x1, kind):
    for x in range(x0, x1 + 1):
        grid[y][x] = kind


def rotate_cw(cell):
    """Turn a 16x16 cell a quarter turn clockwise."""
    turned = [None] * (TILE * TILE)
    for y in range(TILE):
        for x in range(TILE):
            turned[x * TILE + (TILE - 1 - y)] = cell[y * TILE + x]
    return turned


def resolve_bridges(grid):
    """Point the planks along the road. A crossing keeps the axis that continues through."""
    height = len(grid)
    width = len(grid[0])

    def joins(x, y):
        return 0 <= x < width and 0 <= y < height and grid[y][x] in PATH_JOINS

    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "D":
                continue
            north, south = joins(x, y - 1), joins(x, y + 1)
            west, east = joins(x - 1, y), joins(x + 1, y)
            horizontal = int(west) + int(east)
            vertical = int(north) + int(south)
            if horizontal > vertical:
                resolved[y][x] = "E"
    return resolved


def load_sea_corners():
    """Tile id for each sand and seawater corner mix in the overworld Wang set."""
    import xml.etree.ElementTree as ET

    root = ET.parse(pack_field_assets.TSX_PATH).getroot()
    lookup = {}
    for wangset in root.iter("wangset"):
        if wangset.attrib.get("name") != "overworld":
            continue
        names = ["none"] + [color.attrib["name"] for color in wangset.findall("wangcolor")]
        for wangtile in wangset.findall("wangtile"):
            parts = [int(part) for part in wangtile.attrib["wangid"].split(",")]
            corners = tuple(names[parts[index]] for index in (1, 3, 5, 7))
            if any(name in SEA_NAMES[1:] for name in corners):
                lookup[corners] = int(wangtile.attrib["tileid"])
    return lookup


SEA_CORNERS = load_sea_corners()


def load_cliff_corners():
    """Grass/cliff corner pairs from the overworld Wang set. True means the higher ground."""
    import xml.etree.ElementTree as ET

    root = ET.parse(pack_field_assets.TSX_PATH).getroot()
    lookup = {}
    for wangset in root.iter("wangset"):
        if wangset.attrib.get("name") != "overworld":
            continue
        names = ["none"] + [color.attrib["name"] for color in wangset.findall("wangcolor")]
        for wangtile in wangset.findall("wangtile"):
            parts = [int(part) for part in wangtile.attrib["wangid"].split(",")]
            corners = tuple(names[parts[index]] for index in (1, 3, 5, 7))
            if any(name == "cliff" for name in corners) and all(name in ("grass", "cliff") for name in corners):
                lookup.setdefault(tuple(name == "cliff" for name in corners), int(wangtile.attrib["tileid"]))
    if len(lookup) != 15:
        raise ValueError(f"cliff autotiles cover {len(lookup)} corners; the sheet has 15")
    return lookup


CLIFF_CORNERS = load_cliff_corners()
for _corners, _tile_id in CLIFF_CORNERS.items():
    CELLS["v" + "".join(str(int(bit)) for bit in _corners)] = ("over", _tile_id, True)
# The flat top of a rise is ordinary grass, and it is still out of bounds.
for _name, _tile_id in (("0", 0), ("1", 1), ("2", 2)):
    CELLS["h" + _name] = ("over", _tile_id, True)
for _corners, _tile_id in TREE_CORNERS.items():
    CELLS["r" + "".join(str(int(bit)) for bit in _corners)] = ("over", _tile_id, True)
CELLS["yj"] = ("over", 729, True)
CELLS["yk"] = ("over", 729, True)


def resolve_river(grid):
    """Draw the stream with the water-path edges. A bridge counts as water so the channel runs into it."""
    height = len(grid)
    width = len(grid[0])

    def joins(x, y):
        # Past the map the channel keeps going, so the edge is not a rounded end.
        if not (0 <= x < width and 0 <= y < height):
            return True
        return grid[y][x] in ("W", "D", "E")

    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "W":
                continue
            edges = (
                joins(x, y - 1),
                joins(x + 1, y),
                joins(x, y + 1),
                joins(x - 1, y),
            )
            tile_id = WATER_EDGES.get(tuple(int(bit) for bit in edges), 299)
            key = f"w{tile_id}"
            CELLS[key] = ("over", tile_id, True)
            resolved[y][x] = key
    return resolved


def resolve_coast(grid):
    """Sand, then shallow, medium, and deep water. The bands come from the overworld Wang set."""
    if not any(cell == "L" for line in grid for cell in line):
        return grid
    height = len(grid)
    width = len(grid[0])
    sea = {(x, y) for y, line in enumerate(grid) for x, cell in enumerate(line) if cell == "L"}
    shore = {(x, y) for y, line in enumerate(grid) for x, cell in enumerate(line) if cell == "S"}
    dist = {}
    wave = [cell for cell in sea if any(
        (cell[0] + dx, cell[1] + dy) in shore
        or (
            0 <= cell[0] + dx < width
            and 0 <= cell[1] + dy < height
            and grid[cell[1] + dy][cell[0] + dx] in ("D", "E", "P", "S")
        )
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0))
    )]
    for cell in wave:
        dist[cell] = 1
    index = 0
    while index < len(wave):
        x, y = wave[index]
        index += 1
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            nxt = (x + dx, y + dy)
            if nxt in sea and nxt not in dist:
                dist[nxt] = dist[(x, y)] + 1
                wave.append(nxt)

    def band(x, y):
        step = dist.get((x, y), 99)
        if step <= 2:
            return 2
        if step <= 4:
            return 3
        return 4

    def depth_at(x, y, fallback):
        if not (0 <= x < width and 0 <= y < height):
            return fallback
        kind = grid[y][x]
        if kind == "S" or kind == "P":
            return 1
        if kind == "L":
            return band(x, y)
        if kind in ("D", "E"):
            return 2
        return 0

    groups = (
        ((0, -1), (1, -1), (0, 0), (1, 0)),
        ((0, 0), (1, 0), (0, 1), (1, 1)),
        ((-1, 0), (0, 0), (-1, 1), (0, 1)),
        ((-1, -1), (0, -1), (-1, 0), (0, 0)),
    )
    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            if grid[y][x] == "S":
                here = 1
            elif grid[y][x] == "L":
                here = band(x, y)
            else:
                continue
            depths = []
            for group in groups:
                taken = min(depth_at(x + dx, y + dy, here) for dx, dy in group)
                if taken < here - 1:
                    taken = here - 1
                elif taken > here + 1:
                    taken = here + 1
                depths.append(taken)
            if min(depths) < here and max(depths) > here:
                depths = [here if depth == here else here - 1 for depth in depths]
            corners = tuple(SEA_NAMES[depth] for depth in depths)
            if corners not in SEA_CORNERS:
                raise ValueError(f"no coast tile for {corners} at {(x, y)}")
            tile_id = SEA_CORNERS[corners]
            key = f"c{tile_id}"
            CELLS[key] = ("over", tile_id, here > 1)
            resolved[y][x] = key
    return resolved


def resolve_walls(grid):
    """Face the wall tile into the room, the way the sample maps do."""
    height = len(grid)
    width = len(grid[0])
    open_cells = {"F", "C", "M", "H", "d4"}

    def is_open(x, y):
        return 0 <= x < width and 0 <= y < height and grid[y][x] in open_cells

    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "B":
                continue
            north, east = is_open(x, y - 1), is_open(x + 1, y)
            south, west = is_open(x, y + 1), is_open(x - 1, y)
            southeast = is_open(x + 1, y + 1)
            southwest = is_open(x - 1, y + 1)
            northeast = is_open(x + 1, y - 1)
            northwest = is_open(x - 1, y - 1)
            if southeast and not south and not east:
                kind = "nw"
            elif southwest and not south and not west:
                kind = "ne"
            elif northeast and not north and not east:
                kind = "sw"
            elif northwest and not north and not west:
                kind = "se"
            elif south or north:
                kind = "h"
            elif east or west:
                kind = "v"
            else:
                kind = "fill"
            resolved[y][x] = f"d{DUNGEON_WALL[kind]}"
    return resolved


def resolve_floors(grid):
    """Plain floor, with the worn stones from the sample rooms mixed in."""
    resolved = [line[:] for line in grid]
    for y, line in enumerate(grid):
        for x, kind in enumerate(line):
            if kind != "F":
                continue
            roll = (x * 17 + y * 31) % 11
            if roll == 0:
                pick = 78
            elif roll == 1:
                pick = (33, 85, 32, 59, 31, 57, 83, 56)[(x + y) % 8]
            else:
                pick = 4
            resolved[y][x] = f"d{pick}"
    return resolved


def resolve_paths(grid):
    """Pick each path cell from the edge set based on which neighbors continue it."""
    height = len(grid)
    width = len(grid[0])
    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "P":
                continue
            edges = []
            for dy, dx in ((-1, 0), (0, 1), (1, 0), (0, -1)):
                ny, nx = y + dy, x + dx
                edges.append(
                    0 <= ny < height and 0 <= nx < width and grid[ny][nx] in PATH_JOINS
                )
            key = "p" + "".join("1" if edge else "0" for edge in edges)
            if key not in CELLS:
                raise ValueError(f"no path tile for {key} at {(x, y)}")
            resolved[y][x] = key
    return resolved


def resolve_trees(grid):
    """Pick each tree cell from the corner set. Past the map, the stand continues."""
    height = len(grid)
    width = len(grid[0])

    def is_tree(x, y):
        if not (0 <= x < width and 0 <= y < height):
            return True
        return grid[y][x] == "T"

    def corner(cells):
        return all(is_tree(x, y) for x, y in cells)

    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "T":
                continue
            corners = (
                corner(((x, y - 1), (x + 1, y - 1), (x, y), (x + 1, y))),
                corner(((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1))),
                corner(((x - 1, y), (x, y), (x - 1, y + 1), (x, y + 1))),
                corner(((x - 1, y - 1), (x, y - 1), (x - 1, y), (x, y))),
            )
            key = "t" + "".join(str(int(bit)) for bit in corners)
            if key not in CELLS:
                raise ValueError(f"no tree tile for {key} at {(x, y)}")
            resolved[y][x] = key
    return resolved


def resolve_sand(grid):
    """Blend sand into grass. Water counts as sand so the sea side stays a full beach."""
    height = len(grid)
    width = len(grid[0])

    def is_sand(x, y):
        if not (0 <= x < width and 0 <= y < height):
            return False
        return grid[y][x] in ("S", "W")

    def corner(cells):
        return all(is_sand(x, y) for x, y in cells)

    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "S":
                continue
            corners = (
                corner(((x, y - 1), (x + 1, y - 1), (x, y), (x + 1, y))),
                corner(((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1))),
                corner(((x - 1, y), (x, y), (x - 1, y + 1), (x, y + 1))),
                corner(((x - 1, y - 1), (x, y - 1), (x - 1, y), (x, y))),
            )
            key = "s" + "".join(str(int(bit)) for bit in corners)
            if key not in CELLS:
                raise ValueError(f"no sand tile for {key} at {(x, y)}")
            resolved[y][x] = key
    return resolved


def carve(grid, cx, cy, rx, ry, margin=2):
    """Open an irregular grass clearing. The outer stand stays so the edge can turn."""
    height = len(grid)
    width = len(grid[0])
    for y in range(margin, height - margin):
        for x in range(margin, width - margin):
            if grid[y][x] != "T":
                continue
            jx = ((x * 5 + y * 3) % 5) - 2
            jy = ((x * 2 + y * 7) % 5) - 2
            nx = (x - cx + jx * 0.35) / rx
            ny = (y - cy + jy * 0.35) / ry
            if nx * nx + ny * ny <= 1:
                grid[y][x] = "G"


def grove(grid, cx, cy, rx, ry):
    """Push a stand back into a clearing so the treeline is not one smooth oval."""
    height = len(grid)
    width = len(grid[0])
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "G":
                continue
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                grid[y][x] = "T"


def segment(x0, y0, x1, y1):
    cells = []
    dx = abs(x1 - x0)
    dy = abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx - dy
    while True:
        cells.append((x0, y0))
        if x0 == x1 and y0 == y1:
            break
        doubled = 2 * err
        step_x = doubled > -dy
        step_y = doubled < dx
        if step_x:
            err -= dy
            x0 += sx
        if step_y:
            err += dx
            y0 += sy
        if step_x and step_y:
            # A diagonal step would leave a path cell with no orthogonal neighbor.
            cells.append((x0 - sx, y0))
    return cells


def trail(grid, points):
    """A one-cell path. A river or the sea becomes planks. Sand stays a path."""
    cells = []
    for start, end in zip(points, points[1:]):
        cells.extend(segment(*start, *end))
    for x, y in cells:
        here = grid[y][x]
        if here in ("W", "L"):
            grid[y][x] = "D"
        elif here != "D":
            grid[y][x] = "P"
    return cells


def river(grid, y_at):
    """One cell wide. A step up or down also fills the elbow, so the channel stays one piece."""
    height = len(grid)
    width = len(grid[0])

    def pour(x, y):
        if 0 <= x < width and 0 <= y < height and grid[y][x] != "P":
            grid[y][x] = "W"

    previous = None
    for x in range(width):
        y = y_at(x)
        pour(x, y)
        if previous is not None and abs(previous - y) == 1:
            pour(x, previous)
        previous = y


def _land_height(kind):
    if kind in ("J", "j"):
        return 1
    if kind in ("K", "k"):
        return 2
    return 0


def terrace(grid):
    """Turn a blocked wood into stepped ground. Thick stands get a second rise."""
    height = len(grid)
    width = len(grid[0])
    seen = [[False for _ in range(width)] for _ in range(height)]
    neighbors = ((1, 0), (-1, 0), (0, 1), (0, -1))
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "T" or seen[y][x]:
                continue
            stack = [(x, y)]
            seen[y][x] = True
            stand = []
            while stack:
                cx, cy = stack.pop()
                stand.append((cx, cy))
                for dx, dy in neighbors:
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < width and 0 <= ny < height and not seen[ny][nx] and grid[ny][nx] == "T":
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            # A grove inside a clearing stays trees. The mass you cannot cross becomes a hill.
            # A one-cell spur cannot be a cliff: it draws as a hooked ledge with trees under it.
            if len(stand) < 18:
                continue
            stand_set = set(stand)
            thick = set()
            for cx, cy in stand:
                block = [(cx + dx, cy + dy) for dy in (0, 1) for dx in (0, 1)]
                if all(cell in stand_set for cell in block):
                    thick.update(block)
            if len(thick) < 12:
                continue
            for cx, cy in stand:
                if (cx, cy) in thick:
                    continue
                # Grass along the foot of the hill, so a tree does not sit under the ledge.
                if any(
                    (cx + dx, cy + dy) in thick
                    for dy in (-1, 0, 1)
                    for dx in (-1, 0, 1)
                    if dx or dy
                ):
                    grid[cy][cx] = "G"
            stand = [cell for cell in stand if cell in thick]
            stand_set = thick
            dist = {}
            wave = []
            for cx, cy in stand:
                touches_ground = any(
                    0 <= cx + dx < width and 0 <= cy + dy < height and (cx + dx, cy + dy) not in stand_set
                    for dx, dy in neighbors
                )
                if touches_ground:
                    dist[(cx, cy)] = 1
                    wave.append((cx, cy))
            index = 0
            while index < len(wave):
                cx, cy = wave[index]
                index += 1
                for dx, dy in neighbors:
                    nxt = (cx + dx, cy + dy)
                    if nxt in stand_set and nxt not in dist:
                        dist[nxt] = dist[(cx, cy)] + 1
                        wave.append(nxt)
            # Most hills are one step. A second step is the deep core of a thick
            # stand, and it has to be two cells thick or the cliff corners never meet.
            deepest = max(dist.values()) if dist else 1
            ridge = set()
            if deepest >= 6:
                core = deepest - 3
                for cx, cy in stand:
                    block = [(cx + dx, cy + dy) for dy in (0, 1) for dx in (0, 1)]
                    if all(cell in stand_set and dist.get(cell, 1) >= core for cell in block):
                        ridge.update(block)
            # Forest covers the top. The cell beside the rock stays grass, so trunks
            # do not stick out from under the ledge.
            canopy = {(cx, cy) for cx, cy in stand if dist.get((cx, cy), 1) >= 3}
            for cx, cy in stand:
                if dist.get((cx, cy), 1) < 4 or (cx // 3 + cy // 4) % 5 != 0:
                    continue
                for dy in (0, 1):
                    for dx in (0, 1):
                        canopy.discard((cx + dx, cy + dy))
            for cx, cy in stand:
                level = 2 if (cx, cy) in ridge else 1
                if level == 2:
                    grid[cy][cx] = "k" if (cx, cy) in canopy else "K"
                else:
                    grid[cy][cx] = "j" if (cx, cy) in canopy else "J"
    keep_tree_edges(grid)


def keep_tree_edges(grid):
    """A cliff inside a tree corner slices the canopy. Pull those trees back to grass."""
    height = len(grid)
    width = len(grid[0])
    groups = (
        ((0, -1), (1, -1), (0, 0), (1, 0)),
        ((0, 0), (1, 0), (0, 1), (1, 1)),
        ((-1, 0), (0, 0), (-1, 1), (0, 1)),
        ((-1, -1), (0, -1), (-1, 0), (0, 0)),
    )

    def height_at(x, y, fallback):
        if not (0 <= x < width and 0 <= y < height):
            return fallback
        return _land_height(grid[y][x])

    cliffs = set()
    for y in range(height):
        for x in range(width):
            level = _land_height(grid[y][x])
            if level == 0:
                continue
            high = [
                min(height_at(x + dx, y + dy, level) for dx, dy in group) >= level
                for group in groups
            ]
            if any(high) and not all(high):
                cliffs.add((x, y))
    stripped = set()
    for y in range(height):
        for x in range(width):
            kind = grid[y][x]
            if kind not in ("T", "Y", "j", "k"):
                continue
            if not any((x + dx, y + dy) in cliffs for group in groups for dx, dy in group):
                continue
            if kind in ("j", "k"):
                stripped.add((x, y))
            grid[y][x] = {"T": "G", "Y": "G", "j": "J", "k": "K"}[kind]
    # A rise whose trees all sat against the rock cannot keep a whole canopy.
    # Put that stand back on the ground so the edge is trees against grass.
    neighbors = ((1, 0), (-1, 0), (0, 1), (0, -1))
    seen = [[False for _ in range(width)] for _ in range(height)]
    for y in range(height):
        for x in range(width):
            if seen[y][x] or _land_height(grid[y][x]) == 0:
                continue
            stack = [(x, y)]
            seen[y][x] = True
            blob = []
            lost = False
            while stack:
                cx, cy = stack.pop()
                blob.append((cx, cy))
                if (cx, cy) in stripped:
                    lost = True
                for dx, dy in neighbors:
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < width and 0 <= ny < height and not seen[ny][nx] and _land_height(grid[ny][nx]) > 0:
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if not lost or any(grid[cy][cx] in ("j", "k") for cx, cy in blob):
                continue
            for cx, cy in blob:
                grid[cy][cx] = "T"


def resolve_cliffs(grid):
    """A rise uses the cliff faces. Its flat top is grass and trees, and none of it is walkable."""
    height = len(grid)
    width = len(grid[0])
    groups = (
        ((0, -1), (1, -1), (0, 0), (1, 0)),
        ((0, 0), (1, 0), (0, 1), (1, 1)),
        ((-1, 0), (0, 0), (-1, 1), (0, 1)),
        ((-1, -1), (0, -1), (-1, 0), (0, 0)),
    )

    def height_at(x, y, fallback):
        if not (0 <= x < width and 0 <= y < height):
            return fallback
        return _land_height(grid[y][x])

    def is_tree(x, y):
        # Past the border the stand keeps going, so the screen cuts a full tile.
        if not (0 <= x < width and 0 <= y < height):
            return True
        return grid[y][x] in ("j", "k", "T")

    resolved = [line[:] for line in grid]
    for y in range(height):
        for x in range(width):
            level = _land_height(grid[y][x])
            if level == 0:
                continue
            high = []
            for group in groups:
                high.append(min(height_at(x + dx, y + dy, level) for dx, dy in group) >= level)
            if not any(high):
                # A neck too thin to turn a corner stays a tree on the lower ground.
                resolved[y][x] = "yj" if level == 1 else "h0"
                continue
            if all(high):
                if grid[y][x] in ("j", "k"):
                    bits = tuple(
                        all(is_tree(x + dx, y + dy) for dx, dy in group)
                        for group in groups
                    )
                    if any(bits):
                        resolved[y][x] = "r" + "".join(str(int(bit)) for bit in bits)
                    else:
                        resolved[y][x] = "yk" if level == 2 else "yj"
                else:
                    pick = (x * 17 + y * 31) % 11
                    resolved[y][x] = "h2" if pick == 0 else "h1" if pick in (1, 2, 3) else "h0"
                continue
            key = "v" + "".join(str(int(bit)) for bit in high)
            if key not in CELLS:
                raise ValueError(f"no cliff tile for {key} at {(x, y)}")
            resolved[y][x] = key
    return resolved


def lone_trees(grid):
    """A canopy tile needs a 2x2 stand. Anything thinner becomes one tree."""
    height = len(grid)
    width = len(grid[0])

    def is_tree(x, y):
        if not (0 <= x < width and 0 <= y < height):
            return True
        return grid[y][x] == "T"

    def corner(cells):
        return all(is_tree(x, y) for x, y in cells)

    thin = []
    for y in range(height):
        for x in range(width):
            if grid[y][x] != "T":
                continue
            corners = (
                corner(((x, y - 1), (x + 1, y - 1), (x, y), (x + 1, y))),
                corner(((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1))),
                corner(((x - 1, y), (x, y), (x - 1, y + 1), (x, y + 1))),
                corner(((x - 1, y - 1), (x, y - 1), (x - 1, y), (x, y))),
            )
            if not any(corners):
                thin.append((x, y))
    for x, y in thin:
        grid[y][x] = "Y"


def scatter_grass(grid):
    """Plain grass, tufts, and flowers. Stable for a coordinate, denser away from a pure fill."""
    for y, line in enumerate(grid):
        for x, kind in enumerate(line):
            if kind != "G":
                continue
            pick = (x * 17 + y * 31) % 11
            if pick == 0:
                line[x] = "f"
            elif pick in (1, 2, 3):
                line[x] = "g"


def put(grid, x, y, kind):
    grid[y][x] = kind


def open_veyrwood_plateau_mouth(grid):
    """Drop the south jut by the North Lane sign and leave a grass gap in the cliff."""
    for x, y in ((15, 10), (16, 10), (16, 9)):
        grid[y][x] = "G"


def finish_veyrwood_plateau_mouth(grid):
    """Stamp the unused-field mouth: cliff walls beside grass, then open the plateau."""
    stamps = {
        (15, 8): "h0",
        (16, 8): "G",
        (17, 8): "h0",
        (14, 9): "v1000",
        (15, 9): "v1001",
        (16, 9): "G",
        (17, 9): "v1001",
        (18, 9): "v0001",
        (15, 10): "G",
        (16, 10): "G",
    }
    for (x, y), kind in stamps.items():
        grid[y][x] = kind
    walkable = {"h0": "G", "h1": "g", "h2": "f"}
    seen = set()
    stack = [(15, 8), (16, 8), (17, 8)]
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (10 <= x <= 20 and 0 <= y <= 8):
            continue
        seen.add((x, y))
        kind = grid[y][x]
        if kind in walkable:
            grid[y][x] = walkable[kind]
            stack.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
        elif kind in ("G", "g", "f"):
            stack.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))


def build_veyrwood():
    """Village yard, three forks, a river, and a lookout that does not go anywhere."""
    grid = blank(30, 30, "T")
    carve(grid, 11, 14, 6.2, 4.6)
    carve(grid, 15, 23, 4.5, 2.8)
    carve(grid, 24, 15, 3.6, 2.8)
    carve(grid, 22, 7, 3.0, 2.2)
    carve(grid, 8, 7, 3.2, 2.4)
    carve(grid, 17, 18, 2.6, 2.0)
    grove(grid, 6, 11, 1.3, 1.1)
    grove(grid, 23, 17, 1.2, 1.0)
    grove(grid, 19, 24, 1.15, 0.9)
    river(grid, lambda x: 26 + (1 if x < 8 or x > 22 else 0))
    trail(grid, [(15, 29), (15, 27), (15, 25), (14, 23), (13, 21), (12, 18), (11, 16)])
    trail(grid, [(13, 21), (16, 20), (19, 18), (22, 16), (24, 15), (25, 14)])
    trail(grid, [(12, 16), (14, 13), (17, 11), (20, 9), (23, 6), (26, 4), (28, 2), (28, 1)])
    trail(grid, [(11, 15), (9, 12), (8, 9), (8, 7)])
    trail(grid, [(16, 20), (18, 21), (19, 22)])
    # The yard is wider than the trail, so the path reads as a place, then thins again.
    for x, y in ((10, 16), (11, 16), (12, 16), (10, 15), (11, 15), (12, 15)):
        put(grid, x, y, "P")
    house(grid, 7, 13)
    # The two tiles on the south side of the house are the village gate.
    put(grid, 7, 15, "P")
    put(grid, 8, 15, "P")
    put(grid, 9, 15, "P")
    put(grid, 6, 15, "e")
    put(grid, 7, 16, "P")
    put(grid, 8, 16, "P")
    put(grid, 9, 16, "P")
    put(grid, 7, 17, "P")
    put(grid, 8, 17, "P")
    put(grid, 6, 14, "e")
    put(grid, 10, 14, "U")
    put(grid, 6, 16, "Y")
    put(grid, 15, 13, "Y")
    put(grid, 7, 8, "R")
    put(grid, 23, 14, "R")
    put(grid, 25, 13, "Y")
    put(grid, 9, 6, "Y")
    put(grid, 18, 23, "o")
    # Signs stand on the grass beside the trail. The trail cell stays a path.
    put(grid, 14, 22, "P")
    put(grid, 15, 22, "N")
    put(grid, 15, 12, "P")
    put(grid, 15, 11, "N")
    put(grid, 9, 10, "P")
    put(grid, 9, 9, "N")
    put(grid, 16, 24, "N")
    put(grid, 22, 16, "P")
    put(grid, 22, 15, "N")
    scatter_grass(grid)
    return {
        "name": "veyrwood",
        "region": "woods",
        "grid": grid,
        "spawn": (14, 23),
        "warps": [(15, 29, 2, 15, 1, 0), (28, 1, 1, 8, 28, 0)],
        "signs": [
            (16, 24, "South to Briarwild|Thornpath"),
            (15, 22, "Veyrhall Yard|The old well is south"),
            (22, 15, "East to the lookout|The cliff has no road"),
            (15, 11, "North Lane|Old Watchtower"),
            (9, 9, "Lantern Grove|The narrow path ends here"),
        ],
    }


def build_veyrwood_town():
    """The editor village. Picture, palette, and collision come from pack_veyrwood_town.

    A field nametable is 64 characters across, so the town stays 32 metatiles wide.
    """
    town = pack_veyrwood_town.story_map()
    town.pop("stamps", None)
    return town


def build_watchtower():
    """A stone court that narrows as it climbs. The south door is the only way out."""
    grid = blank(16, 30, "B")

    def room(y0, y1, x0, x1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                grid[y][x] = "F"

    room(22, 28, 3, 12)
    room(10, 22, 5, 10)
    # A single arch leads from the Warden into the upper sanctuary.
    room(3, 7, 5, 11)
    room(8, 9, 7, 9)
    room(10, 10, 8, 8)
    for x in (5, 6, 7, 9, 10):
        grid[10][x] = "B"
    room(14, 17, 11, 13)
    # Reserve the approach, walk-in and pedestal footprint before scattering blocks.
    for y in range(3, 7):
        for x in range(8, 11):
            grid[y][x] = "d4"
    for y in range(11, 14):
        for x in range(5, 11):
            grid[y][x] = "d4"
    grid[29][7] = "F"
    grid[29][8] = "F"
    grid[29][9] = "F"
    grid[28][7] = "F"
    grid[28][9] = "F"
    put(grid, 4, 26, "M")
    put(grid, 12, 15, "M")

    return {
        "name": "watchtower",
        "region": "woods",
        "grid": grid,
        "spawn": (8, 24),
        "warps": [(8, 29, 0, 28, 2, 0)],
        "signs": [
            (4, 26, "Lower courtyard|South returns to Veyrwood"),
            (12, 15, "Warden Steps|The post is above"),
        ],
    }


def build_briarwild():
    """A winding spine, a hunter's yard off to the side, and a pier that is not the way on."""
    grid = blank(30, 30, "T")
    carve(grid, 15, 6, 4.2, 3.0)
    carve(grid, 12, 15, 3.4, 2.6)
    carve(grid, 21, 14, 4.0, 3.0)
    carve(grid, 15, 24, 4.2, 2.8)
    carve(grid, 6, 15, 3.2, 2.4)
    grove(grid, 18, 8, 1.2, 1.0)
    grove(grid, 9, 22, 1.2, 1.0)
    grove(grid, 24, 16, 1.15, 1.0)
    trail(grid, [(15, 0), (15, 2), (14, 5), (13, 8), (12, 12), (12, 16), (13, 20), (15, 24), (15, 29)])
    trail(grid, [(12, 14), (16, 14), (19, 14), (21, 15)])
    trail(grid, [(12, 16), (8, 16), (5, 15), (2, 15), (0, 15)])
    trail(grid, [(14, 6), (17, 6), (19, 5)])
    for x, y in ((0, 15), (1, 15)):
        put(grid, x, y, "D")
    house(grid, 21, 12)
    put(grid, 21, 14, "P")
    put(grid, 22, 14, "P")
    put(grid, 20, 14, "U")
    put(grid, 23, 14, "Q")
    put(grid, 18, 15, "Y")
    put(grid, 8, 14, "R")
    put(grid, 6, 17, "Y")
    put(grid, 16, 6, "R")
    put(grid, 14, 25, "Y")
    put(grid, 16, 3, "N")
    put(grid, 18, 13, "N")
    put(grid, 15, 22, "N")
    # The west-road boss mark sits on (6, 14). The sign stays one tile west
    # so facing the mark starts the fight instead of opening the sign.
    put(grid, 5, 14, "N")
    put(grid, 17, 7, "N")
    scatter_grass(grid)
    return {
        "name": "briarwild",
        "region": "woods",
        "grid": grid,
        "spawn": (14, 8),
        "warps": [(15, 0, 0, 15, 28, 0), (15, 29, 3, 15, 1, 0), (1, 15, 6, 27, 10, 0)],
        "signs": [
            (16, 3, "Thornpath|North to Veyrwood"),
            (18, 13, "Hunters Rest|The yard is east"),
            (15, 22, "Root-crowned gate|South to the Ashen Coast"),
            (5, 14, "The first road|West, when you are ready"),
            (17, 7, "A path that stops|Not the way through"),
        ],
    }


def build_coast():
    """Woods give way to a curving beach. The road bends with the shore and ends on a jetty."""
    grid = blank(30, 30, "G")
    carve_border(grid, "G")
    grove(grid, 5, 10, 4.5, 5.5)
    grove(grid, 24, 9, 5.0, 4.5)
    carve(grid, 7, 8, 3.4, 2.6)
    # One wide bay. Each height holds for a few columns, so a turn is a
    # single rounded corner instead of a stair of pointed spikes.
    shore = (
        17, 17, 17, 16, 16, 16, 15, 15, 15, 14,
        14, 14, 13, 13, 13, 13, 13, 13, 14, 14,
        14, 15, 15, 15, 16, 16, 16, 17, 17, 17,
    )
    for x, edge in enumerate(shore):
        for y in range(edge, 30):
            # Two rows of sand, then the sea. The sea resolver bands the depth.
            grid[y][x] = "S" if y < edge + 2 else "L"
    trail(grid, [(15, 0), (15, 2), (14, 5), (12, 8), (11, 11), (13, 13), (15, 15), (15, 18)])
    house(grid, 5, 6)
    trail(grid, [(12, 8), (8, 8), (5, 8)])
    put(grid, 4, 8, "e")
    put(grid, 4, 7, "e")
    put(grid, 7, 8, "U")
    put(grid, 6, 5, "Y")
    put(grid, 9, 7, "R")
    put(grid, 20, 12, "Y")
    put(grid, 18, 11, "Q")
    put(grid, 13, 12, "o")
    put(grid, 16, 4, "N")
    put(grid, 8, 9, "N")
    put(grid, 11, 13, "N")
    scatter_grass(grid)
    return {
        "name": "ashen-coast",
        "region": "coast",
        "grid": grid,
        "spawn": (14, 6),
        "warps": [(15, 0, 2, 15, 28, 0), (15, 18, 13, 15, 1, 0)],
        "signs": [
            (16, 4, "Coast Road|North to Briarwild"),
            (8, 9, "Salt Yard|Fishers live on the point"),
            (11, 13, "Pearl Jetty|Ships leave from here"),
        ],
    }


def build_maps():
    """Each map is ground, warps, a region name, and the opening spawn."""
    maps = [
        build_veyrwood(),
        build_watchtower(),
        build_briarwild(),
        build_coast(),
    ]

    grid = blank(16, 16, "F")
    carve_border(grid, "F", "B")
    column(grid, 8, 1, 14, "F")
    grid[2][8] = "C"
    grid[13][8] = "C"
    # East of the rim would step out onto the solid well in the village.
    grid[2][9] = "B"
    maps.append({
        "name": "well-chamber",
        "region": "under",
        "grid": grid,
        "spawn": (8, 8),
        "warps": [(8, 2, 0, 2, 14, 1), (8, 13, 5, 8, 2, 1)],
    })

    grid = blank(16, 24, "F")
    carve_border(grid, "F", "B")
    column(grid, 8, 1, 22, "F")
    grid[2][8] = "C"
    maps.append({
        "name": "vault",
        "region": "under",
        "grid": grid,
        "spawn": (8, 12),
        "warps": [(8, 2, 4, 8, 13, 1)],
    })

    grid = blank(30, 20, "G")
    carve_border(grid, "G")
    row(grid, 10, 1, 28, "P")
    column(grid, 15, 1, 10, "P")
    house(grid, 16, 6)
    grid[10][0] = "P"
    grid[10][28] = "D"
    grid[10][29] = "D"
    grid[0][15] = "W"
    grid[1][15] = "D"
    maps.append({
        "name": "hollow-marches",
        "region": "heart",
        "grid": grid,
        "spawn": (20, 10),
        "warps": [(28, 10, 2, 2, 15, 0), (0, 10, 7, 28, 12, 0), (15, 1, 11, 15, 18, 0)],
    })

    grid = blank(30, 24, "G")
    carve_border(grid, "G")
    row(grid, 12, 2, 28, "P")
    column(grid, 15, 2, 22, "P")
    house(grid, 8, 6)
    house(grid, 18, 6)
    grid[12][29] = "P"
    grid[23][15] = "D"
    grid[1][15] = "C"
    grid[0][15] = "F"
    grid[12][8] = "C"
    maps.append({
        "name": "elarion",
        "region": "heart",
        "grid": grid,
        "spawn": (22, 12),
        "warps": [(29, 12, 6, 1, 10, 0), (15, 23, 9, 15, 1, 0), (15, 1, 14, 15, 14, 0), (8, 12, 8, 8, 2, 1)],
    })

    grid = blank(16, 16, "F")
    carve_border(grid, "F", "B")
    column(grid, 8, 1, 14, "F")
    grid[2][8] = "C"
    maps.append({
        "name": "undercity",
        "region": "under",
        "grid": grid,
        "spawn": (8, 8),
        "warps": [(8, 2, 7, 8, 12, 1)],
    })

    grid = blank(30, 20, "S")
    carve_border(grid, "S", "T")
    column(grid, 15, 1, 18, "P")
    house(grid, 18, 8)
    grid[0][15] = "D"
    grid[10][15] = "C"
    maps.append({
        "name": "sahr-vey",
        "region": "desert",
        "grid": grid,
        "spawn": (15, 6),
        "warps": [(15, 0, 7, 15, 22, 0), (15, 10, 10, 8, 2, 1)],
    })

    grid = blank(16, 16, "F")
    carve_border(grid, "F", "B")
    column(grid, 8, 1, 14, "F")
    grid[2][8] = "C"
    maps.append({
        "name": "buried-empire",
        "region": "under",
        "grid": grid,
        "spawn": (8, 8),
        "warps": [(8, 2, 9, 15, 10, 1)],
    })

    grid = blank(30, 20, "G")
    carve_border(grid, "G")
    row(grid, 0, 0, 29, "W")
    row(grid, 1, 0, 29, "G")
    column(grid, 15, 2, 18, "P")
    house(grid, 10, 8)
    grid[19][15] = "D"
    grid[8][15] = "C"
    maps.append({
        "name": "nivareth",
        "region": "ice",
        "grid": grid,
        "spawn": (15, 12),
        "warps": [(15, 19, 6, 15, 2, 0), (15, 8, 12, 8, 2, 1)],
    })

    grid = blank(30, 16, "F")
    carve_border(grid, "F", "B")
    column(grid, 8, 1, 14, "F")
    row(grid, 8, 2, 26, "F")
    grid[2][8] = "C"
    maps.append({
        "name": "kharduum",
        "region": "under",
        "grid": grid,
        "spawn": (16, 8),
        "warps": [(8, 2, 11, 15, 8, 1)],
    })

    grid = blank(30, 20, "F")
    carve_border(grid, "F", "W")
    column(grid, 15, 1, 16, "F")
    house(grid, 10, 8)
    grid[0][15] = "D"
    row(grid, 19, 1, 28, "W")
    maps.append({
        "name": "thalassar",
        "region": "sea",
        "grid": grid,
        "spawn": (15, 6),
        "warps": [(15, 0, 3, 15, 17, 0)],
    })

    grid = blank(30, 16, "F")
    carve_border(grid, "F", "B")
    column(grid, 15, 2, 14, "F")
    house(grid, 10, 6)
    sky_gate(grid, 15, 0)
    sky_gate(grid, 15, 15)
    maps.append({
        "name": "aetherion",
        "region": "sky",
        "grid": grid,
        "spawn": (15, 8),
        "warps": [(15, 15, 7, 15, 2, 0), (15, 0, 15, 12, 22, 0)],
    })

    grid = blank(24, 24, "F")
    carve_border(grid, "F", "B")
    column(grid, 12, 2, 22, "F")
    sky_gate(grid, 12, 23)
    maps.append({
        "name": "dominion",
        "region": "sky",
        "grid": grid,
        "spawn": (12, 12),
        "warps": [(12, 23, 14, 15, 2, 0)],
    })

    town = build_veyrwood_town()
    maps.append(town)
    # Side 3 waits until the sprite overlaps the cottage by four pixels.
    # Side 4 waits until the sprite's bottom pixel reaches the bottom of the
    # gate tile, which is the bottom edge of the screen. Coming out stands
    # on that same cottage tile. The overlap test has not fired yet.
    town_index = len(maps) - 1
    well_index = next(index for index, item in enumerate(maps) if item["name"] == "well-chamber")
    gate_y = len(town["grid"]) - 1
    inside = gate_y - 1
    maps[0]["warps"].append((7, 15, town_index, 15, inside, 3))
    maps[0]["warps"].append((8, 15, town_index, 16, inside, 3))
    # (2, 12) is the grass east of the well. The chamber's north stair returns there.
    town["warps"] = [
        (15, gate_y, 0, 7, 15, 4),
        (16, gate_y, 0, 8, 15, 4),
    ]
    # The chamber stair returns to the grass south of the forest well.
    maps[well_index]["warps"][0] = (8, 2, 0, 18, 22, 2)
    town["interior_atlas"] = pack_town_interiors.add_rooms(maps, town, town_index)
    pack_town_interiors.add_farm(maps, town, town_index)
    from pack_villages import add_villages
    add_villages(maps, town, house)

    for item in maps:
        # The editor town is already walled. These passes would plant forest
        # on its grass and erase the kael cell.
        if "tilemap" not in item:
            lone_trees(item["grid"])
            terrace(item["grid"])
            if item["name"] == "veyrwood":
                open_veyrwood_plateau_mouth(item["grid"])
            item["grid"] = resolve_floors(resolve_walls(item["grid"]))
            item["grid"] = resolve_coast(resolve_river(resolve_bridges(item["grid"])))
            item["grid"] = resolve_cliffs(resolve_paths(resolve_sand(item["grid"])))
            item["grid"] = resolve_trees(item["grid"])
            if item["name"] == "veyrwood":
                finish_veyrwood_plateau_mouth(item["grid"])
        # A block can sit in a room, but not on a door, a stair, or the spawn.
        clear = {item["spawn"]}
        clear.update((entry[0], entry[1]) for entry in item["warps"])
        for x, y in list(clear):
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < len(item["grid"][0]) and 0 <= ny < len(item["grid"])):
                    continue
                key = item["grid"][ny][nx]
                # Dungeon blocks are d plus a tile number. The cottage corner is
                # also named d, and it has to stay a wall beside the village gate.
                if (
                    len(key) > 1
                    and key[0] == "d"
                    and key[1].isdigit()
                    and CELLS[key][2]
                    and not key.startswith("d289")
                    and key not in {"d1", "d3", "d26", "d53", "d55", "d80"}
                ):
                    item["grid"][ny][nx] = "d4"
        item.setdefault("signs", [])
        item.setdefault("title", TITLES.get(item["name"], item["name"].replace("-", " ").upper()))
        check_signs(item)
    check_boss_signs(maps)
    for index, item in enumerate(maps):
        height = len(item["grid"])
        width = len(item["grid"][0])
        for warp_x, warp_y, *_rest in item["warps"]:
            if not (0 <= warp_x < width and 0 <= warp_y < height):
                raise ValueError(f"{item['name']} warp {(warp_x, warp_y)} is off the map")
            if CELLS[item["grid"][warp_y][warp_x]][2]:
                raise ValueError(f"{item['name']} warp {(warp_x, warp_y)} is solid")
        spawn_x, spawn_y = item["spawn"]
        if CELLS[item["grid"][spawn_y][spawn_x]][2]:
            raise ValueError(f"{item['name']} spawn is solid")
        item["index"] = index
    for index, item in enumerate(maps):
        for warp_x, warp_y, dest, dest_x, dest_y, side in item["warps"]:
            other = maps[dest]
            if side == 1:
                check_stair_landings(item, warp_x, warp_y, other, dest_x, dest_y)
            else:
                if CELLS[other["grid"][dest_y][dest_x]][2]:
                    raise ValueError(f"{item['name']} lands on solid ground in {other['name']}")
                for other_x, other_y, _od, _ox, _oy, other_side in other["warps"]:
                    if (dest_x, dest_y) != (other_x, other_y):
                        continue
                    # Door warps wait until the sprite overlaps the facade.
                    if (other_side & 0x7f) in (3, pack_town_interiors.ENTER_NORTH):
                        continue
                    raise ValueError(f"{item['name']} lands on a warp in {other['name']}")
    return maps


def check_boss_signs(maps):
    """A boss mark and a sign cannot share a tile. Facing that tile opens the sign."""
    import json
    path = Path(__file__).resolve().parents[1] / "data" / "battle-formations.json"
    sites = json.loads(path.read_text(encoding="utf-8")).get("boss_sites", [])
    for site in sites:
        item = maps[site["map"]]
        tile = (site["x"], site["y"])
        signs = {(x, y) for x, y, _text in item.get("signs", [])}
        if tile in signs:
            raise ValueError(
                f"{item['name']} boss {site['encounter']} shares sign tile {tile}"
            )


def check_signs(item):
    grid = item["grid"]
    height = len(grid)
    width = len(grid[0])
    seen = set()
    for x, y, text in item["signs"]:
        if (x, y) in seen:
            raise ValueError(f"{item['name']} repeats a sign at {(x, y)}")
        seen.add((x, y))
        if not (0 <= x < width and 0 <= y < height) or grid[y][x] not in ("N", "M"):
            raise ValueError(f"{item['name']} sign {(x, y)} is not a signpost")
        opened = False
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = y + dy, x + dx
            if 0 <= nx < width and 0 <= ny < height and not CELLS[grid[ny][nx]][2]:
                opened = True
        if not opened:
            raise ValueError(f"{item['name']} sign {(x, y)} has no side to read it from")
        allowed = set(pack_window.CHARACTERS) | {" "}
        for line in text.split("|"):
            if len(line) > 26:
                raise ValueError(f"{item['name']} sign line is too long: {line}")
            odd = sorted({ch for ch in line if ch not in allowed})
            if odd:
                raise ValueError(f"{item['name']} sign uses {odd}: {line}")


def check_stair_landings(source, warp_x, warp_y, dest, dest_x, dest_y):
    """Walking up onto a stair lands above the next one. Walking down lands below it."""
    height = len(source["grid"])
    width = len(source["grid"][0])
    dest_h = len(dest["grid"])
    dest_w = len(dest["grid"][0])
    warp_cells = {
        (entry[0], entry[1]) for entry in dest["warps"]
        if (entry[5] & 0x7f) != pack_town_interiors.ENTER_NORTH
    }
    for step_y, step_x in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        near_x = warp_x + step_x
        near_y = warp_y + step_y
        if not (0 <= near_x < width and 0 <= near_y < height):
            continue
        if CELLS[source["grid"][near_y][near_x]][2]:
            continue
        land_x = dest_x - step_x
        land_y = dest_y - step_y
        where = f"{source['name']} {(warp_x, warp_y)} -> {dest['name']} {(land_x, land_y)}"
        if not (0 <= land_x < dest_w and 0 <= land_y < dest_h):
            raise ValueError(f"{where} is off the map")
        if CELLS[dest["grid"][land_y][land_x]][2]:
            raise ValueError(f"{where} is solid")
        if (land_x, land_y) in warp_cells:
            raise ValueError(f"{where} is another stair")


# 5x7 glyphs, sitting in an 8x8 cell with a one-pixel gap. Color 15 is the paper white
# written into the walker palette, so the letters share the sprite colors.
GLYPHS = {
    "A": ("01110", "10001", "10001", "11111", "10001", "10001", "10001"),
    "B": ("11110", "10001", "10001", "11110", "10001", "10001", "11110"),
    "C": ("01110", "10001", "10000", "10000", "10000", "10001", "01110"),
    "D": ("11110", "10001", "10001", "10001", "10001", "10001", "11110"),
    "E": ("11111", "10000", "10000", "11110", "10000", "10000", "11111"),
    "F": ("11111", "10000", "10000", "11110", "10000", "10000", "10000"),
    "G": ("01110", "10001", "10000", "10111", "10001", "10001", "01111"),
    "H": ("10001", "10001", "10001", "11111", "10001", "10001", "10001"),
    "I": ("01110", "00100", "00100", "00100", "00100", "00100", "01110"),
    "J": ("00111", "00010", "00010", "00010", "10010", "10010", "01100"),
    "K": ("10001", "10010", "10100", "11000", "10100", "10010", "10001"),
    "L": ("10000", "10000", "10000", "10000", "10000", "10000", "11111"),
    "M": ("10001", "11011", "10101", "10101", "10001", "10001", "10001"),
    "N": ("10001", "11001", "10101", "10011", "10001", "10001", "10001"),
    "O": ("01110", "10001", "10001", "10001", "10001", "10001", "01110"),
    "P": ("11110", "10001", "10001", "11110", "10000", "10000", "10000"),
    "Q": ("01110", "10001", "10001", "10001", "10101", "10010", "01101"),
    "R": ("11110", "10001", "10001", "11110", "10100", "10010", "10001"),
    "S": ("01111", "10000", "10000", "01110", "00001", "00001", "11110"),
    "T": ("11111", "00100", "00100", "00100", "00100", "00100", "00100"),
    "U": ("10001", "10001", "10001", "10001", "10001", "10001", "01110"),
    "V": ("10001", "10001", "10001", "10001", "10001", "01010", "00100"),
    "W": ("10001", "10001", "10001", "10101", "10101", "10101", "01010"),
    "X": ("10001", "10001", "01010", "00100", "01010", "10001", "10001"),
    "Y": ("10001", "10001", "01010", "00100", "00100", "00100", "00100"),
    "Z": ("11111", "00001", "00010", "00100", "01000", "10000", "11111"),
    "'": ("00100", "00100", "01000", "00000", "00000", "00000", "00000"),
    ".": ("00000", "00000", "00000", "00000", "00000", "01100", "01100"),
    ",": ("00000", "00000", "00000", "00000", "00100", "00100", "01000"),
    "-": ("00000", "00000", "00000", "11111", "00000", "00000", "00000"),
    "!": ("00100", "00100", "00100", "00100", "00100", "00000", "00100"),
    "?": ("01110", "10001", "00010", "00100", "00100", "00000", "00100"),
}

# Ten digits sit past the peon block so the stand tile stays at 64.
DIGITS = {
    "0": ("01110", "10001", "10011", "10101", "11001", "10001", "01110"),
    "1": ("00100", "01100", "00100", "00100", "00100", "00100", "01110"),
    "2": ("01110", "10001", "00001", "00010", "00100", "01000", "11111"),
    "3": ("11110", "00001", "00001", "01110", "00001", "00001", "11110"),
    "4": ("00010", "00110", "01010", "10010", "11111", "00010", "00010"),
    "5": ("11111", "10000", "10000", "11110", "00001", "00001", "11110"),
    "6": ("01110", "10000", "10000", "11110", "10001", "10001", "01110"),
    "7": ("11111", "00001", "00010", "00100", "01000", "01000", "01000"),
    "8": ("01110", "10001", "10001", "01110", "10001", "10001", "01110"),
    "9": ("01110", "10001", "10001", "01111", "00001", "00001", "01110"),
}


def encode_4bpp(tile):
    planar = bytearray(32)
    for y in range(8):
        for x in range(8):
            color = tile[y * 8 + x]
            mask = 0x80 >> x
            for plane in range(4):
                if color & (1 << plane):
                    planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
    return planar


def capture_pixels(planar):
    """Mode 7 uses one palette index per byte, unlike the field's SNES bitplanes."""
    if len(planar) % 64 or len(planar) > 32768:
        raise ValueError("capture atlas must fit in a single LoROM bank")
    return bytes(sum(((planar[t + 16*(p//2) + 2*y + p%2] >> bit) & 1) << p
                     for p in range(8))
                 for t in range(0, len(planar), 64)
                 for y in range(8) for bit in range(7, -1, -1))


def check_capture_budget(item, tilemap):
    """Reserve nine private tiles per actor and zero for black."""
    limit = 237 if item.get("village") or item["name"] == "veyrwood-ruins" else 246
    words = struct.unpack("<4096H", tilemap)
    if len(set(words)) <= limit:
        return
    w, h = len(item["grid"][0])*2, len(item["grid"])*2
    # All camera origins, including sub-tile scrolling and a two-tile apron.
    rows = [[words[snes_word_index(x, y)] for x in range(w)] for y in range(h)]
    for y in range(max(1, h-32)):
        for x in range(max(1, w-36)):
            if len({v for row in rows[y:y+33] for v in row[x:x+37]}) > limit:
                raise ValueError(f"{item['name']}: Mode 7 capture exceeds {limit} tiles near {(x,y)}")


def write_tower_objects(out):
    """Seven 16x16 frames, stored in two 448-byte strips, then OBJ palette 0."""
    width, _, sheet = pack_sprites.read_png(DUN)
    armor = [sheet[(288+y)*width+368+x] for y in range(16) for x in range(16)]
    # Keep the armor silhouette and brighten the steel against the gray floor.
    shades = sorted({c for c in armor if c[3]}, key=lambda c: sum(c[:3]))
    steel = [(22,17,28), (42,35,50), (61,55,73), (82,78,95),
             (119,116,132), (160,161,172), (202,208,207), (246,246,216)]
    assert len(shades) == len(steel)
    # The last two cells of the cyan strip are the two star frames.
    teal = [(0,146,174), (19,198,221), (72,255,255)]
    palette = [(0,0,0)] + steel + teal + [(139,47,24), (255,111,16),
                                           (255,209,58), (255,255,236)]
    helmet = [shades.index(c)+1 if c[3] else 0 for c in armor]
    images = []
    for eye in (13, 14):
        pose = helmet.copy()
        for x in (5, 6, 9, 10):
            pose[8*16+x] = eye
        images.append(pose)
    pedestal = (
        "0001111111111000", "0018777777778100", "0176555555556710", "0154444444444510",
        "0011111111111100", "0001544444451000", "0001533663351000", "0001536556351000",
        "0001533663351000", "0001533333351000", "0016666666666100", "0154444444444510",
        "0122222222222210", "1666555555556661", "1444333333334441", "0111111111111110",
    )
    images.append([int(c) for row in pedestal for c in row])
    for left, ramp in ((384, (9,10,11)), (400, (9,10,11)),
                       (400, (13,14,15)), (384, (12,12,13))):
        star = [sheet[(144+y)*width+left+x] for y in range(16) for x in range(16)]
        images.append([ramp[teal.index(c[:3])] if c[3] else 0 for c in star])
    blob = bytearray()
    for top in (0, 8):
        for pixels in images:
            for left in (0, 8):
                blob.extend(encode_4bpp([pixels[(top+y)*16+left+x]
                                        for y in range(8) for x in range(8)]))
    for color in palette:
        blob.extend(struct.pack("<H", pack_field_assets.snes_color(color)))
    (out / "tower-objects.bin").write_bytes(blob)


def build_boss_back():
    """One 8x8 sprite. Black disk behind the boss bang, walker palette color 4."""
    rows = (
        "..####..",
        ".######.",
        "########",
        "########",
        "########",
        "########",
        ".######.",
        "..####..",
    )
    tile = [0] * 64
    for y, row in enumerate(rows):
        for x, bit in enumerate(row):
            if bit == "#":
                tile[y * 8 + x] = 4
    return encode_4bpp(tile)


def build_font():
    """Tiles start at sprite tile 32, after the eight walk poses."""
    blobs = []
    table = [0] * 128
    for index, (char, rows) in enumerate(GLYPHS.items()):
        tile = [0] * 64
        for y, row in enumerate(rows):
            for x, bit in enumerate(row):
                if bit == "1":
                    # Walker palette 13 is the near-white. Letters use it.
                    tile[y * 8 + x + 1] = 13
        blobs.append(encode_4bpp(tile))
        table[ord(char)] = 32 + index
    return b"".join(blobs), table


def build_digits(table):
    """Sprite tiles 96-105. The peon block owns 64-95."""
    blobs = []
    for index, (char, rows) in enumerate(DIGITS.items()):
        tile = [0] * 64
        for y, row in enumerate(rows):
            for x, bit in enumerate(row):
                if bit == "1":
                    tile[y * 8 + x + 1] = 13
        blobs.append(encode_4bpp(tile))
        table[ord(char)] = 96 + index
    return b"".join(blobs)


def ground_of(key, solid):
    """The battle background for this cell. Unknown ground stays forest."""
    if key.startswith("p"):
        return 1
    if key == "S" or key.startswith("s"):
        return 2
    if key.startswith("c"):
        return 4 if solid else 2
    if key == "W" or key.startswith("w"):
        return 4
    if key.startswith("v") or key.startswith("d") or key in {"F", "B", "C", "M"}:
        return 3
    return 0


def battle_zone(name, x, y, key, solid):
    """High nibble for battle pictures. Coast still stores ground; other encounter maps store a zone."""
    if name == "ashen-coast":
        return ground_of(key, solid)
    if name == "watchtower":
        if y >= 22:
            return 0
        if y >= 10:
            return 1
        return 2
    if name == "briarwild":
        if y <= 9:
            return 0
        if y >= 20:
            return 2
        return 1
    if name == "well-chamber":
        return 1 if y >= 10 else 0
    if name == "vault":
        if y <= 7:
            return 0
        if y <= 15:
            return 1
        return 2
    if name == "hollow-marches":
        if x >= 20:
            return 0
        if x <= 8:
            return 2
        return 1
    if name == "elarion":
        return 0 if y <= 8 else 1
    if name == "sahr-vey":
        if y <= 6:
            return 0
        if y >= 14:
            return 2
        return 1
    if name == "buried-empire":
        return 1 if y >= 8 else 0
    if name == "nivareth":
        if y <= 6:
            return 0
        if y >= 13:
            return 2
        return 1
    if name == "kharduum":
        if x <= 10:
            return 0
        if x >= 20:
            return 2
        return 1
    if name == "thalassar":
        if y <= 6:
            return 0
        if y >= 14:
            return 2
        return 1
    if name == "aetherion":
        if y <= 4:
            return 0
        if y >= 11:
            return 2
        return 1
    if name == "dominion":
        if y <= 7:
            return 0
        if y >= 16:
            return 2
        return 1
    return 0


def bake_field_wolf(source):
    from PIL import Image
    crop = Image.open(source).convert("RGBA").crop(PEON_CROP)
    pixels = list(crop.getdata())
    colors = sorted({p[:3] for p in pixels if p[3] >= 128})
    if len(colors) > 9:
        raise ValueError(f"field wolf uses {len(colors)} colors; elder owns slots 10-15")
    lookup = {color: i + 1 for i, color in enumerate(colors)}
    stand = [0 if p[3] < 128 else lookup[p[:3]] for p in pixels]
    blink = list(stand)
    fur = lookup[(84, 80, 69)]
    lid = lookup[(40, 40, 40)]
    for x in (5, 10):
        blink[6 * 16 + x] = fur
        blink[7 * 16 + x] = lid
    chr_data = bytearray(32 * 32)
    for frame, indices in enumerate((stand, blink, stand, stand, stand)):
        name = frame * 2
        for ty, tx, tid in ((0, 0, name), (0, 8, name + 1), (8, 0, name + 16), (8, 8, name + 17)):
            planar = bytearray(32)
            for y in range(8):
                for x in range(8):
                    color = indices[(ty + y) * 16 + tx + x]
                    mask = 0x80 >> x
                    for plane in range(4):
                        if color & (1 << plane):
                            planar[(y * 2 if plane < 2 else 16 + y * 2) + (plane & 1)] |= mask
            chr_data[tid * 32:tid * 32 + 32] = planar
    palette = [(0, 0, 0)] + colors + [(0, 0, 0)] * (15 - len(colors))
    pal_data = b"".join(struct.pack("<H", pack_field_assets.snes_color(c)) for c in palette)
    return bytes(chr_data), pal_data


def party_asm(out):
    """Tile numbers and the shared battle palette for the party.

    Each member's stand is the base tile. Windup, strike, victory, and death
    poses sit two, four, six, and eight names later. Tiles at or above 256
    keep their low byte in the OAM name and set attribute bit 0. Attribute
    $3A is OBJ palette 5, priority 3.
    """
    lines = [
        "",
        "; Battle sprites. Victory alternates stand and raised sword; zero HP uses",
        "; the prone pose from each character sheet.",
    ]
    for index, name in enumerate(PARTY_NAMES):
        base = pack_field_assets.PARTY_BASES[index]
        attr = 0x3A | (1 if base >= 256 else 0)
        lines.append(f".define {name}_ATTR ${attr:02X}")
        lines.append(f".define {name}_STAND {base & 0xFF}")
        lines.append(f".define {name}_WIND {(base + 2) & 0xFF}")
        lines.append(f".define {name}_HIT {(base + 4) & 0xFF}")
        lines.append(f".define {name}_WIN {(base + 6) & 0xFF}")
        lines.append(f".define {name}_DEAD {(base + 8) & 0xFF}")
    lines.append("PartyPal:")
    lines.append(f'\t.incbin "{(out / "party.pal").resolve().as_posix()}"')
    lines.append("PartyPalEnd:")
    # Reserve OAM slots 0-15 (64 bytes) so party heroes start at slot 16,
    # keeping target marker (slot 20) and damage digits (slot 21+) fixed.
    lines.append(".define PARTY_OAM_OFFSET 64")
    lines.append("PartyDst:")
    destinations = []
    offsets = []
    for index, base in enumerate(pack_field_assets.PARTY_BASES):
        destinations.append(0x6000 + base * 16)
        destinations.append(0x6000 + (base + 16) * 16)
    for index in range(len(PARTY)):
        offsets.append(index * 640)
        offsets.append(index * 640 + 320)
    lines.append("\t.dw " + ", ".join(f"${word:04X}" for word in destinations))
    lines.append("PartyOff:")
    lines.append("\t.dw " + ", ".join(str(word) for word in offsets))
    return "\n".join(lines) + "\n"


def party_data_asm(out):
    """Place the larger battle sprite blob in a roomy ROM bank."""
    return (
        '.section "PartyAssets" SUPERFREE\n'
        'PartyChr:\n'
        f'\t.incbin "{(out / "party.chr").resolve().as_posix()}"\n'
        '.ends\n'
    )


def whirlpool_vector(r2, progress):
    angle = 3.9 * progress**2 * math.exp(-r2 / 12500)
    scale = 256 * (1 - .87 * progress**2) * (1 - .65 * progress * math.exp(-r2 / 3400))
    return round(scale * math.cos(angle)), round(scale * math.sin(angle))


def whirlpool_tables(out):
    """Two direct HDMA streams per frame, one matrix per visible scanline."""
    # 72 refreshes including the four-frame battle upload and 16-frame reveal.
    frames = 72 - 4 - 16
    blob = bytearray()
    sections = []
    pointers = []
    for frame in range(frames):
        t = frame / 71
        progress = t / .79
        ab, cd = bytearray(), bytearray()
        for line in range(224):
            # Repeat mode advances to new data on every line, at most 127
            # lines per run. Pattern 3 writes two adjacent 16-bit registers.
            if line % 112 == 0:
                ab.append(0x80 | 112)
                cd.append(0x80 | 112)
            # A scanline can only sample a straight line. Weight the radius
            # toward the central part of the scene as the edges recede.
            y = line - 111.5
            # Fit the slope near the outer terrain and the intercept near
            # the vortex. A single radius would rotate each entire row.
            a, c = whirlpool_vector(y*y + 78**2, progress)
            d, minus_b = whirlpool_vector(y*y + 26**2, progress)
            ab.extend(struct.pack("<hh", a, -minus_b))
            cd.extend(struct.pack("<hh", c, d))
        ab.append(0)
        cd.append(0)
        # Keep each pair together so neither stream crosses a LoROM bank.
        label = f"Whirlpool{frame}"
        sections.extend([
            f'.section "{label}Data" superfree',
            f"{label}:",
            f'\t.incbin "{(out / "whirlpool.bin").resolve().as_posix()}" skip {len(blob)} read {len(ab)+len(cd)}',
            ".ends",
        ])
        blob.extend(ab + cd)
        fade = min(1, max(0, (t - .42) / .30))
        brightness = round(15 * (1 - fade*fade*(3 - 2*fade)))
        pointers.extend([f"\t.dw {label}", f"\t.db :{label}, {brightness}"])
    (out / "whirlpool.bin").write_bytes(blob)
    return [f"WhirlpoolFrames = {frames}", f"WhirlpoolStride = {len(ab)}",
            '.section "WhirlpoolIndex" superfree', "WhirlpoolIndex:", *pointers, ".ends", *sections]


def bake(out):
    out.mkdir(parents=True, exist_ok=True)
    sheets = load_sheets()
    maps = build_maps()
    used = []
    seen = set()
    for item in maps:
        for line in item["grid"]:
            for key in line:
                if key not in seen:
                    seen.add(key)
                    used.append(key)
    animations = pack_field_assets.load_animations()
    animated = {}
    for key in used:
        source, tile_id, _solid = CELLS[key]
        frames = animations.get(tile_id) if source == "over" else None
        if frames and len(frames) == 4:
            animated[tile_id] = frames
    pixels = {}
    frame_pixels = {}
    colors = {(0, 0, 0)}
    grounds = {
        "over": cell_pixels(sheets, "over", 0),
        "dun": cell_pixels(sheets, "dun", 4),
    }

    def paint(source, tile_id, key):
        cell = cell_pixels(sheets, source, tile_id)
        if key == "E":
            cell = rotate_cw(cell)
        ground = grounds["dun"] if key == "M" else grounds[source]
        # Transparent pixels stay the ground that tile sits on. Leaving them
        # empty paints black on the SNES, which is what split the cottage.
        painted = [
            pixel if pixel[3] >= 128 else ground[index]
            for index, pixel in enumerate(cell)
        ]
        if key.startswith(("path", "plaza")):
            painted = [
                (TOWN_ROAD[0], TOWN_ROAD[1], TOWN_ROAD[2], pixel[3])
                if pixel[:3] in TOWN_ROAD_FROM else pixel
                for pixel in painted
            ]
        return painted

    def is_town(key):
        return key.startswith(("keep", "plaza", "path")) or key in {"kael", "basin", "cottage"}

    for key in used:
        source, tile_id, _solid = CELLS[key]
        pixels[key] = paint(source, tile_id, key)
        if source == "over" and tile_id in animated and key != "E":
            frame_pixels[key] = [paint(source, frame_id, key) for frame_id, _duration in animated[tile_id]]
        if is_town(key):
            continue
        for pixel in pixels[key]:
            if pixel[3] >= 128:
                colors.add(quantize(pixel[:3]))
        for cell in frame_pixels.get(key, ()):
            for pixel in cell:
                if pixel[3] >= 128:
                    colors.add(quantize(pixel[:3]))
    # The village tiles would push the field past the menu palettes. Their new
    # shades sit on the nearest color the other maps already use.
    known = [color for color in colors if color != (0, 0, 0)]

    def snap_cell(cell):
        snapped = []
        for pixel in cell:
            if pixel[3] < 128:
                snapped.append(pixel)
                continue
            color = quantize(pixel[:3])
            if color not in colors:
                color = min(
                    known,
                    key=lambda other: sum((left - right) * (left - right) for left, right in zip(color, other)),
                )
            snapped.append((color[0], color[1], color[2], pixel[3]))
        return snapped

    for key in used:
        if not is_town(key):
            continue
        pixels[key] = snap_cell(pixels[key])
        if key in frame_pixels:
            frame_pixels[key] = [snap_cell(cell) for cell in frame_pixels[key]]
    durations = {duration for frames in animated.values() for _tile, duration in frames}
    if not durations:
        raise ValueError("story maps place no animated water")
    # One upload advances every animated tile, so they share this hold.
    water_anim = [(0, 300)]
    water_frames = [0, 1, 2, 3]
    if len(colors) > 256:
        raise ValueError(f"story tiles use {len(colors)} colors; 8bpp allows 256")
    # OBJ palettes 2-5 live at CGRAM $A0. A field color past 159 would share them.
    if len(colors) > 160:
        raise ValueError(f"story tiles use {len(colors)} colors; menu palettes start at 160")
    palette = [(0, 0, 0)] + sorted(color for color in colors if color != (0, 0, 0))
    lookup = {color: index for index, color in enumerate(palette)}

    chr_tiles = []
    tile_ids = {}
    cell_chars = {}
    def quadrants(cell):
        blocks = []
        for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
            blocks.append(tuple(
                0 if cell[(dy * 8 + y) * TILE + dx * 8 + x][3] < 128
                else lookup[quantize(cell[(dy * 8 + y) * TILE + dx * 8 + x][:3])]
                for y in range(8) for x in range(8)
            ))
        return blocks

    def place_static(block):
        index = tile_ids.get(block)
        if index is None:
            index = len(chr_tiles)
            tile_ids[block] = index
            chr_tiles.append(block)
        return index

    # A quadrant that changes between frames gets its own characters. The vblank
    # DMA writes the next frame there, so it cannot be shared with the grass.
    anim_series = []
    plan = {}
    for key in used:
        if key not in frame_pixels:
            plan[key] = [("s", block) for block in quadrants(pixels[key])]
            continue
        per_frame = [quadrants(cell) for cell in frame_pixels[key]]
        pieces = []
        for quadrant in range(4):
            series = [per_frame[frame][quadrant] for frame in range(4)]
            if all(block == series[0] for block in series):
                pieces.append(("s", series[0]))
            else:
                pieces.append(("a", len(anim_series)))
                anim_series.append(series)
        plan[key] = pieces
    for key, pieces in plan.items():
        chars = []
        for kind, payload in pieces:
            if kind == "s":
                chars.append(place_static(payload))
            else:
                chars.append(None)
        cell_chars[key] = chars
    water_base = len(chr_tiles)
    for series in anim_series:
        chr_tiles.append(series[0])
    for key, pieces in plan.items():
        chars = cell_chars[key]
        for index, (kind, payload) in enumerate(pieces):
            if kind == "a":
                chars[index] = water_base + payload
        cell_chars[key] = chars
    anim_bytes = len(anim_series) * 64
    bg_tiles = (0x6000 - 0x1000) // 32
    map_blobs = []
    col_blobs = []
    warp_blobs = []
    for item in maps:
        grid = item["grid"]
        height = len(grid)
        width = len(grid[0])
        subtile = item.get("subtile", {})
        collision = bytearray()
        for y, line in enumerate(grid):
            for x, key in enumerate(line):
                _source, _tile_id, solid = CELLS[key]
                # Bit 0 is a full wall; bits 1..3 hold half-cell edges (2 top,
                # 4 bottom, 6 left, 8 right) for 8px-offset buildings. The high
                # nibble is the battle zone. Ashen Coast still stores ground.
                flag = 1 if solid else subtile.get((x, y), 0)
                if item["name"] == "watchtower" and (x, y) == (9, 4):
                    flag = 1  # sigil pedestal on bare floor
                collision.append((battle_zone(item["name"], x, y, key, solid) << 4) | flag)
        if len(collision) != width * height:
            raise ValueError(item["name"])
        if "tilemap" in item:
            # The editor town has its own characters. The shared forest
            # tilemap would paint the wrong picture onto this collision.
            tilemap = item["tilemap"]
            if len(tilemap) != 64 * 64 * 2:
                raise ValueError(f"{item['name']} tilemap is {len(tilemap)} bytes")
        else:
            tilemap = bytearray(64 * 64 * 2)
            for map_y, line in enumerate(grid):
                for map_x, key in enumerate(line):
                    chars = cell_chars[key]
                    for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
                        word = snes_word_index(map_x * 2 + dx, map_y * 2 + dy)
                        struct.pack_into("<H", tilemap, word * 2, chars[dy * 2 + dx])
            tilemap = bytes(tilemap)
        map_blobs.append(tilemap if isinstance(tilemap, bytes) else bytes(tilemap))
        col_blobs.append(bytes(collision))
        warp_blobs.append(b"".join(bytes(warp) for warp in item["warps"]))

    forest_quest = stamp_veyrwood_quest(maps, map_blobs, col_blobs, chr_tiles, palette)
    if len(chr_tiles) > bg_tiles:
        raise ValueError(f"story field needs {len(chr_tiles)} characters; VRAM allows {bg_tiles}")
    # The shared field atlas serves several maps with different color sets.
    # Reserve OBJ palette 1 on map 0 without quantizing a single pixel.
    # Permute the shared palette and ALL references together, including the
    # Mode 7 snapshot and animated water. Other maps can still use $90-$9f.
    forest_tiles = {word & 1023 for word in struct.unpack("<4096H", map_blobs[0])}
    tower_tiles = {word & 1023 for word in struct.unpack("<4096H", map_blobs[1])}
    forest_tiles.update(forest_quest["crate"])  # drawn at runtime during the search
    used_colors = {pixel for i in forest_tiles for pixel in chr_tiles[i]}
    used_colors.update(pixel for series in anim_series for tile in series for pixel in tile)
    # Leave OBJ 0 ($80-$8f) free in the tower and OBJ 1 ($90-$9f) in the forest.
    # Tower-only terrain colors can occupy the forest sprite slots and vice versa.
    tower_colors = {pixel for i in tower_tiles for pixel in chr_tiles[i]}
    order = sorted(range(len(palette)), key=lambda i: i != 0 and i not in used_colors)
    for slot in range(128, 144):
        if order[slot] in tower_colors:
            spare = next(i for i in range(1, 128) if order[i] not in tower_colors)
            order[slot], order[spare] = order[spare], order[slot]
    remap = {old: new for new, old in enumerate(order)}
    if any(remap[i] >= 0x90 for i in used_colors):
        raise ValueError("Veyrwood and the tower need CGRAM $90-$9f for field party sprites")
    palette = [palette[i] for i in order]
    chr_tiles = [tuple(remap[i] for i in tile) for tile in chr_tiles]
    animation = [bytes(remap[i] for i in series[frame])
                 for frame in range(1, 4) for series in anim_series]
    anim_blob = b"".join(pack_field_assets.encode_8bpp_tile(tile) for tile in animation)
    (out / "story-anim.pix").write_bytes(b"".join(animation))
    chr_data = b"".join(pack_field_assets.encode_8bpp_tile(tile) for tile in chr_tiles)
    pix = bytearray()
    for tile in chr_tiles:
        pix.extend(tile)

    pal_blobs = []
    for region in REGIONS:
        shifted = [quantize(shift_color(color, region)) for color in palette]
        blob = b"".join(struct.pack("<H", pack_field_assets.snes_color(color)) for color in shifted)
        pal_blobs.append(blob + bytes(512 - len(blob)))

    actor_chr, actor_pal, _preview, _actor_colors, actor_colors = pack_field_assets.bake_actor(ACTOR)
    peon_chr, peon_pal = bake_field_wolf(PEON)
    # West windup and strike, indexed for the walker palette. They occupy the
    # two free frames after the peon's own poses. Battle draws them on palette 7.
    peon_chr = pack_field_assets.stamp_frames(peon_chr, ACTOR, ((4, 6), (7, 6)), actor_colors, 5)
    font_chr, glyph_table = build_font()
    digit_chr = build_digits(glyph_table)
    # The walker owns tiles 0-31 and the glyphs own 32-63. The peon is the next
    # 32-tile block, so its stand is sprite tile 64 and its blink is tile 66.
    # The menu frame and its m5x7 face follow the digits.
    if len(font_chr) != 32 * 32:
        raise ValueError(f"font is {len(font_chr)} bytes; the peon is placed at tile 64")
    menu_base = (len(actor_chr) + len(font_chr) + len(peon_chr) + len(digit_chr)) // 32
    window_chr, window_pal, window_asm, window_tiles, gold_rows, blue_rows = pack_window.bake_window(menu_base)
    actor_chr = actor_chr + font_chr + peon_chr + digit_chr + window_chr
    if actor_chr[96 * 32:106 * 32] != digit_chr:
        raise ValueError("damage digits are not at their advertised OBJ tile names 96-105")
    # Tile 511 is the blank OBJ name at VRAM word $7FF0.
    boss_back_tile = len(actor_chr) // 32
    if boss_back_tile >= 511:
        raise ValueError(f"boss mark backdrop tile {boss_back_tile} reaches the blank OBJ tile")
    actor_chr = actor_chr + build_boss_back()
    (out / "story.chr").write_bytes(chr_data)
    (out / "story.pix").write_bytes(pix)
    town_item = next(item for item in maps if item["name"] == "veyrwood-town")
    if town_item["index"] == 0:
        raise ValueError("Veyrwood town is map 0; fights start on the forest")
    if len(town_item["chr"]) % 64 or not 64 <= len(town_item["chr"]) <= 640 * 64:
        raise ValueError(f"town characters are {len(town_item['chr'])} bytes")
    if len(town_item["pal"]) != 512:
        raise ValueError("town palette is not 512 bytes")
    (out / "town.chr").write_bytes(town_item["chr"])
    (out / "town.pal").write_bytes(town_item["pal"])
    # One DMA. The town picture has to sit in a single bank with room to spare,
    # after graphics that already own that bank. A short length here would
    # read the next section into VRAM.
    town_len = len(town_item["chr"]) + len(town_item["pal"])
    col_len = sum(len(blob) for item, blob in zip(maps, col_blobs) if not item.get("veyrwood_atlas"))
    if len(chr_data) + town_len <= 0x8000:
        town_slot = "chr"
    elif len(pix) + town_len <= 0x8000:
        town_slot = "pix"
    elif town_len <= 0x8000:
        town_slot = "col"
    else:
        raise ValueError(
            f"town graphics are {town_len} bytes and do not fit beside story chr "
            f"({len(chr_data)}), story pix ({len(pix)}), or collision ({col_len})"
        )
    (out / "story-anim.chr").write_bytes(anim_blob)
    farm_asm = pack_town_interiors.farm_asm(town_item["interior_atlas"])
    from story_editor_maps import export_maps
    editor_palettes = {region: [quantize(shift_color(color, region)) for color in palette] for region in REGIONS}
    export_maps(out, maps, map_blobs, chr_tiles, editor_palettes, snes_word_index)
    town_item["interior_atlas"].write(out)
    for atlas in ("town", "interior"):
        (out / (atlas + ".pix")).write_bytes(capture_pixels((out / (atlas + ".chr")).read_bytes()))
    # FestivalDraw patches the live VRAM after the lantern quest. Capture
    # the same four lit lamps without stalling the field for a VRAM readback.
    lit_town = bytearray(map_blobs[town_item["index"]])
    for x, y in town_item["lamps"]:
        for n in range(4):
            word = snes_word_index(x*2 + n%2, y*2 + n//2)
            struct.pack_into("<H", lit_town, 2*word, town_item["tiles"]-4+n)
    check_capture_budget(town_item, lit_town)
    (out / "town-lit.map").write_bytes(lit_town)
    (out / "story.pal").write_bytes(b"".join(pal_blobs))
    (out / "story-actor.chr").write_bytes(actor_chr)
    (out / "window.pal").write_bytes(window_pal)
    # Restore battle menu palettes 4-7 via HDMA channel 7 (mode 3 -> $2121)
    # during scanlines 152-215, starting in the clear row-19 margin after
    # enemies end (row 18, y=151). Palette 4 finishes at y=167 (before row 24,
    # y=192), palette 5 at y=183 (row 25, y=200), palette 6 at y=199 (row 26,
    # y=208), and palette 7 at y=215 (row 27, y=216). Enemies use palettes 5-7
    # per distinct species and palette 4 as the shared per-slot flash palette.
    menu_pal_hdma = bytearray([
        127, 0x40, 0x40, 0x00, 0x00,
        25, 0x40, 0x40, 0x00, 0x00,
        0x80 | 64,
    ])
    for idx in range(0x40, 0x80):
        menu_pal_hdma.extend((idx, idx, window_pal[idx * 2], window_pal[idx * 2 + 1]))
    menu_pal_hdma.append(0x00)
    (out / "battle-menu-pal-hdma.bin").write_bytes(menu_pal_hdma)
    party_chr, party_pal = pack_field_assets.bake_party(PARTY)
    # The cursor and level arrow occupy OBJ tiles 364 and 365 above the party strips.
    party_end = max(pack_field_assets.PARTY_BASES) + 16 + 2 * len(pack_field_assets.PARTY_CELLS)
    if party_end > 364:
        raise ValueError("Actor graphics overlap battle UI tiles 364 and 365")
    (out / "party.chr").write_bytes(party_chr)
    (out / "party.pal").write_bytes(party_pal)
    (out / "window.inc").write_text(window_asm + party_asm(out))
    (out / "party-assets.inc").write_text(party_data_asm(out))
    pack_window.preview(out / "window-preview.png", window_tiles, gold_rows, blue_rows)
    # OBJ palette 6 is shared by wolf and elder. Palette 7 is the walker.
    (out / "story-actor.pal").write_bytes(peon_pal + actor_pal)
    _write_forest_elder(out)
    write_tower_objects(out)
    for item, blob, collision, warps in zip(maps, map_blobs, col_blobs, warp_blobs):
        # Zero is reserved for the border. Every field tile must have a
        # distinct byte-sized Mode 7 name, including the zoom-out margin.
        if item is town_item or item.get("veyrwood_atlas") or item.get("village"):
            check_capture_budget(item, blob)
        else:
            # A misaligned 16x16 sprite can touch nine private Mode 7 cells.
            # Reserve Kael and the active subject, or the map-specific residents.
            actors = {"veyrwood": 4, "watchtower": 3}.get(item["name"], 2)
            terrain = len(set(struct.unpack("<4096H", blob)))
            if terrain + actors * 9 > 255:
                raise ValueError(f"{item['name']} needs {terrain} terrain and "
                                 f"{actors * 9} actor tiles, Mode 7 allows 255")
        (out / f"story-{item['name']}.map").write_bytes(blob)
        (out / f"story-{item['name']}.col").write_bytes(collision)
        (out / f"story-{item['name']}.warps").write_bytes(warps)

    def source(name):
        return (out / name).resolve().as_posix()

    def town_asm():
        return [
            "TownChr:",
            f'\t.incbin "{source("town.chr")}"',
            "TownChrEnd:",
            "TownPal:",
            f'\t.incbin "{source("town.pal")}"',
            "TownPalEnd:",
        ]

    lines = [
        "; Generated by tools/pack_story_field.py; do not edit.",
        f"StoryMapCount = {len(maps)}",
        f".define WARP_NORTH_DOOR {pack_town_interiors.ENTER_NORTH}",
        f".define FIRST_VILLAGE_MAP {next(item['index'] for item in maps if item.get('village'))}",
        f".define FIRST_SERVICE_MAP {next(item['index'] for item in maps if item.get('shared_room'))}",
        f".define RUINS_MAP {next(item['index'] for item in maps if item['name'] == 'veyrwood-ruins')}",
        f".define FIRST_TOWN_INTERIOR {town_item['index'] + 1}",
        f".define TOWN_HOME_MAP {next(item['index'] for item in maps if item.get('role') == 'kael')}",
        f".define TOWN_FARM_MAP {next(item['index'] for item in maps if item.get('role') == 'farm')}",
        f".define BOSS_BACK_TILE {boss_back_tile & 0xff}",
        f".define BOSS_BACK_ATTR {0x3f if boss_back_tile >= 256 else 0x3e}",
        "",
        ".bank 11 slot 0",
        ".org $0000",
        '.section "StoryChrSection" force',
        "StoryChr:",
        f'\t.incbin "{source("story.chr")}"',
        "StoryChrEnd:",
    ]
    if town_slot == "chr":
        lines.extend(town_asm())
    lines.extend([
        ".ends",
        "",
        ".bank 12 slot 0",
        ".org $0000",
        '.section "StoryPix" force',
        "StoryPix:",
        f'\t.incbin "{source("story.pix")}"',
        "StoryPixEnd:",
    ])
    if town_slot == "pix":
        lines.extend(town_asm())
    lines.extend([
        ".ends",
        "",
        ".bank 10 slot 0",
        ".org $2000",
        '.section "StoryAnimPix" force',
        "StoryAnimPix:",
        f'\t.incbin "{source("story-anim.pix")}"',
        "StoryAnimPixOff:",
        f"\t.dw 0, {anim_bytes}, {anim_bytes * 2}",
        f".define STORY_ANIM_OFFSET {water_base * 64}",
        f".define STORY_ANIM_END {water_base * 64 + anim_bytes}",
        ".ends",
        "",
        ".bank 4 slot 0",
        ".org $0000",
        '.section "StoryShared" force',
        "StoryActorChr:",
        f'\t.incbin "{source("story-actor.chr")}"',
        "StoryActorChrEnd:",
        "StoryActorPal:",
        f'\t.incbin "{source("story-actor.pal")}"',
        "StoryActorPalEnd:",
        "ForestElderChr:",
        f'\t.incbin "{source("story-elder.chr")}"',
        "ForestElderChrEnd:",
        "WindowPal:",
        f'\t.incbin "{source("window.pal")}"',
        "WindowPalEnd:",
        ".ends",
        "",
        '.section "BattleMenuPalHdma" superfree',
        "BattleMenuPalHdma:",
        f'\t.incbin "{source("battle-menu-pal-hdma.bin")}"',
        ".ends",
        "",
        ".bank 16 slot 0",
        ".org $0000",
        '.section "StoryMapTables" force',
    ])
    for item in maps:
        lines.append(f"StoryWarp{item['index']}:")
        warp_path = source(f"story-{item['name']}.warps")
        lines.append(f'\t.incbin "{warp_path}"')
    lines.append("StoryHeads:")
    for item in maps:
        width = len(item["grid"][0])
        height = len(item["grid"])
        cam_x = max(0, width * TILE - 256)
        cam_y = max(0, height * TILE - 224)
        spawn_x, spawn_y = item["spawn"]
        spawn_px, spawn_py = item.get("spawn_at", (spawn_x * TILE + 4, spawn_y * TILE + 1))
        lines.append(f"\t; {item['index']} {item['name']} {item['region']}")
        lines.append(f"\t.dw {width}, {height}, {cam_x}, {cam_y}")
        lines.append(f"\t.db {REGIONS.index(item['region'])}, {len(item['warps'])}")
        lines.append(f"\t.dw StoryName{item['index']}")
        lines.append(f"\t.dw StoryMap{item.get('shared_room', item['index'])}")
        lines.append(f"\t.db :StoryMap{item.get('shared_room', item['index'])}, 0")
        lines.append(f"\t.dw StoryCol{item.get('shared_room', item['index'])}")
        lines.append(f"\t.db :StoryCol{item.get('shared_room', item['index'])}, 0")
        lines.append(f"\t.dw StoryWarp{item['index']}")
        lines.append(f"\t.db :StoryWarp{item['index']}, 0")
        lines.append(f"\t.dw {spawn_px}, {spawn_py}")
        lines.append(f"\t.dw StorySign{item['index']}")
        lines.append(f"\t.db :StorySign{item['index']}, {len(item['signs'])}")
    # 16 bytes per map, indexed by map_id << 4. LoadStoryMap uses that shift.
    # Bytes 10-12 select a dedicated packed capture atlas (zero for animated
    # terrain). Bytes 13-15 optionally select the lit festival nametable.
    # Desaturate only the background colors of the abandoned town.
    lines.append("RuinsPal:")
    for color, in struct.iter_unpack("<H", town_item["pal"]):
        r,g,b = color & 31, color >> 5 & 31, color >> 10 & 31
        ash = (2*r + 3*g + b) // 8
        lines.append(f"\t.dw {((ash*3+r)//4) + (ash << 5) + (((ash*3+b)//4) << 10)}")
    lines.append("StoryGfx:")
    for item in maps:
        lines.append(f"\t; {item['index']} {item['name']}")
        graphics = "Interior" if item.get("veyrwood_atlas") else "Town" if item is town_item or item.get("village") else None
        if graphics:
            lines.append(f"\t.dw {graphics}ChrEnd-{graphics}Chr")
            lines.append(f"\t.dw {graphics}Chr")
            lines.append(f"\t.db :{graphics}Chr, 0")
            pal = "Ruins" if item["name"] == "veyrwood-ruins" else graphics
            lines.append(f"\t.dw {pal}Pal")
            lines.append(f"\t.db :{pal}Pal, 0")
        else:
            region = REGIONS.index(item["region"])
            lines.append("\t.dw StoryChrEnd-StoryChr")
            lines.append("\t.dw StoryChr")
            lines.append("\t.db :StoryChr, 0")
            lines.append(f"\t.dw StoryPal+{region * 512}")
            lines.append("\t.db :StoryPal, 0")
        for label in (graphics + "Pix" if graphics else None,
                      "TownLitMap" if item is town_item else None):
            if label:
                lines.extend([f"\t.dw {label}", f"\t.db :{label}"])
            else:
                lines.append("\t.db 0, 0, 0")
    lines.append("StoryGfxEnd:")
    lines.append(".assert StoryGfxEnd-StoryGfx == StoryMapCount*16")
    lines.append("StoryGlyph:")
    for start in range(0, 128, 16):
        chunk = ", ".join(str(value) for value in glyph_table[start:start + 16])
        lines.append(f"\t.db {chunk}")
    for item in maps:
        lines.append(f"StoryName{item['index']}:")
        lines.append(f"\t.db \"{item['title']}\", 0")
        lines.append(f"StorySign{item['index']}:")
        for sign_index, (x, y, text) in enumerate(item["signs"]):
            label = f"StoryLine{item['index']}_{sign_index}"
            lines.append(f"\t.db {x}, {y}")
            lines.append(f"\t.dw {label}")
        for sign_index, (_x, _y, text) in enumerate(item["signs"]):
            label = f"StoryLine{item['index']}_{sign_index}"
            pieces = text.split("|")
            encoded = ",1,".join(f"\"{piece}\"" for piece in pieces)
            lines.append(f"{label}:")
            lines.append(f"\t.db {encoded}, 0")
    hold = max(1, (water_anim[0][1] * 60 + 500) // 1000)
    vram = 0x1000 + water_base * 32
    open_map = next(item["index"] for item in maps if item["name"] == "veyrwood-town")
    lines.append(f".define STORY_OPEN_MAP {open_map}")
    well_map = next(item["index"] for item in maps if item["name"] == "well-chamber")
    lines.append(f".define STORY_WELL_MAP {well_map}")
    lines.append(f".define TOWN_WELL_X {pack_veyrwood_town.WELL[0]}")
    lines.append(f".define TOWN_WELL_Y {pack_veyrwood_town.WELL[1]}")
    for name, (x, y) in (("SHIP", town_item["services"]["shipping-bin"]),
                        ("BOARD", town_item["services"]["job-board"])):
        lines.append(f".define TOWN_{name}_X {x}")
        lines.append(f".define TOWN_{name}_Y {y}")
    lines.append(f".define FESTIVAL_LAMP {town_item['tiles'] - 4}")
    for name in pack_veyrwood_town.FESTIVAL_OBJECTS:
        x, y = town_item["services"][name]
        lines.append(f".define FESTIVAL_{name.upper()}_X {x}")
        lines.append(f".define FESTIVAL_{name.upper()}_Y {y}")
        lines.append(f".define FESTIVAL_{name.upper()}_VRAM {pack_veyrwood_town._snes_word(x*2, y*2)}")
    for index, (x, y) in enumerate(town_item["lamps"]):
        lines.append(f".define TOWN_LAMP{index}_VRAM {pack_veyrwood_town._snes_word(x*2, y*2)}")
    for name, (x, y) in forest_quest["sites"].items():
        lines.append(f".define FOREST_{name.upper()}_X {x}")
        lines.append(f".define FOREST_{name.upper()}_Y {y}")
        lines.append(f".define FOREST_{name.upper()}_VRAM {snes_word_index(x*2, y*2)}")
    lines.append("ForestSiteChars:")
    for chars in forest_quest["grass"]:
        lines.append("\t.dw " + ", ".join(str(word) for word in chars))
    lines.append("ForestCrateChars:")
    lines.append("\t.dw " + ", ".join(str(word) for word in forest_quest["crate"]))
    # Index by actual map ID. Multiple doors may share a service.
    services = {"inn": "TOWN_PAID_REST", "general store": "TOWN_HERB",
                "apothecary": "TOWN_POTION", "weapon shop": "TOWN_WEAPONS",
                "armor shop": "TOWN_ARMOR"}
    lines.extend(["TownServiceByMap:", "    .db " + ", ".join(
        services.get(item.get("role"), "0") for item in maps)])
    lines.append(f".define FIELD_ANIM_HOLD {hold}")
    lines.append(f".define FIELD_ANIM_FRAMES {len(water_frames)}")
    lines.append(f".define FIELD_ANIM_BYTES {anim_bytes}")
    lines.append(f".define FIELD_ANIM_VRAM ${vram:04X}")
    for item in maps:
        if item.get("veyrwood_atlas") and not item.get("shared_room"):
            col_path = source(f"story-{item['name']}.col")
            lines.extend([
                f"StoryCol{item['index']}:",
                f'\t.incbin "{col_path}"',
            ])
    lines.extend([
        "InteriorPal:",
        f'\t.incbin "{source("interior.pal")}"',
        *farm_asm,
        ".ends",
        "",
        ".bank 17 slot 0",
        ".org $0000",
        '.section "InteriorGraphics" force',
        "InteriorChr:",
        f'\t.incbin "{source("interior.chr")}"',
        "InteriorChrEnd:",
    ])
    lines.append(".ends")
    # Collision grids are streamed through their bank byte at runtime, so keep
    # them in their own free bank instead of crowding shared story data.
    lines.extend(["", ".bank 26 slot 0", ".org $0000", '.section "StoryCollision" superfree'])
    for item in maps:
        if item.get("veyrwood_atlas"):
            continue
        lines.append(f"StoryCol{item['index']}:")
        col_path = source(f"story-{item['name']}.col")
        lines.append(f'\t.incbin "{col_path}"')
    lines.append(".ends")
    if town_slot == "col":
        lines.extend([".bank 15 slot 0", ".org $0000", '.section "TownGraphics" force'])
        lines.extend(town_asm())
        lines.append(".ends")
    # The animation is too big for bank 4. Bank 3 is empty in the story ROM.
    lines.append("")
    lines.append(".bank 3 slot 0")
    lines.append(".org $0000")
    lines.append('.section "StoryAnim" force')
    lines.append("FieldAnimChr:")
    lines.append(f'\t.incbin "{source("story-anim.chr")}"')
    lines.append("FieldAnimSrc:")
    lines.append(f"\t.dw StoryChr+{water_base * 64}")
    lines.append("\t.db :StoryChr")
    for frame_index in range(1, len(water_frames)):
        lines.append(f"\t.dw FieldAnimChr+{(frame_index - 1) * anim_bytes}")
        lines.append("\t.db :FieldAnimChr")
    lines.append("StoryPal:")
    lines.append(f'\t.incbin "{source("story.pal")}"')
    lines.append("StoryPalEnd:")
    lines.append(".ends")
    size_flags = [0] * 8
    for sprite in range(16 + len(PARTY_NAMES)):
        size_flags[sprite // 4] |= 2 << (2 * (sprite & 3))
    lines.extend([
        "",
        '.section "BattleOamSetup" superfree',
        "BattleSetOamSizeFlags:",
        "\tphp",
        "\tsep #$20",
        "\t.accu 8",
        "\tstz $2102",
        "\tlda #$01",
        "\tsta $2103",
    ])
    for value in size_flags:
        lines.extend([f"\tlda #${value:02X}", "\tsta $2104"])
    lines.extend([
        "\tplp",
        "\trtl",
        ".ends",
    ])
    for item in maps:
        if item.get("shared_room"):
            continue
        if item.get("veyrwood_atlas"):
            interior_index = item["index"] - town_item["index"] - 1
            bank = 18 + interior_index // 4
            org = (interior_index % 4) * 0x2000
        else:
            bank = 5 + item["index"] // 3
            org = (item["index"] % 3) * 0x2000
        map_path = source(f"story-{item['name']}.map")
        # Bank 10 at $2000 is the water animation, bank 2 is the song, and
        # battle art fills 13 and 14. The town map takes whatever 8KB is left.
        if item.get("village") or (bank == 10 and org == 0x2000):
            lines.extend([
                "",
                f'.section "StoryMapSection{item["index"]}" superfree',
                f"StoryMap{item['index']}:",
                f'\t.incbin "{map_path}"',
                ".ends",
            ])
            continue
        lines.extend([
            "",
            f".bank {bank} slot 0",
            f".org ${org:04X}",
            f'.section "StoryMapSection{item["index"]}" force',
            f"StoryMap{item['index']}:",
            f'\t.incbin "{map_path}"',
            ".ends",
        ])
    for label, filename in (("TownPix", "town.pix"), ("InteriorPix", "interior.pix"),
                            ("TownLitMap", "town-lit.map")):
        lines.extend([f'.section "{label}" superfree', f"{label}:",
                      f'\t.incbin "{source(filename)}"', '.ends'])
    lines.extend(whirlpool_tables(out))
    (out / "story-field.inc").write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"story atlas {len(maps)} maps, {len(chr_tiles)} characters, {len(palette)} colors")


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: pack_story_field.py OUTDIR")
    bake(Path(sys.argv[1]))


if __name__ == "__main__":
    main()
