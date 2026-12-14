#!/usr/bin/env python3
"""Record a walk through every story region as a YouTube-ready movie.

The capture core plays the ROM, follows a walkable path, and saves the picture
and sound. ffmpeg then packs that into an H.264 file with the game audio.

    python3 dragonkin/tools/walkthrough.py
    python3 dragonkin/tools/walkthrough.py --plan
    python3 dragonkin/tools/walkthrough.py --out .output/walkthrough.mp4

The file is 1920x1080 with the SNES picture at whole pixels in the middle.
"""
import argparse
import heapq
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import install_snes_capture
import pack_story_field as field

# Each entry is a map and the tiles to stand on, in order. The last tile of a
# map is a warp when the next entry is a different map. The walk arrives one
# step past that warp, in the direction it was moving.
# Points are places to stand. The last point of a region is the door when the
# next line is a different region. Arrival is one step past that door.
STOPS = [
    ("veyrwood", [(14, 23), (15, 20), (8, 15)]),
    ("veyrwood-town", [(2, 12)]),
    ("well-chamber", [(8, 8), (8, 13)]),
    ("vault", [(8, 12), (8, 2)]),
    ("well-chamber", [(8, 2)]),
    ("veyrwood-town", [(16, 29)]),
    ("veyrwood", [(20, 8), (28, 1)]),
    ("watchtower", [(8, 16), (8, 6), (7, 29), (8, 29)]),
    ("veyrwood", [(15, 29)]),
    ("briarwild", [(13, 14), (1, 15)]),
    ("hollow-marches", [(15, 10), (15, 1)]),
    ("nivareth", [(15, 12), (15, 8)]),
    ("kharduum", [(16, 8), (8, 2)]),
    ("nivareth", [(15, 19)]),
    ("hollow-marches", [(0, 10)]),
    ("elarion", [(15, 12), (8, 12)]),
    ("undercity", [(8, 8), (8, 2)]),
    ("elarion", [(15, 1)]),
    ("aetherion", [(15, 8), (15, 1)]),
    ("dominion", [(12, 12), (12, 23)]),
    ("aetherion", [(15, 15)]),
    ("elarion", [(15, 23)]),
    ("sahr-vey", [(15, 6), (15, 10)]),
    ("buried-empire", [(8, 8), (8, 2)]),
    ("sahr-vey", [(15, 0)]),
    ("elarion", [(29, 12)]),
    ("hollow-marches", [(28, 10)]),
    ("briarwild", [(15, 29)]),
    ("ashen-coast", [(15, 10), (15, 18)]),
    ("thalassar", [(15, 8), (8, 8)]),
]


def walkable(grid, x, y):
    if not (0 <= y < len(grid) and 0 <= x < len(grid[0])):
        return False
    return not field.CELLS[grid[y][x]][2]


def route(grid, start, goal, blocked=()):
    """Shortest walk on open ground. Four directions, so a step cannot cut a corner.

    Blocked cells are doors. The goal itself may be a door, which is how a region is left.
    """
    if start == goal:
        return [start]
    height, width = len(grid), len(grid[0])
    if not walkable(grid, *start) or not walkable(grid, *goal):
        return None
    blocked = set(blocked)
    best = {start: 0}
    prev = {}
    queue = [(abs(goal[0] - start[0]) + abs(goal[1] - start[1]), 0, start)]
    while queue:
        _rank, cost, (x, y) = heapq.heappop(queue)
        if cost != best.get((x, y)):
            continue
        if (x, y) == goal:
            path = [(x, y)]
            while path[-1] != start:
                path.append(prev[path[-1]])
            path.reverse()
            return path
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nxt = (x + dx, y + dy)
            if not (0 <= nxt[0] < width and 0 <= nxt[1] < height):
                continue
            if nxt in blocked or not walkable(grid, *nxt):
                continue
            step = cost + 1
            if step < best.get(nxt, 1 << 30):
                best[nxt] = step
                prev[nxt] = (x, y)
                heapq.heappush(queue, (step + abs(goal[0] - nxt[0]) + abs(goal[1] - nxt[1]), step, nxt))
    return None


def can_follow(grid, start, points, warps):
    """True when every stop is reachable without stepping on a door along the way."""
    here = start
    doors = set(warps)
    for index, point in enumerate(points):
        if point in doors and index != len(points) - 1:
            return False
        blocked = doors - ({point} if point in doors else set())
        if route(grid, here, point, blocked) is None:
            return False
        here = point
    return True


def approach(grid, here, door, warp, src_warps, dest_index, dest_item, dest_points):
    """Walk up to the door from the side whose landing can finish the next region.

    Stepping on a door warps immediately, and the landing shifts one tile in the
    direction of that step. A stair in a corridor has to be entered toward the
    room, or the way onward is back through the same door.
    """
    dest_warps = {(entry[0], entry[1]) for entry in dest_item["warps"]}
    options = []
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nbr = (door[0] - dx, door[1] - dy)
        path = route(grid, here, nbr, set(src_warps) | {door})
        if path is None:
            continue
        dest, land_x, land_y = landing(warp, dx, dy)
        if dest != dest_index:
            continue
        land = (land_x, land_y)
        if not walkable(dest_item["grid"], *land):
            continue
        # A side-3 door can be the landing tile. Arrival stands on it, and the
        # warp waits until the sprite overlaps the graphic to the north.
        if land in dest_warps:
            other = next(entry for entry in dest_item["warps"] if (entry[0], entry[1]) == land)
            if other[5] != 3:
                continue
        if not can_follow(dest_item["grid"], land, dest_points, dest_warps):
            continue
        options.append(path + [door])
    if not options:
        return None
    return min(options, key=len)


