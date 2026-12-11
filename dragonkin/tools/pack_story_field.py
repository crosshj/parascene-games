#!/usr/bin/env python3
"""Bake the story atlas from existing Puny tiles.

Reads the overworld and dungeon sheets. Writes shifted palettes, tilemaps,
and collision into the build directory. Does not modify the source sheets.
The ROM uploads those files; it does not recolor or restamp them.
"""
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "runner" / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_field_assets
import pack_sprites

TILE = 16
OVER = Path(__file__).resolve().parents[1] / "assets" / "punyworld-overworld-tileset.png"
DUN = Path(__file__).resolve().parents[1] / "assets" / "PUNY_DUNGEON_v1" / "punyworld-dungeon-tileset.png"
ACTOR = Path(__file__).resolve().parents[1] / "assets" / "Puny-Characters" / "Human-Worker-Cyan.png"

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
PATH_JOINS = {"P", "D", "C"}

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

CELLS = {
    "G": ("over", 0, False),
    "W": ("over", 305, True),
    "S": ("over", 50, False),
    "F": ("dun", 0, False),
    "B": ("dun", 52, True),
    "D": ("over", 848, False),
    "C": ("dun", 462, False),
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
    if x0 + TILE > width:
        raise ValueError(f"{source} tile {tile_id} is outside the sheet")
    return [pixels[(y0 + y) * width + x0 + x] for y in range(TILE) for x in range(TILE)]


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


def row(grid, y, x0, x1, kind):
    for x in range(x0, x1 + 1):
        grid[y][x] = kind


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


def build_maps():
    """Each map is ground, warps, a region name, and the opening spawn."""
    maps = []

    grid = blank(30, 30, "G")
    carve_border(grid, "G")
    column(grid, 15, 8, 28, "P")
    row(grid, 2, 15, 27, "P")
    column(grid, 28, 2, 2, "P")
    row(grid, 22, 2, 27, "W")
    row(grid, 22, 14, 16, "D")
    row(grid, 14, 26, 27, "W")
    house(grid, 11, 12)
    grid[16][16] = "C"
    grid[29][15] = "P"
    grid[1][28] = "P"
    grid[1][29] = "P"
    maps.append({
        "name": "veyrwood",
        "region": "woods",
        "grid": grid,
        "spawn": (15, 10),
        "warps": [(15, 29, 2, 15, 1, 0), (28, 1, 1, 8, 28, 0), (16, 16, 4, 8, 2, 1)],
    })

    grid = blank(16, 30, "F")
    carve_border(grid, "F", "B")
    column(grid, 8, 2, 28, "F")
    grid[29][8] = "F"
    maps.append({
        "name": "watchtower",
        "region": "woods",
        "grid": grid,
        "spawn": (8, 20),
        "warps": [(8, 29, 0, 28, 2, 0)],
    })

    grid = blank(30, 30, "G")
    carve_border(grid, "G")
    column(grid, 15, 1, 28, "P")
    row(grid, 15, 1, 15, "P")
    house(grid, 18, 12)
    grid[0][15] = "P"
    grid[29][15] = "P"
    grid[15][1] = "D"
    grid[15][0] = "D"
    maps.append({
        "name": "briarwild",
        "region": "woods",
        "grid": grid,
        "spawn": (15, 8),
        "warps": [(15, 0, 0, 15, 28, 0), (15, 29, 3, 15, 1, 0), (1, 15, 6, 27, 10, 0)],
    })

    grid = blank(30, 30, "G")
    carve_border(grid, "G")
    for y in range(19, 30):
        row(grid, y, 0, 29, "W")
    column(grid, 15, 1, 18, "P")
    house(grid, 10, 8)
    grid[0][15] = "P"
    grid[18][15] = "D"
    maps.append({
        "name": "ashen-coast",
        "region": "coast",
        "grid": grid,
        "spawn": (15, 6),
        "warps": [(15, 0, 2, 15, 28, 0), (15, 18, 13, 15, 1, 0)],
    })

    grid = blank(16, 16, "F")
    carve_border(grid, "F", "B")
    column(grid, 8, 1, 14, "F")
    grid[2][8] = "C"
    grid[13][8] = "C"
    maps.append({
        "name": "well-chamber",
        "region": "under",
        "grid": grid,
        "spawn": (8, 8),
        "warps": [(8, 2, 0, 16, 16, 1), (8, 13, 5, 8, 2, 1)],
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
    grid[1][15] = "F"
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
    grid[15][15] = "F"
    grid[1][15] = "F"
    maps.append({
        "name": "aetherion",
        "region": "sky",
        "grid": grid,
        "spawn": (15, 8),
        "warps": [(15, 15, 7, 15, 2, 0), (15, 1, 15, 12, 22, 0)],
    })

    grid = blank(24, 24, "F")
    carve_border(grid, "F", "B")
    column(grid, 12, 2, 22, "F")
    grid[23][12] = "F"
    maps.append({
        "name": "dominion",
        "region": "sky",
        "grid": grid,
        "spawn": (12, 12),
        "warps": [(12, 23, 14, 15, 2, 0)],
    })

    for item in maps:
        item["grid"] = resolve_trees(resolve_paths(item["grid"]))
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
            if side:
                check_stair_landings(item, warp_x, warp_y, other, dest_x, dest_y)
            else:
                if CELLS[other["grid"][dest_y][dest_x]][2]:
                    raise ValueError(f"{item['name']} lands on solid ground in {other['name']}")
                for other_x, other_y, *_rest in other["warps"]:
                    if (dest_x, dest_y) == (other_x, other_y):
                        raise ValueError(f"{item['name']} lands on a warp in {other['name']}")
    return maps


def check_stair_landings(source, warp_x, warp_y, dest, dest_x, dest_y):
    """Walking up onto a stair lands above the next one. Walking down lands below it."""
    height = len(source["grid"])
    width = len(source["grid"][0])
    dest_h = len(dest["grid"])
    dest_w = len(dest["grid"][0])
    warp_cells = {(entry[0], entry[1]) for entry in dest["warps"]}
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


def bake(out):
    out.mkdir(parents=True, exist_ok=True)
    sheets = load_sheets()
    pixels = {}
    colors = {(0, 0, 0)}
    grounds = {
        "over": cell_pixels(sheets, "over", 0),
        "dun": cell_pixels(sheets, "dun", 0),
    }
    for key, (source, tile_id, _solid) in CELLS.items():
        cell = cell_pixels(sheets, source, tile_id)
        ground = grounds[source]
        # Transparent pixels stay the ground that tile sits on. Leaving them
        # empty paints black on the SNES, which is what split the cottage.
        pixels[key] = [
            pixel if pixel[3] >= 128 else ground[index]
            for index, pixel in enumerate(cell)
        ]
        for pixel in cell:
            if pixel[3] >= 128:
                colors.add(quantize(pixel[:3]))
    if len(colors) > 256:
        raise ValueError(f"story tiles use {len(colors)} colors; 8bpp allows 256")
    palette = [(0, 0, 0)] + sorted(color for color in colors if color != (0, 0, 0))
    lookup = {color: index for index, color in enumerate(palette)}

    chr_tiles = []
    tile_ids = {}
    cell_chars = {}
    for key, cell in pixels.items():
        chars = []
        for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
            block = tuple(
                0 if cell[(dy * 8 + y) * TILE + dx * 8 + x][3] < 128
                else lookup[quantize(cell[(dy * 8 + y) * TILE + dx * 8 + x][:3])]
                for y in range(8) for x in range(8)
            )
            index = tile_ids.get(block)
            if index is None:
                index = len(chr_tiles)
                tile_ids[block] = index
                chr_tiles.append(block)
            chars.append(index)
        cell_chars[key] = chars
    chr_data = b"".join(pack_field_assets.encode_8bpp_tile(tile) for tile in chr_tiles)

    maps = build_maps()
    map_blobs = []
    col_blobs = []
    warp_blobs = []
    for item in maps:
        grid = item["grid"]
        height = len(grid)
        width = len(grid[0])
        tilemap = bytearray(64 * 64 * 2)
        collision = bytearray()
        for map_y, line in enumerate(grid):
            for map_x, key in enumerate(line):
                _source, _tile_id, solid = CELLS[key]
                collision.append(1 if solid else 0)
                chars = cell_chars[key]
                for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
                    word = snes_word_index(map_x * 2 + dx, map_y * 2 + dy)
                    struct.pack_into("<H", tilemap, word * 2, chars[dy * 2 + dx])
        if len(collision) != width * height:
            raise ValueError(item["name"])
        map_blobs.append(bytes(tilemap))
        col_blobs.append(bytes(collision))
        warp_blobs.append(b"".join(bytes(warp) for warp in item["warps"]))

    pal_blobs = []
    for region in REGIONS:
        shifted = [quantize(shift_color(color, region)) for color in palette]
        blob = b"".join(struct.pack("<H", pack_field_assets.snes_color(color)) for color in shifted)
        pal_blobs.append(blob + bytes(512 - len(blob)))

    actor_chr, actor_pal, _preview, _colors = pack_field_assets.bake_actor(ACTOR)
    (out / "story.chr").write_bytes(chr_data)
    (out / "story.pal").write_bytes(b"".join(pal_blobs))
    (out / "story-actor.chr").write_bytes(actor_chr)
    (out / "story-actor.pal").write_bytes(actor_pal)
    for item, blob, collision, warps in zip(maps, map_blobs, col_blobs, warp_blobs):
        (out / f"story-{item['name']}.map").write_bytes(blob)
        (out / f"story-{item['name']}.col").write_bytes(collision)
        (out / f"story-{item['name']}.warps").write_bytes(warps)

    def source(name):
        return (out / name).resolve().as_posix()

    lines = [
        "; Generated by tools/pack_story_field.py; do not edit.",
        f"StoryMapCount = {len(maps)}",
        "",
        ".bank 4 slot 0",
        '.org $0000',
        '.section "StoryShared" force',
        "StoryChr:",
        f'\t.incbin "{source("story.chr")}"',
        "StoryChrEnd:",
        "StoryPal:",
        f'\t.incbin "{source("story.pal")}"',
        "StoryPalEnd:",
        "StoryActorChr:",
        f'\t.incbin "{source("story-actor.chr")}"',
        "StoryActorChrEnd:",
        "StoryActorPal:",
        f'\t.incbin "{source("story-actor.pal")}"',
        "StoryActorPalEnd:",
    ]
    for item in maps:
        lines.append(f"StoryCol{item['index']}:")
        lines.append(f'\t.incbin "{source(f"story-{item["name"]}.col")}"')
    for item in maps:
        lines.append(f"StoryWarp{item['index']}:")
        lines.append(f'\t.incbin "{source(f"story-{item["name"]}.warps")}"')
    lines.append("StoryHeads:")
    for item in maps:
        width = len(item["grid"][0])
        height = len(item["grid"])
        cam_x = max(0, width * TILE - 256)
        cam_y = max(0, height * TILE - 224)
        spawn_x, spawn_y = item["spawn"]
        lines.append(f"\t; {item['index']} {item['name']} {item['region']}")
        lines.append(f"\t.dw {width}, {height}, {cam_x}, {cam_y}")
        lines.append(f"\t.db {REGIONS.index(item['region'])}, {len(item['warps'])}")
        lines.append("\t.dw 0")
        lines.append(f"\t.dw StoryMap{item['index']}")
        lines.append(f"\t.db :StoryMap{item['index']}, 0")
        lines.append(f"\t.dw StoryCol{item['index']}")
        lines.append(f"\t.db :StoryCol{item['index']}, 0")
        lines.append(f"\t.dw StoryWarp{item['index']}")
        lines.append(f"\t.db :StoryWarp{item['index']}, 0")
        lines.append(f"\t.dw {spawn_x * TILE + 4}, {spawn_y * TILE + 1}")
        lines.append("\t.dw 0, 0")
    lines.append(".ends")
    for item in maps:
        bank = 5 + item["index"] // 3
        org = (item["index"] % 3) * 0x2000
        lines.extend([
            "",
            f".bank {bank} slot 0",
            f".org ${org:04X}",
            f'.section "StoryMapSection{item["index"]}" force',
            f"StoryMap{item['index']}:",
            f'\t.incbin "{source(f"story-{item["name"]}.map")}"',
            ".ends",
        ])
    (out / "story-field.inc").write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"story atlas {len(maps)} maps, {len(chr_tiles)} characters, {len(palette)} colors")


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: pack_story_field.py OUTDIR")
    bake(Path(sys.argv[1]))


if __name__ == "__main__":
    main()
