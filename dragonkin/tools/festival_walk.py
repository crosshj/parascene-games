"""Print a headless capture script for both Veyrwood quests."""
import argparse
import json
from pathlib import Path

from walkthrough import _tap

ROOT = Path(__file__).resolve().parents[1]
FOREST = {
    "wick": (8, 7),
    "glass": (23, 7),
    "frame": (17, 23),
    "lyra": (14, 4),
    "elder": (16, 21),
}


def festival_walk(with_bram=False):
    layout = json.loads((ROOT / "assets/veyrwood-town.json").read_text())
    town_i = 16
    lines = ["frames 18000", "pause 2020", "hold 1910 2 a", "hold 1915 2 a",
             "hold 1920 2 a", "put 8 10", "press 35 down", "warp 16", "pause 100"]

    def visit_town(name, keys):
        x, y = layout["festival"][name]
        lines.extend([f"put {x} {y + 1}", "press 3 up"])
        for key in keys:
            lines.extend(_tap(key, gap=60))

    def visit_forest(name, keys):
        x, y = FOREST[name]
        if name == "elder":
            lines.extend([f"put {x} {y}", "press 3 right"])
        else:
            lines.extend([f"put {x} {y + 1}", "press 3 up"])
        for key in keys:
            lines.extend(_tap(key, gap=60))

    def to_forest():
        lines.extend(["put 15 28", "press 30 down", "warp 0", "pause 200"])

    def to_town():
        lines.extend(["put 7 16", "press 30 up", f"warp {town_i}", "pause 200"])

    def finish_fight():
        for _ in range(36):
            lines.extend(_tap("a", gap=70))
        lines.append("pause 900")
        for _ in range(6):
            lines.extend(_tap("a", gap=40))
        lines.extend(_tap("b", gap=60))

    visit_town("bram", "aab")
    to_forest()
    for part in ("wick", "glass", "frame"):
        visit_forest(part, "ab")
    to_town()
    visit_town("bram", "aaaaa")
    visit_town("lio", "aaa")
    to_forest()
    visit_forest("lyra", "aaaa")
    finish_fight()
    visit_forest("elder", "aaaaa")
    to_town()
    if with_bram:
        # Bram is a legacy reserve. Opt into the five-hero fixture explicitly.
        lines.append("seed 7800 7f0875 u16 31")
        for key in ("start", "a", "down", "down", "a", "up", "a", "a", "b", "b"):
            lines.extend(_tap(key, gap=60))
    visit_town("lio", "aaa")
    lines.extend(_tap("down", gap=30))
    for _ in range(3):
        lines.extend(_tap("a", gap=40))
    lines.append("pause 160")
    for _ in range(9):
        lines.extend(_tap("a", gap=40))
    lines.extend(["until 7f0874 u8 239", "expect until+15 7f084f u8 31",
                  "expect until+15 7f0874 u8 239",
                  f"expect until+15 7f0875 u16 {31 if with_bram else 15}",
                  "expect until+15 7f0878 u8 2",
                  f"expect until+15 7f0879 u8 {4 if with_bram else 1}",
                  f"expect until+15 7f0887 u8 {1 if with_bram else 4}",
                  f"expect until+15 7f087c u8 {0 if with_bram else 1}",
                  f"expect until+15 7f087f u8 {1 if with_bram else 0}"])
    return lines


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--with-bram", action="store_true", help="Switch Lyra for Bram after recruitment")
    print("\n".join(festival_walk(parser.parse_args().with_bram)))