def landing(warp, dx, dy):
    _sx, _sy, dest, x, y, side = warp
    if side in (2, 3, 4):
        return dest, x, y
    if dy > 0:
        y += 1
    elif dy < 0:
        y -= 1
    elif dx > 0:
        x += 1
    elif dx < 0:
        x -= 1
    else:
        y += 1
    return dest, x, y


def _compile(maps):
    by_name = {item["name"]: (index, item) for index, item in enumerate(maps)}
    lines = ["frames 600000", "movie", "pause 120"]
    tiles = 0
    map_index = None
    here = None
    grid = None
    pending_land = None
    for stop_i, (name, points) in enumerate(STOPS):
        index, item = by_name[name]
        if map_index != index:
            if map_index is not None:
                lines.append(f"warp {index}")
                lines.append("pause 200")
            grid = item["grid"]
            map_index = index
            if pending_land is None:
                here = points[0]
                points = points[1:]
            else:
                here = pending_land
                pending_land = None
            if not walkable(grid, *here):
                raise SystemExit(f"{name} {here} is not open ground")
        doors = {(entry[0], entry[1]) for entry in item["warps"]}
        leaving = stop_i + 1 < len(STOPS) and STOPS[stop_i + 1][0] != name
        for point_i, point in enumerate(points):
            if leaving and point_i == len(points) - 1:
                warp = next((entry for entry in item["warps"] if (entry[0], entry[1]) == point), None)
                if warp is None:
                    raise SystemExit(f"{name} {point} is not a door")
                expect_name = STOPS[stop_i + 1][0]
                dest_index, dest_item = by_name[expect_name]
                path = approach(
                    grid, here, point, warp, doors, dest_index, dest_item, STOPS[stop_i + 1][1]
                )
                if path is None:
                    raise SystemExit(f"no way through {name} {point} into {expect_name}")
            else:
                path = route(grid, here, point, doors)
                if path is None:
                    raise SystemExit(f"no walk on {name} from {here} to {point}")
            for cell in path[1:]:
                lines.append(f"goto {cell[0]} {cell[1]}")
                tiles += 1
            here = point
        if leaving:
            warp = next(entry for entry in item["warps"] if (entry[0], entry[1]) == here)
            steps = [tuple(int(part) for part in line.split()[1:]) for line in lines if line.startswith("goto ")]
            dx, dy = here[0] - steps[-2][0], here[1] - steps[-2][1]
            _dest, land_x, land_y = landing(warp, dx, dy)
            pending_land = (land_x, land_y)
            print(f"{name} {here} -> {STOPS[stop_i + 1][0]} {pending_land}")
    lines.append("pause 180")
    return lines, tiles


def encode(out_dir, mp4):
    info = {}
    for line in (out_dir / "movie.info").read_text().splitlines():
        key, value = line.split()
        info[key] = value
    if not shutil.which("ffmpeg"):
        raise SystemExit("ffmpeg is not installed, so the raw capture was left in " + str(out_dir))
    mp4.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "ffmpeg", "-y",
            "-f", "rawvideo", "-pix_fmt", "rgb24",
            "-s", f"{info['width']}x{info['height']}", "-r", info["fps"],
            "-i", str(out_dir / "movie.rgb"),
            "-f", "s16le", "-ar", info["rate"], "-ac", "2",
            "-i", str(out_dir / "movie.pcm"),
            "-vf", "scale=1024:896:flags=neighbor,pad=1920:1080:(ow-iw)/2:(oh-ih)/2:black,format=yuv420p",
            "-c:v", "libx264", "-crf", "18", "-preset", "medium", "-r", "60",
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000",
            "-movflags", "+faststart",
            str(mp4),
        ],
        check=True,
    )
    (out_dir / "movie.rgb").unlink(missing_ok=True)
    (out_dir / "movie.pcm").unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--plan", action="store_true", help="Print the route and stop. Do not record.")
    parser.add_argument("--rom", type=Path, default=Path("build/dragonkin.sfc"))
    parser.add_argument("--out", type=Path, default=Path(".output/walkthrough.mp4"))
    parser.add_argument("--work", type=Path, default=Path(".output/walkthrough"))
    args = parser.parse_args()
    maps = field.build_maps()
    lines, tiles = _compile(maps)
    minutes = tiles * 16 / 60 / 60
    print(f"route {tiles} tiles, about {minutes:.1f} minutes of walking plus the titles")
    if args.plan:
        return 0
    rom = args.rom if args.rom.is_absolute() else Path.cwd() / args.rom
    if not rom.is_file():
        raise SystemExit(f"ROM not found: {rom}")
    work = args.work if args.work.is_absolute() else Path.cwd() / args.work
    work.mkdir(parents=True, exist_ok=True)
    script = work / "run.txt"
    script.write_text("\n".join(lines) + "\n")
    host, dylib = install_snes_capture.ensure()
    result = subprocess.run(
        [str(host), "--core", str(dylib), "--rom", str(rom), "--script", str(script), "--out", str(work)]
    )
    if result.returncode != 0:
        return result.returncode
    out = args.out if args.out.is_absolute() else Path.cwd() / args.out
    encode(work, out)
    print(f"wrote {out}")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except ValueError as exc:
        raise SystemExit(str(exc))
