#!/usr/bin/env python3
"""Compile the Terrific Audio Driver score into the ROM.

Pitched waves use one cycle preceded by one silent BRR block.
The project loops after that block and duplicates two blocks so the
filter history matches. A filter-0 loop on the tone itself quantizes one
block badly, and that error repeats at the note and sounds like crackle.
tad-compiler turns the project into the loader, the driver, and the song,
and this writes the WLA include the ROM links.
"""
import math
import random
import struct
import subprocess
import sys
import json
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
# Keep the field timbres separate. The horn has a strong third harmonic,
# the bow a brighter upper register, and the bass leaves space for the kick.
BATTLE_TONES = (
    ("growl", 256, ((1, 1), (2, .52), (3, .36), (4, .15), (6, .09), (8, .05)), 18000, 1.1),
    ("horn", 128, ((1, 1), (2, .68), (3, .66), (4, .32), (5, .27), (6, .19), (8, .08)), 15500, .93),
    ("bow", 128, tuple((n, (-1)**(n+1) / n**.92) for n in range(1, 14)), 15000, .85),
    ("chime", 64, ((1, 1), (2, .15), (3, .13), (5, .24), (8, .08)), 15000, 0),
)


def guitar_wave():
    """Two periods of the root and three of the fifth make one seamless loop."""
    cycle = 512
    body = []
    for i in range(cycle):
        t = math.tau * i / cycle
        # Add the fifth before saturation so the two strings interact.
        pickup = sum(weight * (math.sin(2*n*t) + .72*math.sin(3*n*t))
                     for n, weight in ((1, 1), (2, .41), (3, .58), (5, .26), (8, .14)))
        body.append(math.tanh(2.4*pickup))
    # Roll off the brittle upper harmonics and emphasize the pick attack.
    body = [sum(body[(i-j) % cycle] for j in range(5)) / 5 for i in range(cycle)]
    rng = random.Random(902)
    attack = [(v + .36*rng.uniform(-1, 1)*(1-i/cycle)**3) * min(1, i/12)
              for i, v in enumerate(body)]
    return [0]*LEAD + [round(v*14600) for v in attack + body]


def battle_hits():
    """Design finite percussion and a rising air sweep at their playback rates."""
    rng = random.Random(517)
    for name, rate, size, peak in (
        ("kick", 16000, 3584, 25000),
        ("snare", 16000, 3200, 22500),
        ("hat", 24000, 1536, 16000),
        ("crash", 16000, 7168, 17000),
        ("rush", 12000, 9600, 18000),
        ("tread", 12000, 896, 15000),
        ("blade", 16000, 2080, 24000),
        ("impact", 16000, 2304, 28000),
        ("fall", 12000, 5184, 22000),
    ):
        samples = []
        low = band = last = phase = 0.0
        for i in range(size):
            t, u = i / rate, i / size
            noise = rng.uniform(-1, 1)
            high = noise - last
            last = noise
            if name == "tread":
                # Soft sole contact followed by a short brush of grit.
                low += .32 * (noise-low)
                value = (.6*math.sin(920*t) + low)*math.exp(-65*t) + .28*low*math.sin(math.pi*u)**2
            elif name == "blade":
                f = 2*math.sin(math.pi*(600+2550*math.sin(math.pi*u)**2)/rate)
                low += f*band
                band += f*(noise-low-.24*band)
                value = (band+.18*high)*math.sin(math.pi*u)**2
            elif name == "impact":
                phase += math.tau*(85+310*math.exp(-t*66))/rate
                value = (1.1*math.sin(phase)+.45*noise)*math.exp(-t*28)
                value += (high+.4*math.sin(14500*t))*math.exp(-t*98)
            elif name == "fall":
                phase += math.tau*(54+290*(1-u)**3)/rate
                low += (.07+.42*(1-u)**2)*(noise-low)
                value = (1-u)**1.3*(1.4*low+.34*math.sin(phase)+.17*math.sin(phase*1.52))
            elif name == "kick":
                # Short beater click, falling body, then a low drum head.
                phase += math.tau * (49 + 139 * math.exp(-t*57) + 580 * math.exp(-t*410)) / rate
                value = math.sin(phase) * math.exp(-t*14) + .6 * noise * math.exp(-t*460)
            elif name == "snare":
                phase += math.tau * (185 + 90 * math.exp(-t*70)) / rate
                body = math.sin(phase) + .48 * math.sin(phase*1.52)
                value = .65 * body * math.exp(-t*32) + (noise + .32*high) * math.exp(-t*19)
            elif name in ("hat", "crash"):
                metal = sum(math.sin(math.tau*f*t) for f in (3147, 4201, 4984, 6129, 7403))
                value = (.75*high + .35*noise + .105*metal) * math.exp(-u*4.6)
            else:
                # Sweep a resonant band of noise up through the stereo field.
                f = 2 * math.sin(math.pi * (180 + 2280 * u**2) / rate)
                low += f * band
                band += f * (noise - low - .39 * band)
                value = (band + .14*noise) * math.sin(math.pi * u**1.65)
            samples.append(value * min(1, i/6, (size-1-i)/96))
        gain = peak / max(map(abs, samples))
        yield name, [round(gain * v) for v in samples]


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
    for name, cycle, harmonics, amp, drive in BATTLE_TONES:
        write_wav(SAMPLES / f"{name}.wav", instrument_wave(cycle, harmonics, amp, drive))
    write_wav(SAMPLES / "guitar.wav", guitar_wave())
    for name, samples in battle_hits():
        write_wav(SAMPLES / f"{name}.wav", samples)


