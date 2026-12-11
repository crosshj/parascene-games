#!/usr/bin/env python3
"""Build the pinned Terrific Audio Driver compiler used by the Super Nintendo ROM."""
import argparse
import os
from pathlib import Path
import shutil
import stat
import subprocess

# v0.4.2. The 65816 API in dragonkin/src/tad-audio.asm matches this tag.
TAG = "v0.4.2"
COMMIT = "6f9d0d1e5758588bd672a3806bb9ee0c6471c716"


def executable_name(name):
    return name + ".exe" if os.name == "nt" else name


def install(destination):
    destination = destination.resolve()
    source = destination / "terrific-audio-driver"
    binary = destination / "bin" / executable_name("tad-compiler")
    wav2brr = destination / "bin" / executable_name("wav2brr")
    marker = destination / "installed.sha256"
    if (
        marker.exists()
        and marker.read_text().strip() == COMMIT
        and os.access(binary, os.X_OK)
        and os.access(wav2brr, os.X_OK)
    ):
        return binary
    destination.mkdir(parents=True, exist_ok=True)
    if source.exists():
        shutil.rmtree(source)
    subprocess.run(
        ["git", "clone", "--depth", "1", "--branch", TAG,
         "https://github.com/undisbeliever/terrific-audio-driver.git", str(source)],
        check=True)
    got = subprocess.run(
        ["git", "-C", str(source), "rev-parse", "HEAD"],
        check=True, capture_output=True, text=True).stdout.strip()
    if got != COMMIT:
        raise SystemExit(f"Terrific Audio Driver {TAG} is {got}, expected {COMMIT}")
    subprocess.run(
        ["cargo", "build", "--release", "-p", "tad-compiler", "-p", "wav2brr",
         "--manifest-path", str(source / "Cargo.toml")],
        check=True)
    built = source / "target" / "release" / executable_name("tad-compiler")
    built_wav = source / "target" / "release" / executable_name("wav2brr")
    if not built.is_file() or not built_wav.is_file():
        raise SystemExit("cargo did not produce tad-compiler and wav2brr")
    binary.parent.mkdir(parents=True, exist_ok=True)
    for source_bin, installed in ((built, binary), (built_wav, wav2brr)):
        shutil.copyfile(source_bin, installed)
        installed.chmod(installed.stat().st_mode | stat.S_IEXEC | stat.S_IXGRP | stat.S_IXOTH)
    marker.write_text(COMMIT + "\n")
    return binary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--destination", type=Path, required=True)
    args = parser.parse_args()
    binary = install(args.destination)
    print(binary)


if __name__ == "__main__":
    main()
