#!/usr/bin/env python3
"""Stitch the story regions into one world map.

Outdoor warps place each region against the one it opens onto. Stairs stay
on their region; the rooms below are not part of this surface. Anything the
maps do not cover is black.

    python3 dragonkin/tools/world_map.py dragonkin/build/world-map.png
"""
import struct
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_story_field as field

TILE = field.TILE
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}


def edge_distance(x, y, width, height):
    return {"north": y, "south": height - 1 - y, "west": x, "east": width - 1 - x}


def travel_direction(warp_x, warp_y, source_w, source_h, dest_x, dest_y, dest_w, dest_h):
    """The way this road leaves the source map. A warp on the border is that side."""
    source = edge_distance(warp_x, warp_y, source_w, source_h)
    dest = edge_distance(dest_x, dest_y, dest_w, dest_h)
    on_source = [edge for edge, distance in source.items() if distance == 0]
    if len(on_source) == 1:
        return on_source[0]
    on_dest = [edge for edge, distance in dest.items() if distance == 0]
    if len(on_dest) == 1:
        return OPPOSITE[on_dest[0]]
    arrival = min(dest, key=dest.get)
    facing = OPPOSITE[arrival]
    if source[facing] == min(source.values()):
        return facing
    return min(source, key=source.get)


def place_regions(maps):
    """Tile origins in cells. Veyrwood is the anchor. Only surface warps connect."""
    anchor = next(index for index, item in enumerate(maps) if item["name"] == "veyrwood")
    origins = {anchor: (0, 0)}
    pending = [anchor]
    while pending:
        source_index = pending.pop()
        source = maps[source_index]
        origin_x, origin_y = origins[source_index]
        source_h = len(source["grid"])
        source_w = len(source["grid"][0])
        for warp_x, warp_y, dest_index, dest_x, dest_y, side in source["warps"]:
            if side != 0:
                continue
            dest = maps[dest_index]
            dest_h = len(dest["grid"])
            dest_w = len(dest["grid"][0])
            travel = travel_direction(
                warp_x, warp_y, source_w, source_h, dest_x, dest_y, dest_w, dest_h
            )
            if travel == "south":
                placed = (origin_x + warp_x - dest_x, origin_y + source_h)
            elif travel == "north":
                placed = (origin_x + warp_x - dest_x, origin_y - dest_h)
            elif travel == "east":
                placed = (origin_x + source_w, origin_y + warp_y - dest_y)
            else:
                placed = (origin_x - dest_w, origin_y + warp_y - dest_y)
            if dest_index in origins:
                if origins[dest_index] != placed:
                    raise SystemExit(
                        f"{source['name']} and an earlier road disagree on where {dest['name']} sits"
                    )
                continue
            origins[dest_index] = placed
            pending.append(dest_index)
    return origins


def paint_cell(sheets, cache, key, region):
    cached = cache.get((key, region))
    if cached is not None:
        return cached
    source, tile_id, _solid = field.CELLS[key]
    pixels = field.cell_pixels(sheets, source, tile_id)
    if key == "E":
        pixels = field.rotate_cw(pixels)
    # Empty pixels are the ground under the sprite. Black is what split the cottage.
    ground_source = "dun" if key == "M" else source
    ground_id = 4 if ground_source == "dun" else 0
    ground = field.cell_pixels(sheets, ground_source, ground_id)
    painted = []
    for index, (red, green, blue, alpha) in enumerate(pixels):
        if alpha < 128:
            red, green, blue, alpha = ground[index]
        if alpha < 128:
            painted.append((0, 0, 0))
            continue
        painted.append(field.quantize(field.shift_color((red, green, blue), region)))
    cache[(key, region)] = painted
    return painted


def render(maps, origins):
    min_x = min(x for x, _y in origins.values())
    min_y = min(y for _x, y in origins.values())
    max_x = max(x + len(maps[index]["grid"][0]) for index, (x, _y) in origins.items())
    max_y = max(y + len(maps[index]["grid"]) for index, (_x, y) in origins.items())
    width = (max_x - min_x) * TILE
    height = (max_y - min_y) * TILE
    image = bytearray(width * height * 3)
    taken = bytearray((max_x - min_x) * (max_y - min_y))
    span = max_x - min_x
    sheets = field.load_sheets()
    cache = {}
    for index, (origin_x, origin_y) in origins.items():
        item = maps[index]
        for cell_y, row in enumerate(item["grid"]):
            pixel_y = (origin_y - min_y + cell_y) * TILE
            for cell_x, key in enumerate(row):
                slot = (origin_y - min_y + cell_y) * span + (origin_x - min_x + cell_x)
                if taken[slot]:
                    raise SystemExit(f"{item['name']} overlaps another region at {(cell_x, cell_y)}")
                taken[slot] = 1
                pixels = paint_cell(sheets, cache, key, item["region"])
                pixel_x = (origin_x - min_x + cell_x) * TILE
                for y in range(TILE):
                    start = ((pixel_y + y) * width + pixel_x) * 3
                    image[start:start + TILE * 3] = bytes(
                        channel for pixel in pixels[y * TILE:(y + 1) * TILE] for channel in pixel
                    )
    return width, height, image, min_x, min_y


def write_png(path, width, height, rgb):
    raw = bytearray()
    stride = width * 3
    for y in range(height):
        raw.append(0)
        raw.extend(rgb[y * stride:(y + 1) * stride])

    def chunk(tag, data):
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "dragonkin/build/world-map.png")
    maps = field.build_maps()
    origins = place_regions(maps)
    width, height, image, min_x, min_y = render(maps, origins)
    write_png(out, width, height, image)
    print(f"wrote {out} ({width}x{height})")
    for index, (origin_x, origin_y) in sorted(origins.items(), key=lambda item: item[1][1]):
        item = maps[index]
        print(
            f"  {item['name']:16} cells ({origin_x - min_x:4}, {origin_y - min_y:4})"
            f"  {len(item['grid'][0])}x{len(item['grid'])}"
        )


if __name__ == "__main__":
    main()