def write_encounter():
    # Keep the two sections separately auditionable. The ROM starts one SPC
    # song, so the echo tail and the clock continue through the downbeat.
    intro = (PROJECT.parent / "alert.mml").read_text()
    loop = (PROJECT.parent / "battle.mml").read_text()
    def settings(mml):
        return [line for line in mml.splitlines() if line.startswith("#") and not line.startswith("#Title")]
    if settings(intro) != settings(loop):
        raise ValueError("The encounter and battle must share tempo, volume and echo settings")
    body = "\n".join(line for line in loop.splitlines() if not line.startswith("#"))
    full = intro.replace("#Title Into the Rift", "#Title Battle sequence") + "\n" + body + "\n"
    (SAMPLES / "encounter.mml").write_text(full)


def song_defines(header):
    lines = []
    for line in header.splitlines():
        line = line.strip().rstrip(",")
        if not line.startswith(("SONG_", "SFX_")) or "=" not in line:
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
    write_encounter()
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
    song_ids = {
        line.split()[1].removeprefix("SONG_").lower(): int(line.split()[2])
        for line in defines if line.startswith(".define SONG_")
    }
    bank = json.loads(PROJECT.read_text())
    songs = bank["songs"]
    playlist = sorted(
        ({"id": song["name"], "number": song_ids[song["name"]],
          "title": next((line.removeprefix("#Title ").strip()
                         for line in (PROJECT.parent / song["source"]).read_text().splitlines()
                         if line.startswith("#Title ")), song["name"])}
         for song in songs), key=lambda song: song["number"])
    (out / "playlist.json").write_text(json.dumps(playlist, indent=2) + "\n")
    sfx_ids = {
        line.split()[1].removeprefix("SFX_").lower(): int(line.split()[2])
        for line in defines if line.startswith(".define SFX_")
    }
    sfx_titles = {"down": "Enemy defeated", "strike": "Enemy hit", "hurt": "Party hit",
                  "swipe": "Sword swing", "claw": "Claw swipe", "select": "Confirm",
                  "back": "Back", "step": "Left step", "step2": "Right step"}
    sfx_categories = {
        **{name: "Battle" for name in ("down", "strike", "hurt", "swipe", "claw")},
        **{name: "Menu" for name in ("select", "back")},
        **{name: "Movement" for name in ("step", "step2")},
    }
    effects = sorted(({"id": name, "number": number,
                       "title": sfx_titles.get(name, name.replace("_", " ").title()),
                       "category": sfx_categories.get(name, "Sound effect")}
                      for name, number in sfx_ids.items()), key=lambda effect: effect["number"])
    (out / "sfx-playlist.json").write_text(json.dumps(effects, indent=2) + "\n")
    defines.append(f".define SONG_COUNT {len(playlist)}")
    lines = [
        line for line in asm_path.read_text().splitlines()
        if not line.startswith(".export ")
    ]
    asm_path.write_text("\n".join(lines) + "\n")
    (out / "songid.inc").write_text("\n".join(defines) + "\n")
    print(f"songs: {', '.join(defines)}, {bin_path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
