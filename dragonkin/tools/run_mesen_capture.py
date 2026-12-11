#!/usr/bin/env python3
"""Run a headless MesenCE capture and restore the user's Lua I/O setting."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mesen", type=Path, required=True)
    parser.add_argument("--script", type=Path, required=True)
    parser.add_argument("--rom", type=Path, required=True)
    parser.add_argument("--settings", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--title-output", type=Path, required=True)
    parser.add_argument("--movement-dir", type=Path, required=True)
    parser.add_argument("--movement-log", type=Path, required=True)
    parser.add_argument("--log", type=Path, required=True)
    parser.add_argument("--timeout", type=int, default=30)
    args = parser.parse_args()

    original = args.settings.read_bytes()
    content = original.decode("utf-8-sig")
    config = json.loads(content)
    if "AllowIoOsAccess" not in config["Debug"]["ScriptWindow"]:
        raise SystemExit("MesenCE settings are missing Debug.ScriptWindow.AllowIoOsAccess")
    changed = config["Debug"]["ScriptWindow"]["AllowIoOsAccess"] is not True
    if changed:
        content, count = re.subn(r'("AllowIoOsAccess"\s*:\s*)false', r"\1true", content, count=1)
        if count != 1:
            raise SystemExit("Could not temporarily enable Lua file output in MesenCE settings")
        args.settings.write_bytes(b"\xef\xbb\xbf" + content.encode("utf-8"))

    try:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.unlink(missing_ok=True)
        args.title_output.unlink(missing_ok=True)
        data_root = args.settings.parent / "LuaScriptData"
        capture_names = {
            "dragonkin-field-capture.png": args.output,
            "dragonkin-title-capture.png": args.title_output,
            "dragonkin-move-right.png": args.movement_dir / "field-move-right.png",
            "dragonkin-move-left-edge.png": args.movement_dir / "field-move-left-edge.png",
            "dragonkin-move-right-return.png": args.movement_dir / "field-move-right-return.png",
            "dragonkin-move-down.png": args.movement_dir / "field-move-down.png",
            "dragonkin-move-up-edge.png": args.movement_dir / "field-move-up-edge.png",
            "dragonkin-move-down-return.png": args.movement_dir / "field-move-down-return.png",
        }
        diagnostic_names = {
            "dragonkin-movement-diagnostics.txt": args.movement_log,
        }
        args.movement_dir.mkdir(parents=True, exist_ok=True)
        if data_root.exists():
            for capture_name in [*capture_names, *diagnostic_names]:
                for stale in data_root.rglob(capture_name):
                    stale.unlink()
        cmd = [
            str(args.mesen.resolve()), "--testRunner", str(args.script.resolve()),
            str(args.rom.resolve()), "--enableStdout", f"--timeout={args.timeout}",
        ]
        result = subprocess.run(cmd, cwd=Path.cwd(), stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, timeout=args.timeout + 10)
        args.log.write_bytes(result.stdout)
        if result.returncode != 0:
            for capture_name, output_path in diagnostic_names.items():
                captures = list(data_root.rglob(capture_name)) if data_root.exists() else []
                if len(captures) == 1:
                    shutil.move(str(captures[0]), output_path)
            raise SystemExit(f"MesenCE exited with code {result.returncode}; see {args.log}")
        for capture_name, output_path in capture_names.items():
            captures = list(data_root.rglob(capture_name)) if data_root.exists() else []
            if len(captures) != 1:
                raise SystemExit(f"Expected one {capture_name} in {data_root}, found {len(captures)}")
            shutil.move(str(captures[0]), output_path)
            png = output_path.read_bytes()
            if len(png) < 24 or png[:8] != b"\x89PNG\r\n\x1a\n":
                raise SystemExit(f"MesenCE output is not a PNG: {output_path}")
            width = int.from_bytes(png[16:20], "big")
            height = int.from_bytes(png[20:24], "big")
            print(f"captured {width}x{height} MesenCE frame: {output_path}")
        for capture_name, output_path in diagnostic_names.items():
            captures = list(data_root.rglob(capture_name)) if data_root.exists() else []
            if len(captures) == 1:
                shutil.move(str(captures[0]), output_path)
                print(f"saved MesenCE diagnostics: {output_path}")
    finally:
        if changed:
            args.settings.write_bytes(original)


if __name__ == "__main__":
    main()
