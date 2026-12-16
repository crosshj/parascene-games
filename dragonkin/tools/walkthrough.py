#!/usr/bin/env python3
"""Record a YouTube-ready Dragonkin walkthrough movie.

The capture core plays the ROM, follows a scripted tour, and saves the picture
and sound. ffmpeg then packs that into an H.264 file with the game audio.

    python3 dragonkin/tools/walkthrough.py
    python3 dragonkin/tools/walkthrough.py --plan
    python3 dragonkin/tools/walkthrough.py --atlas
    python3 dragonkin/tools/walkthrough.py --wrap
    python3 dragonkin/tools/walkthrough.py --out .output/walkthrough.mp4

The default tour shows the opening village, field menus, several peon fights,
a forest sign, and rest at Kael's house. `--atlas` keeps the older region walk.
`--wrap` only re-applies the HQ Dragonkin intro and More-to-come outro around an
existing encode. The file is 1920x1080 with the SNES picture at whole pixels in
the middle, bookended by the brand cards.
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
ATLAS_STOPS = [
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
    """Walk up to the door from the side whose landing can finish the next region."""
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


def _emit_path(lines, path):
    tiles = 0
    for cell in path[1:]:
        lines.append(f"goto {cell[0]} {cell[1]}")
        tiles += 1
    return tiles


def _compile_atlas(maps):
    by_name = {item["name"]: (index, item) for index, item in enumerate(maps)}
    lines = ["frames 600000", "movie", "pause 180"]
    tiles = 0
    map_index = None
    here = None
    grid = None
    pending_land = None
    for stop_i, (name, points) in enumerate(ATLAS_STOPS):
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
        leaving = stop_i + 1 < len(ATLAS_STOPS) and ATLAS_STOPS[stop_i + 1][0] != name
        for point_i, point in enumerate(points):
            if leaving and point_i == len(points) - 1:
                warp = next((entry for entry in item["warps"] if (entry[0], entry[1]) == point), None)
                if warp is None:
                    raise SystemExit(f"{name} {point} is not a door")
                expect_name = ATLAS_STOPS[stop_i + 1][0]
                dest_index, dest_item = by_name[expect_name]
                path = approach(
                    grid, here, point, warp, doors, dest_index, dest_item, ATLAS_STOPS[stop_i + 1][1]
                )
                if path is None:
                    raise SystemExit(f"no way through {name} {point} into {expect_name}")
            else:
                path = route(grid, here, point, doors)
                if path is None:
                    raise SystemExit(f"no walk on {name} from {here} to {point}")
            tiles += _emit_path(lines, path)
            here = point
        if leaving:
            warp = next(entry for entry in item["warps"] if (entry[0], entry[1]) == here)
            steps = [tuple(int(part) for part in line.split()[1:]) for line in lines if line.startswith("goto ")]
            dx, dy = here[0] - steps[-2][0], here[1] - steps[-2][1]
            _dest, land_x, land_y = landing(warp, dx, dy)
            pending_land = (land_x, land_y)
            print(f"{name} {here} -> {ATLAS_STOPS[stop_i + 1][0]} {pending_land}")
    lines.append("pause 240")
    return lines, tiles


def _tap(button, hold=3, gap=30):
    return [f"press {hold} {button}", f"pause {gap}"]


def _compile_showcase(maps):
    """Opening village: menus, peon fights, sign, then rest at Kael's house."""
    by_name = {item["name"]: (index, item) for index, item in enumerate(maps)}
    town_i, town = by_name["veyrwood-town"]
    forest_i, forest = by_name["veyrwood"]
    lines = ["frames 600000", "movie"]
    tiles = 0

    # Title holds itself in the host. Settle on the house path after the field loads.
    lines += ["pause 240"]

    # Quick menu → party → commands → status tour → Use Item peek → back out.
    lines += [
        "press 4 start", "pause 110",
        "press 3 a", "pause 200",
        "press 3 a", "pause 110",
        "press 3 a", "pause 150",
        *_tap("right", gap=90),
        *_tap("right", gap=90),
        *_tap("right", gap=90),
        *_tap("b", gap=50),
        *_tap("down", gap=25),
        *_tap("down", gap=25),
        *_tap("down", gap=40),
        "press 3 a", "pause 130",
        *_tap("b", gap=40),
        *_tap("b", gap=40),
        *_tap("b", gap=40),
        *_tap("b", gap=100),
    ]

    # South through town to the forest gate. Landing is the cottage path at (7,15).
    doors_town = {(15, 29), (16, 29), (2, 12)}
    doors_forest = {(15, 29), (28, 1), (7, 15), (8, 15)}
    here = town["spawn"]
    path = route(town["grid"], here, (15, 28), doors_town)
    if path is None:
        raise SystemExit("no walk from Kael's house to the south gate")
    tiles += _emit_path(lines, path)
    lines += ["press 30 down", f"warp {forest_i}", "pause 200"]
    here = (7, 15)

    # Around the cottage to the peon path, then hunt/fight three times.
    for goal in ((7, 16), (7, 18), (11, 18), (11, 23), (14, 23)):
        path = route(forest["grid"], here, goal, doors_forest)
        if path is None:
            raise SystemExit(f"no walk on veyrwood to {goal}")
        tiles += _emit_path(lines, path)
        here = goal
    lines += ["pause 90", "goto 11 23", "pause 40"]
    here = (11, 23)
    tiles += 1
    for round_i in range(3):
        print(f"showcase fight {round_i + 1}")
        # Reseat the peon on open grass east of the lane after each fight.
        if round_i:
            lines += ["peon 16 23", "pause 20"]
        lines += ["hunt", "await", "pause 90", "goto 11 23", "pause 30"]
        here = (11, 23)
        tiles += 1

    # Read the yard sign from the peon clearing, then follow the trail home.
    for goal in ((14, 23), (14, 22)):
        path = route(forest["grid"], here, goal, doors_forest)
        if path is None:
            raise SystemExit(f"no walk to {goal} for the forest sign")
        tiles += _emit_path(lines, path)
        here = goal
    lines += [
        "press 4 right", "pause 20",
        "press 3 b", "pause 320",
        "press 3 a", "pause 60",
        "press 24 left", "pause 60",
    ]
    here = (14, 22)

    # Soft collisions near the yard make a long walk home unreliable; hop to the door.
    lines += ["put 7 16", "pause 30", "press 30 up", f"warp {town_i}", "pause 200"]
    here = (15, 28)

    path = route(town["grid"], here, (3, 3), {(15, 29), (16, 29), (2, 12)})
    if path is None:
        raise SystemExit("no walk back to Kael's house")
    tiles += _emit_path(lines, path)
    lines += [
        "press 4 up", "pause 20",
        "press 65 a", "pause 450",
        "press 3 b", "pause 300",
        "pause 360",
    ]
    return lines, tiles


