"""Print a controller-only capture script for both Veyrwood quests."""
import argparse
import json
from pathlib import Path

from walkthrough import _emit_path, _tap, route

ROOT = Path(__file__).resolve().parents[1]


def festival_walk(with_bram=False):
    layout = json.loads((ROOT / "assets/veyrwood-town.json").read_text())
    base = ROOT / "build/story-veyrwood-town"
    collision = base.with_suffix(".col").read_bytes()
    warps = base.with_suffix(".warps").read_bytes()
    doors = set(zip(warps[::6], warps[1::6]))
    width = layout["width"]
    grid = [["keepn" if cell & 1 else "G" for cell in collision[i:i+width]]
            for i in range(0, len(collision), width)]
    here = tuple(layout["spawn"])
    lines = ["frames 7500", "pause 120"]

    def visit(name, keys):
        nonlocal here
        x, y = layout["festival"][name]
        goal = (x, y + 1)
        path = route(grid, here, goal, doors)
        if not path:
            raise ValueError(f"No route from {here} to {name} at {goal}")
        _emit_path(lines, path)
        here = goal
        lines.extend(_tap("up", gap=8))
        for key in keys:
            lines.extend(_tap(key, gap=60))

    visit("bram", "aab")
    for part in ("wick", "glass"):
        visit(part, "ab")
    visit("frame", "aa")
    lines.append("pause 90")
    for _ in range(27):
        lines.extend(_tap("a", gap=15))
    lines.append("pause 910")
    lines.extend(_tap("b", gap=60))
    visit("bram", "aab")
    if with_bram:
        for key in ("start", "a", "down", "a", "up", "a", "a", "b", "b"):
            lines.extend(_tap(key, gap=60))
    for npc in ("lio", "elder", "yard", "lio"):
        visit(npc, "ab")
    for key in ("start", "down", "down", "down", "a", "down", "a"):
        lines.extend(_tap(key, gap=60))
    lines.extend(["until 7f0874 u8 47", "expect until+15 7f084f u8 63",
                  "expect until+15 7f0874 u8 47", "expect until+15 7f0875 u16 31",
                  f"expect until+15 7f0878 u8 {4 if with_bram else 1}",
                  f"expect until+15 7f0887 u8 {1 if with_bram else 4}",
                  f"expect until+15 7f087c u8 {0 if with_bram else 1}",
                  f"expect until+15 7f087f u8 {1 if with_bram else 0}"])
    return lines


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--with-bram", action="store_true", help="Switch Lyra for Bram after recruitment")
    print("\n".join(festival_walk(parser.parse_args().with_bram)))
