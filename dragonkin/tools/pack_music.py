#!/usr/bin/env python3
"""Compile the Terrific Audio Driver score into the ROM.

boot.mml is the song. Each wave is one cycle, preceded by one silent BRR
block. The project loops after that block and duplicates two blocks so the
filter history matches. A filter-0 loop on the tone itself quantizes one
block badly, and that error repeats at the note and sounds like crackle.
tad-compiler turns the project into the loader, the driver, and the song,
and this writes the WLA include the ROM links.
"""
import math
import struct
import subprocess
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "audio" / "dragonkin.terrificaudio"
SCORE = ROOT / "audio" / "boot.mml"
SAMPLES = ROOT / "audio" / "samples"
RATE = 32000
# The encoder always writes the first BRR block with filter 0. Silence is
# exact in that block. The tone starts on the next block, which may use a
# predictive filter. Sixteen samples is one block.
LEAD = 16
# Blocks copied after the loop point so the looping block is encoded with
# the same filter history the chip has when it wraps.
DUPE_BLOCKS = 2
INSTRUMENTS = (
    ("pad", 128, ((1, 1.0), (2, 0.04)), 6000),
    ("flute", 64, ((1, 1.0), (2, 0.12)), 6500),
    ("bell", 64, ((1, 1.0), (2, 0.22)), 6000),
    ("drum", 64, ((1, 1.0), (2, 0.45), (3, 0.2)), 11000),
)
# Battle-only voices. A long cycle puts the fundamental in the low register,
# and the clip stays on the first few harmonics so the note does not chirp.
CRUNCH = (
    ("growl", 256, ((1, 1.0), (2, 0.4), (3, 0.18), (4, 0.06)), 14000, 1.6),
    ("grit", 128, ((1, 1.0), (2, 0.3), (3, 0.35), (4, 0.1), (5, 0.06)), 14000, 1.8),
    ("rasp", 128, ((1, 1.0), (2, 0.16), (3, 0.28), (5, 0.08)), 13000, 1.6),
    ("thump", 128, ((1, 1.0), (2, 0.5), (3, 0.22), (4, 0.08)), 15000, 2.0),
)


def tone(cycle, harmonics, amp, drive=0):
    samples = []
    for i in range(cycle):
        t = 2 * math.pi * i / cycle
        shaped = sum(weight * math.sin(n * t) for n, weight in harmonics)
        if drive:
            shaped = math.tanh(shaped * drive)
        samples.append(shaped)
    peak = max(abs(sample) for sample in samples)
    return [int(round(sample / peak * amp)) for sample in samples]


def write_wav(path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(b"".join(struct.pack("<h", sample) for sample in samples))


def instrument_wave(cycle, harmonics, amp, drive=0):
    return [0] * LEAD + tone(cycle, harmonics, amp, drive)


def write_samples():
    for name, cycle, harmonics, amp in INSTRUMENTS:
        write_wav(SAMPLES / f"{name}.wav", instrument_wave(cycle, harmonics, amp))
    for name, cycle, harmonics, amp, drive in CRUNCH:
        write_wav(SAMPLES / f"{name}.wav", instrument_wave(cycle, harmonics, amp, drive))


def song_defines(header):
    lines = []
    for line in header.splitlines():
        line = line.strip().rstrip(",")
        if not line.startswith("SONG_") or "=" not in line:
            continue
        name, value = (part.strip() for part in line.split("=", 1))
        value = value.split()[0].rstrip(";")
        if name == "SONG_BLANK":
            continue
        lines.append(f".define {name.upper()} {int(value)}")
    if not any(line.startswith(".define SONG_BOOT ") for line in lines):
        raise SystemExit("tad-compiler did not export SONG_boot")
    return lines


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: pack_music.py OUTPUT_DIR TAD-COMPILER")
    out = Path(sys.argv[1])
    compiler = sys.argv[2]
    out.mkdir(parents=True, exist_ok=True)
    write_samples()
    asm_path = out / "audio.asm"
    bin_path = out / "audio.bin"
    enum_path = out / "audio-enums.h"
    subprocess.run(
        [compiler, "check", str(PROJECT)],
        check=True)
    subprocess.run(
        [
            compiler, "pv-export", "--lorom", "--bank", "2",
            "--output-asm", str(asm_path),
            "--output-bin", str(bin_path),
            "--output-inc", str(enum_path),
            str(PROJECT),
        ],
        check=True)
    defines = song_defines(enum_path.read_text())
    lines = [
        line for line in asm_path.read_text().splitlines()
        if not line.startswith(".export ")
    ]
    asm_path.write_text("\n".join(lines) + "\n")
    (out / "songid.inc").write_text("\n".join(defines) + "\n")
    print(f"songs: {', '.join(defines)}, {bin_path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
