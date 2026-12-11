#!/usr/bin/env python3
"""Refresh Runner's track list without dropping the other games.

The music configure step knows the mp3 order. It used to rewrite
web/manifest.json from scratch, so a Super Nintendo entry never survived
into the Pages artifact.
"""
import json
import sys
from pathlib import Path


def main():
    if len(sys.argv) < 4:
        raise SystemExit("usage: update_web_manifest.py MANIFEST MENU_INDEX AUDIO...")
    path = Path(sys.argv[1])
    menu_index = int(sys.argv[2])
    audio = sys.argv[3:]
    manifest = json.loads(path.read_text())
    games = manifest.get("games")
    if not isinstance(games, list):
        raise SystemExit("manifest has no games list")
    runner = next((game for game in games if game.get("id") == "runner"), None)
    if runner is None:
        raise SystemExit("manifest has no runner entry")
    runner["menuAudioIndex"] = menu_index
    runner["audio"] = audio
    path.write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
