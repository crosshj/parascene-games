"""Source sheets shared by the editor and town packer."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


TOWN_SIGNS = {int(k): v for k, v in json.loads((ROOT / "assets/town-signs.json").read_text()).items()}


def catalog():
    entries = {}

    def add(name, path, size, group, spacing=0):
        entries[name] = dict(path=path.relative_to(ROOT).as_posix(), size=size,
                             group=group, spacing=spacing)

    add("Farm", ROOT / "assets/farm-tiles.png", 16, "farm")
    add("Overworld", ROOT / "assets/punyworld-overworld-tileset.png", 16, "field")
    add("puny", ROOT / "docs/veyrwood-town-puny.png", 8, "town")
    add("Garden", ROOT / "assets/garden.png", 16, "town")
    add("FF1", ROOT / "assets/ff1-town-tiles.png", 16, "town")
    add("Dungeon", ROOT / "assets/PUNY_DUNGEON_v1/punyworld-dungeon-tileset.png", 16, "library")
    add("Veyrwood enemies", ROOT / "assets/enemies.png", 8, "library")
    for path in sorted((ROOT / "assets/Kenney/Spritesheet").glob("*.png")):
        add(path.stem, path, 16, "library", 1)
    for path in sorted((ROOT / "assets/Puny-Characters").glob("*.png")):
        add(path.stem, path, 32, "library")
    add("Dungeon characters", ROOT / "assets/PUNY_DUNGEON_v1/Tiled/sample-characters.png", 16, "library")
    entries["FF1"]["signs"] = TOWN_SIGNS
    return entries


SHEETS = catalog()

def object_cells(obj):
    entry = SHEETS[obj["sheet"]]
    native, spacing = entry["size"], entry["spacing"]
    size = obj.get("tileSize", native)
    if type(size) is not int or size not in (8, 16, native):
        raise ValueError("Invalid object tile size")
    with (ROOT / entry["path"]).open("rb") as png:
        png.seek(16)
        width = int.from_bytes(png.read(4), "big")
        height = int.from_bytes(png.read(4), "big")
    cols = ((width + spacing) // (native + spacing) * native) // size
    rows = ((height + spacing) // (native + spacing) * native) // size
    grid = obj["cells"]
    if not isinstance(grid, list) or not grid or not isinstance(grid[0], list) or not grid[0]:
        raise ValueError("Object needs a tile grid")
    if len(grid) * size > 512 or len(grid[0]) * size > 512:
        raise ValueError("Object exceeds the map dimensions")
    occupied = False
    for y, row in enumerate(grid):
        if not isinstance(row, list) or len(row) != len(grid[0]):
            raise ValueError("Object rows must have the same width")
        for x, tile in enumerate(row):
            if type(tile) is not int or not -1 <= tile < rows * cols:
                raise ValueError("Object references a tile outside its sheet")
            if tile >= 0:
                occupied = True
                sx, sy = tile % cols * size, tile // cols * size
                flip = obj.get("flips", {}).get(f"{x},{y}", 0)
                yield dict(sheet=obj["sheet"], sx=sx + sx//native*spacing, sy=sy + sy//native*spacing,
                           flipX=bool(flip & 1), flipY=bool(flip & 2),
                           x=x * size, y=y * size, w=size, h=size)
    if not occupied:
        raise ValueError("Choose at least one tile for the object")

def object_library():
    return json.loads((ROOT / "assets/tile-objects.json").read_text(encoding="utf-8"))


def resolve_grid(layout, sheet, definitions=None):
    """Resolve instances in draw order for the SNES tile and collision packers."""
    library = {obj["id"]: obj for obj in (object_library() if definitions is None else definitions)}
    tiles = [row.copy() for row in layout["tiles"]]
    width, height = layout["width"], layout["height"]
    if len(tiles) != height or any(len(row) != width for row in tiles):
        raise ValueError("Tile grid dimensions do not match the map")
    patches = {}
    for item in layout.get("stamps", []):
        obj = item if "cells" in item else library.get(item["object"])
        if not obj or obj["sheet"] != sheet:
            raise ValueError(f"Invalid {sheet} object: {item['object']}")
        x, y = item["x"], item["y"]
        size = obj.get("tileSize", 16)
        if any(type(n) is not int or n < 0 or n % 8 for n in (x, y)):
            raise ValueError("Objects must align to the 16px map grid")
        cells = obj["cells"]
        if x + len(cells[0])*size > width*16 or y + len(cells)*size > height*16:
            raise ValueError(f"{obj['name']} extends past the map")
        fx, fy = int(bool(item.get("flipX"))), int(bool(item.get("flipY")))
        if size != 16 or x % 16 or y % 16:
            for part in object_cells(obj):
                for py in range(0,size,8):
                    for px in range(0,size,8):
                        local_x, local_y = part["x"]+px, part["y"]+py
                        dx = x + (len(cells[0])*size-8-local_x if fx else local_x)
                        dy = y + (len(cells)*size-8-local_y if fy else local_y)
                        sx = part["sx"] + (size-8-px if part["flipX"] else px)
                        sy = part["sy"] + (size-8-py if part["flipY"] else py)
                        patches[dx,dy] = (sx,sy,bool(fx)^part["flipX"],bool(fy)^part["flipY"])
            continue
        for cy, row in enumerate(cells):
            for cx, tile in enumerate(row):
                if tile >= 0:
                    dx = len(row)-1-cx if fx else cx
                    dy = len(cells)-1-cy if fy else cy
                    flip = obj.get("flips", {}).get(f"{cx},{cy}", 0)
                    tiles[y//16+dy][x//16+dx] = [tile, fx ^ (flip & 1), fy ^ (flip >> 1)]
                    for oy in (0,8):
                        for ox in (0,8):
                            patches.pop((x+dx*16+ox,y+dy*16+oy),None)
    return dict(layout, tiles=tiles, patches=patches)
