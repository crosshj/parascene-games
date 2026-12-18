"""Draw and pack Veyrwood's cutaway rooms into one shared SNES character set."""

import struct
import json
from tile_sheets import ROOT, object_library, resolve_grid

from PIL import Image, ImageDraw

from pack_field_assets import encode_8bpp_tile, snes_color, snes_word_index

WIDTH, HEIGHT = 16, 14
CELL = 16
INK = "#302222"
DARK = "#51332b"
WOOD = "#8b5339"
HONEY = "#ba8051"
GOLD = "#e3ab69"
LINEN = "#f7deb3"
GLASS = "#507582"
LIGHT = "#90bdac"
ROOF_ACCENTS = {"n": "#ba823d", "w": "#ad652e", "c": "#84753d", "p": "#766280"}
WALL_INK = {"n": "#efe6d4", "w": "#f6e6c4", "c": "#d6e0ec"}
COUNTERS = {"weapon shop", "armor shop", "guild", "carpenter", "smithy", "clinic", "clothier", "farm supply",
            "general store", "apothecary", "fish shop", "market"}
SHOP_KEEPERS = {"inn", "general store", "apothecary", "weapon shop", "armor shop"}
KEEPER_SPRITE = Image.open(ROOT / "assets/Puny-Characters/Character-Base.png").convert("RGBA").crop((8, 8, 24, 24))
FARM_WIDTH, FARM_HEIGHT = 31, 30
FARM_ENTRANCE = (FARM_WIDTH // 2, FARM_HEIGHT - 1)
FARM_SPAWN = (FARM_ENTRANCE[0], FARM_ENTRANCE[1] - 1)
FARM_LAYOUT = ROOT / "assets/veyrwood-farm.json"
ENTER_NORTH = 5
EXIT_SOUTH = 4
HALF_X = 0x80


def room_colors(sheet):
    if sheet == "ff1-inn-red":
        return "#aa554a", WALL_INK["w"]
    pair = sheet.removeprefix("ff1-cottage").split("-")[1:2]
    wall, roof = pair[0] if pair and len(pair[0]) == 2 else "nn"
    return ROOF_ACCENTS[roof], WALL_INK[wall]


def draw_room(role, number, sheet):
    """Return a pixel image and its matching 16x16 collision grid."""
    image = Image.new("RGB", (WIDTH * CELL, HEIGHT * CELL))
    draw = ImageDraw.Draw(image)
    grid = [["keepn"] * WIDTH for _ in range(HEIGHT)]
    left, right = (3, 12) if role == "house" else (1, 14)
    top, floor, bottom = 2, 4, 11
    accent, plaster = room_colors(sheet)
    door = 8

    def rect(x, y, w, h, color):
        draw.rectangle((x, y, x + w - 1, y + h - 1), fill=color)

    def block(x, y, w=1, h=1):
        for row in grid[y:y + h]:
            row[x:x + w] = ["keepn"] * w

    x0, x1 = left * CELL, (right + 1) * CELL
    for y in range(floor, bottom + 1):
        grid[y][left:right + 1] = ["G"] * (right - left + 1)
    for y in range(floor * CELL, (bottom + 1) * CELL, 4):
        rect(x0, y, x1 - x0, 4, WOOD if y % 8 else HONEY)
        rect(x0, y + 3, x1 - x0, 1, DARK)
        for x in range(x0 + (8 if y % 8 else 0), x1, 16):
            rect(x, y, 1, 3, DARK)
            rect(x + 2, y + 1, 4, 1, HONEY)
    rect(x0, floor * CELL, 2, (bottom + 1 - floor) * CELL, GOLD)
    rect(x1 - 2, floor * CELL, 2, (bottom + 1 - floor) * CELL, GOLD)
    rect(x0, (bottom + 1) * CELL - 2, x1 - x0, 2, GOLD)

    rect(x0, top * CELL, x1 - x0, (floor - top) * CELL, plaster)
    for x in range(x0, x1, 32):
        rect(x, top * CELL, 3, 32, WOOD)
        rect(x + 3, top * CELL + 2, 1, 23, HONEY)
    rect(x1 - 3, top * CELL, 3, 32, WOOD)
    for y, color in ((32, DARK), (35, GOLD), (57, HONEY), (60, WOOD), (63, DARK)):
        rect(x0, y, x1 - x0, 2 if y != 63 else 1, color)
    for window in (left + 1, right - 1):
        x = window * CELL
        rect(x, 40, 16, 16, DARK)
        rect(x + 2, 42, 12, 12, GLASS)
        rect(x + 3, 43, 4, 4, LIGHT)
        rect(x + 8, 48, 5, 1, LIGHT)
        rect(x + 7, 42, 2, 12, LINEN)
        rect(x + 2, 47, 12, 1, LINEN)
        rect(x - 1, 55, 18, 2, HONEY)

    def bed(x, y):
        block(x, y, h=2)
        x, y = x * CELL, y * CELL
        rect(x + 1, y + 1, 14, 30, DARK)
        rect(x + 2, y + 2, 12, 27, HONEY)
        rect(x + 3, y + 6, 10, 6, LINEN)
        rect(x + 3, y + 12, 10, 15, accent)
        rect(x + 3, y + 13, 10, 2, LINEN)
        rect(x + 3, y + 24, 10, 1, GOLD)
        rect(x + 1, y + 28, 14, 2, WOOD)

    def table(x, y, cells=1):
        block(x, y, cells)
        x, y = x * CELL, y * CELL
        width = cells * CELL
        rect(x + 1, y + 3, width - 2, 12, DARK)
        rect(x + 2, y + 2, width - 4, 10, HONEY)
        rect(x + 3, y + 3, width - 6, 1, GOLD)
        rect(x + width // 2 - 3, y + 5, 6, 4, LINEN)
        rect(x + width // 2 - 1, y + 5, 2, 2, accent)

    def cabinet(x, y, cells=1):
        block(x, y, cells)
        for col in range(x, x + cells):
            px, py = col * CELL, y * CELL
            rect(px + 1, py, 14, 15, DARK)
            rect(px + 2, py + 1, 12, 3, GOLD)
            rect(px + 3, py + 5, 10, 8, WOOD)
            rect(px + 7, py + 7, 2, 2, GOLD)

    def rug(x, y, w, h):
        rect(x, y, w, h, DARK)
        rect(x + 2, y + 1, w - 4, h - 2, accent)
        draw.rectangle((x + 4, y + 3, x + w - 5, y + h - 4), outline=GOLD)
        for px in range(x + 8, x + w - 6, 8):
            draw.polygon([(px, y + h // 2 - 3), (px + 2, y + h // 2),
                          (px, y + h // 2 + 3), (px - 2, y + h // 2)], fill=LINEN)

    def keeper(x, y):
        block(x, y)
        image.paste(KEEPER_SPRITE, (x * CELL, y * CELL), KEEPER_SPRITE)

    if role == "kael":
        bed(3, 4)
        cabinet(4, 4)
        block(9, 4)
        rect(146, 64, 12, 12, DARK)
        rect(147, 65, 10, 9, LINEN)
        rect(147, 65, 10, 2, "#a05243")
        for x in (149, 152, 155):
            rect(x, 69, 1, 4, HONEY)
        cabinet(11, 4, 2)
        rect(67, 66, 10, 5, LINEN)  # Open diary
        rect(72, 66, 1, 5, DARK)
        rect(178, 65, 12, 8, INK)  # Stove top
        rect(180, 67, 3, 3, HONEY)
        rect(185, 67, 3, 3, HONEY)
        rect(193, 64, 14, 15, GLASS)  # Refrigerator
        rect(194, 65, 12, 5, plaster)
        rect(194, 72, 12, 6, plaster)
        rect(203, 67, 2, 2, GLASS)
        rect(203, 73, 2, 2, GLASS)
        table(6, 6, 2)
        cabinet(3, 8)
        cabinet(12, 8)
        rug(107, 128, 50, 16)
    elif role == "inn":
        rug(92, 119, 72, 20)
        cabinet(6, 4, 4)
        keeper(8, 5)
        table(6, 6, 4)
        for x in (2, 4, 11, 13):
            bed(x, 4)
        table(3, 8, 2)
        table(11, 8, 2)
        table(2, 10)
        table(13, 10)
    elif role == "tavern":
        cabinet(5, 4, 6)
        table(6, 6, 4)
        table(3, 8, 2)
        table(11, 8, 2)
        table(3, 10, 2)
        table(11, 10, 2)
    elif role == "library":
        cabinet(3, 4, 10)
        cabinet(3, 7, 3)
        cabinet(10, 7, 3)
        table(7, 8, 2)
        rug(103, 150, 50, 14)
    elif role in {"chapel", "town hall"}:
        table(7, 4, 2)
        rug(114, 91, 28, 65)
        for y in (6, 8):
            table(3, y, 3)
            table(10, y, 3)
    elif role in COUNTERS:
        cabinet(3, 4, 10)
        if role in SHOP_KEEPERS:
            keeper(8, 5)
        table(5, 6, 6)
        cabinet(2, 6)
        if role == "clinic":
            bed(12, 7)
        if role == "weapon shop":
            rect(2 * CELL + 3, 6 * CELL + 4, 9, 8, INK)
            rect(2 * CELL + 5, 6 * CELL + 6, 5, 4, GOLD)
        rug(105, 135, 46, 18)
    else:
        rug(99, 127 + (number % 2) * 8, 58, 18)
        # Turn the layout and vary depth independently across the cottages.
        bed_x, cabinet_x = (left, right) if number % 2 == 0 else (right, left)
        bed(bed_x, 4 + (number // 2) % 3)
        cabinet(cabinet_x, 4 + (number // 6) % 2)
        table(5 + (number // 3) % 5, 6 + (number // 4) % 2, 1 + number % 2)
        if number % 3 == 1:
            cabinet(cabinet_x, 9)

    rect(door * CELL, (bottom + 1) * CELL - 6, CELL, 6, DARK)
    rect(door * CELL + 2, (bottom + 1) * CELL - 5, CELL - 4, 4, GOLD)
    rect(door * CELL + 6, (bottom + 1) * CELL - 3, 4, 1, LINEN)
    return image, grid, (door, bottom - 1), (door, bottom)


def farm_source():
    return json.loads(FARM_LAYOUT.read_text(encoding="utf-8"))


def farm_plots(layout, definitions):
    by_id = {obj["id"]: obj for obj in definitions}
    crops, trees = [], []
    for instance in layout["stamps"]:
        obj = instance if "cells" in instance else by_id[instance["object"]]
        if "plotType" in obj:
            if obj.get("tileSize", 16) != 16 or instance["x"] % 16 or instance["y"] % 16 or len(obj["cells"]) != 1 or len(obj["cells"][0]) != 1:
                raise ValueError("A growing plot occupies one farm cell")
            (trees if obj["plotType"] == "orchard" else crops).append((instance["x"]//16, instance["y"]//16))
    plots = crops + trees
    if not 1 <= len(plots) <= 32:
        raise ValueError("The farm save format supports one to 32 growing plots")
    if len(set(plots)) != len(plots):
        raise ValueError("Growing plots overlap")
    return plots, len(crops)


def farm_tile(sheet, tile):
    cols = sheet.width // CELL
    if not 0 <= tile < cols * (sheet.height // CELL):
        raise ValueError("Invalid farm tile")
    x, y = tile % cols * CELL, tile // cols * CELL
    return sheet.crop((x, y, x+CELL, y+CELL))


def draw_farm(layout=None, definitions=None):
    layout = farm_source() if layout is None else layout
    definitions = object_library() if definitions is None else definitions
    if (layout["width"], layout["height"]) != (FARM_WIDTH, FARM_HEIGHT):
        raise ValueError("Garden dimensions do not match the entrance layout")
    resolved = resolve_grid(layout, "Farm", definitions)
    tiles = resolved["tiles"]
    plots, _ = farm_plots(layout, definitions)
    sheet = Image.open(ROOT / "assets/farm-tiles.png").convert("RGB")
    image = Image.new("RGB", (FARM_WIDTH*CELL, FARM_HEIGHT*CELL))
    grid = []
    for y, row in enumerate(tiles):
        grid.append([])
        for x, (tile, fx, fy) in enumerate(row):
            art = farm_tile(sheet, tile)
            if fx: art = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            if fy: art = art.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
            image.paste(art, (x*CELL,y*CELL))
            inside = 0 < x < FARM_WIDTH-1 and 0 < y < FARM_HEIGHT-1
            if (x,y) in plots and (not inside or (x,y) == FARM_SPAWN):
                raise ValueError("Place growing plots inside the fence and clear of the entrance")
            grid[-1].append("G" if (inside or (x,y) == FARM_ENTRANCE) and (x,y) not in plots else "keepn")
    for (x,y),(sx,sy,fx,fy) in resolved["patches"].items():
        art = sheet.crop((sx,sy,sx+8,sy+8))
        if fx: art = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if fy: art = art.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        image.paste(art,(x,y))
    check_room(grid, FARM_SPAWN, FARM_ENTRANCE)
    for x,y in plots:
        if not any(grid[cy][cx] == "G" for cx,cy in ((x-1,y),(x+1,y),(x,y-1),(x,y+1))):
            raise ValueError("Every growing plot needs an adjacent walkable cell")
    return image, grid


class InteriorAtlas:
    def __init__(self):
        self.colors = {(0, 0, 0): 0}
        self.tiles = {bytes(64): 0}

    def add(self, image):
        tilemap = bytearray(8192)
        for y in range(image.height // 8):
            for x in range(image.width // 8):
                struct.pack_into("<H", tilemap, 2 * snes_word_index(x, y), self.tile(image, x, y))
        return tilemap

    def tile(self, image, x, y):
        tile = bytearray()
        pixels = image.load()
        for dy in range(8):
            for dx in range(8):
                rgb = pixels[x * 8 + dx, y * 8 + dy]
                color = tuple(channel & 0xf8 for channel in rgb)
                tile.append(self.colors.setdefault(color, len(self.colors)))
        return self.tiles.setdefault(bytes(tile), len(self.tiles))

    def write(self, output):
        if len(self.colors) > 160 or len(self.tiles) > 640:
            raise ValueError("Veyrwood interiors exceed the field graphics budget")
        (output / "interior.chr").write_bytes(b"".join(map(encode_8bpp_tile, self.tiles)))
        palette = b"".join(struct.pack("<H", snes_color(rgb)) for rgb in self.colors)
        (output / "interior.pal").write_bytes(palette.ljust(512, b"\0"))
        print(f"Veyrwood rooms and farm: {len(self.tiles)} characters, {len(self.colors)} colors")


def add_rooms(maps, town, town_index):
    atlas = InteriorAtlas()
    doors = sorted(town["doors"], key=lambda cell: (cell[1], cell[0]))
    for number, (x, y) in enumerate(doors):
        role, sheet, half = town["doors"][x, y]
        flag = HALF_X if half else 0
        image, grid, spawn, exit_cell = draw_room(role, number, sheet)
        check_room(grid, spawn, exit_cell)
        town["warps"].append((x, y, len(maps), *spawn, ENTER_NORTH | flag))
        maps.append({
            "name": f"veyrwood-room-{x}-{y}",
            "title": {"kael": "KAEL'S HOUSE", "house": "VEYRWOOD HOME", "inn": "VEYRWOOD INN"}.get(role, role.upper()),
            "region": town["region"],
            "grid": grid,
            "spawn": spawn,
            "warps": [(*exit_cell, town_index, x, y, EXIT_SOUTH | flag)],
            "tilemap": atlas.add(image),
            "veyrwood_atlas": True,
            "role": role,
        })
    return atlas


def add_farm(maps, town, town_index):
    image, grid = draw_farm()
    check_room(grid, FARM_SPAWN, FARM_ENTRANCE)
    town["warps"].append((*town["garden_door"], len(maps), *FARM_SPAWN, ENTER_NORTH))
    maps.append({
        "name": "veyrwood-farm",
        "title": "KAEL'S FARM",
        "region": town["region"],
        "grid": grid,
        "spawn": FARM_SPAWN,
        "warps": [(*FARM_ENTRANCE, town_index, *town["garden_door"], EXIT_SOUTH)],
        "tilemap": town["interior_atlas"].add(image),
        "veyrwood_atlas": True,
        "role": "farm",
    })


def farm_asm(atlas):
    definitions = object_library()
    plots, first_tree = farm_plots(farm_source(), definitions)
    sheet = Image.open(ROOT / "assets/farm-tiles.png").convert("RGB")
    lines = [f".define FARM_PLOT_COUNT {len(plots)}", f".define FARM_FIRST_TREE {first_tree}",
             "FarmPlotCoords:"]
    for x, y in plots:
        lines.append(f"\t.db {x}, {y}")
    lines.append("FarmPlotVram:")
    for x, y in plots:
        lines.append(f"\t.dw {snes_word_index(x * 2, y * 2)}")
    lines.append("FarmPlotTiles:")
    for key in ("farm-crop", "farm-orchard"):
        obj = next(obj for obj in definitions if obj["id"] == key)
        for tile in [obj["cells"][0][0], *obj["growthTiles"]]:
            art = farm_tile(sheet, tile)
            words = [str(atlas.tile(art, x, y)) for y in range(2) for x in range(2)]
            lines.append("\t.dw " + ", ".join(words))
    return lines


def check_room(grid, spawn, exit_cell):
    """Every walkable tile and the exit must be reachable from the entrance."""
    floor = {(x, y) for y, row in enumerate(grid) for x, cell in enumerate(row) if cell == "G"}
    if spawn not in floor or exit_cell not in floor:
        raise ValueError("Veyrwood room has a blocked entrance")
    seen = {spawn}
    queue = [spawn]
    for x, y in queue:
        for cell in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if cell in floor and cell not in seen:
                seen.add(cell)
                queue.append(cell)
    if seen != floor:
        raise ValueError("Veyrwood room has disconnected floor tiles")