ROOT = Path(__file__).resolve().parents[2]
HQ_DRAGONKIN = ROOT / "dragonkin" / "screens" / "title_full_2.png"
HQ_PARASCENE = ROOT / "web" / "brand" / "logo.png"
PIXEL_FONT = ROOT / "web" / "brand" / "m5x7.ttf"
SANS_FONT = Path("/System/Library/Fonts/Supplemental/Arial.ttf")
INTRO_SECONDS = 4.5
OUTRO_SECONDS = 5.0
OUTRO_LINES = ("More to come.", "games.parascene.com")


def _intro_lines():
    from datetime import date

    return ("Dev Build Walkthrough", date.today().isoformat())


def _load_font(path, size):
    from PIL import ImageFont

    if path.is_file():
        return ImageFont.truetype(str(path), size)
    return ImageFont.load_default()


def _hq_card(path, logo_path, lines=(), max_width=1600, nearest=False, sans=False):
    """1920x1080 black card with a centered HQ mark, optional caption lines."""
    from PIL import Image, ImageDraw

    canvas = Image.new("RGB", (1920, 1080), (0, 0, 0))
    logo = Image.open(logo_path).convert("RGBA")
    if logo.width > max_width:
        height = max(1, round(logo.height * (max_width / logo.width)))
        resample = Image.NEAREST if nearest else Image.LANCZOS
        logo = logo.resize((max_width, height), resample)
    lx = (1920 - logo.width) // 2
    ly = (1080 - logo.height) // 2 - (90 if lines else 0)
    canvas.paste(logo, (lx, ly), logo)
    if lines:
        font = _load_font(SANS_FONT if sans else PIXEL_FONT, 48 if sans else 64)
        draw = ImageDraw.Draw(canvas)
        y = ly + logo.height + (56 if sans else 64)
        for line in lines:
            box = font.getbbox(line)
            tw = box[2] - box[0]
            draw.text(((1920 - tw) // 2, y), line, fill=(230, 230, 235), font=font)
            y += 56 if sans else 72
    path.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(path)


def _still_clip(png, seconds, out_mp4):
    subprocess.run(
        [
            "ffmpeg", "-y",
            "-loop", "1", "-i", str(png),
            "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=48000",
            "-t", f"{seconds:.2f}",
            "-c:v", "libx264", "-crf", "18", "-preset", "medium",
            "-pix_fmt", "yuv420p", "-r", "60",
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000",
            "-shortest", "-movflags", "+faststart",
            str(out_mp4),
        ],
        check=True,
        capture_output=True,
    )


def bookend(body_mp4, out_mp4, work):
    """Wrap gameplay with the HQ Dragonkin intro and a More-to-come outro."""
    if not HQ_DRAGONKIN.is_file():
        raise SystemExit(f"HQ Dragonkin logo missing: {HQ_DRAGONKIN}")
    if not HQ_PARASCENE.is_file():
        raise SystemExit(f"HQ Parascene mark missing: {HQ_PARASCENE}")
    intro_png = work / "card-intro.png"
    outro_png = work / "card-outro.png"
    intro_mp4 = work / "card-intro.mp4"
    outro_mp4 = work / "card-outro.mp4"
    _hq_card(intro_png, HQ_DRAGONKIN, _intro_lines(), max_width=1500, sans=True)
    _hq_card(outro_png, HQ_PARASCENE, OUTRO_LINES, max_width=900, nearest=True)
    _still_clip(intro_png, INTRO_SECONDS, intro_mp4)
    _still_clip(outro_png, OUTRO_SECONDS, outro_mp4)
    listing = work / "concat.txt"
    listing.write_text(
        f"file '{intro_mp4.resolve()}'\nfile '{body_mp4.resolve()}'\nfile '{outro_mp4.resolve()}'\n"
    )
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", str(listing),
            "-c", "copy", "-movflags", "+faststart", str(out_mp4),
        ],
        check=True,
        capture_output=True,
    )


def encode(out_dir, mp4):
    info = {}
    for line in (out_dir / "movie.info").read_text().splitlines():
        key, value = line.split()
        info[key] = value
    if not shutil.which("ffmpeg"):
        raise SystemExit("ffmpeg is not installed, so the raw capture was left in " + str(out_dir))
    mp4.parent.mkdir(parents=True, exist_ok=True)
    body = out_dir / "body.mp4"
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
            str(body),
        ],
        check=True,
    )
    (out_dir / "movie.rgb").unlink(missing_ok=True)
    (out_dir / "movie.pcm").unlink(missing_ok=True)
    bookend(body, mp4, out_dir)
    body.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--plan", action="store_true", help="Print the route and stop. Do not record.")
    parser.add_argument("--atlas", action="store_true", help="Record the older multi-region atlas walk.")
    parser.add_argument("--wrap", action="store_true", help="Re-apply HQ intro/outro cards around --out.")
    parser.add_argument("--rom", type=Path, default=Path("build/dragonkin.sfc"))
    parser.add_argument("--out", type=Path, default=Path(".output/walkthrough.mp4"))
    parser.add_argument("--work", type=Path, default=Path(".output/walkthrough"))
    args = parser.parse_args()
    out = args.out if args.out.is_absolute() else Path.cwd() / args.out
    work = args.work if args.work.is_absolute() else Path.cwd() / args.work
    if args.wrap:
        if not out.is_file():
            raise SystemExit(f"nothing to wrap: {out}")
        work.mkdir(parents=True, exist_ok=True)
        body = work / "body-wrap.mp4"
        shutil.copy2(out, body)
        bookend(body, out, work)
        body.unlink(missing_ok=True)
        print(f"wrote {out}")
        return 0
    maps = field.build_maps()
    lines, tiles = _compile_atlas(maps) if args.atlas else _compile_showcase(maps)
    minutes = tiles * 16 / 60 / 60
    kind = "atlas" if args.atlas else "showcase"
    print(f"{kind} route {tiles} tiles, about {minutes:.1f} minutes of walking plus titles and fights")
    if args.plan:
        for line in lines:
            print(line)
        return 0
    rom = args.rom if args.rom.is_absolute() else Path.cwd() / args.rom
    if not rom.is_file():
        raise SystemExit(f"ROM not found: {rom}")
    work.mkdir(parents=True, exist_ok=True)
    script = work / "run.txt"
    script.write_text("\n".join(lines) + "\n")
    host, dylib = install_snes_capture.ensure()
    result = subprocess.run(
        [str(host), "--core", str(dylib), "--rom", str(rom), "--script", str(script), "--out", str(work)]
    )
    if result.returncode != 0:
        return result.returncode
    encode(work, out)
    print(f"wrote {out}")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except ValueError as exc:
        raise SystemExit(str(exc))
