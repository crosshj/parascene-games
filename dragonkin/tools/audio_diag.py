#!/usr/bin/env python3
"""Diagnose the boot theme's samples, loops, mix, and playback path.

The ROM build writes each instrument as one silent BRR block plus one cycle.
This suite encodes that wave with wav2brr, decodes it the way the S-DSP does,
and fails if the looping block still carries the filter-0 spike. It then
compiles solos, a dry mix, and the full score. When tad-render is installed,
those songs are played through the same S-DSP emulator the TAD GUI uses.

    python3 dragonkin/tools/audio_diag.py
"""
import json
import math
import os
import shutil
import struct
import subprocess
import sys
import wave
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import pack_music  # noqa: E402

ROOT = TOOLS.parents[1]
AUDIO = ROOT / "dragonkin" / "audio"
PROJECT = AUDIO / "dragonkin.terrificaudio"
WEB = ROOT / "web" / "index.html"
BLOCK = 9
MIN16 = -32768

# Reconstruction error of a clean dupe-block loop is a few dozen counts.
# The filter-0 loop this suite is guarding against misses by about 500.
PEAK_ERROR_LIMIT = 80
STEP_EXCESS_LIMIT = 40


def find_tool(name):
    home = Path(os.environ.get("TAD", str(Path.home() / "tad"))) / "bin" / name
    candidates = [
        home,
        Path.home() / "tad" / "bin" / name,
        Path("/tmp/terrific-audio-driver/target/release") / name,
    ]
    for path in candidates:
        if path.is_file() and os.access(path, os.X_OK):
            return path
    found = shutil.which(name)
    return Path(found) if found else None


def clamp_clip(value):
    value = max(-32768, min(32767, int(value)))
    shifted = (value << 1) & 0xFFFF
    if shifted >= 32768:
        shifted -= 65536
    return shifted >> 1


def filter_prediction(kind, previous, older):
    if kind == 0:
        return 0
    if kind == 1:
        return previous + ((-previous) >> 4)
    if kind == 2:
        return (previous << 1) + ((-((previous << 1) + previous)) >> 5) - older + (older >> 4)
    return (
        (previous << 1)
        + ((-(previous + (previous << 2) + (previous << 3))) >> 6)
        - older
        + (((older << 1) + older) >> 4)
    )


def decode_block(block, prev1, prev2):
    header = block[0]
    shift = header >> 4
    kind = (header >> 2) & 3
    p1 = prev1 >> 1
    p2 = prev2 >> 1
    out = []
    for index in range(16):
        byte = block[1 + index // 2]
        nibble = (byte >> 4) if (index & 1) == 0 else (byte & 0xF)
        if nibble & 8:
            nibble -= 16
        if shift <= 12:
            sample = (nibble << shift) >> 1
        else:
            sample = 0 if nibble >= 0 else -2048
        sample = clamp_clip(sample + filter_prediction(kind, p1, p2))
        p2 = p1
        p1 = sample
        out.append(p1 << 1)
    return out


def decode_brr(data, passes=4):
    loop_off = struct.unpack_from("<H", data, 0)[0]
    payload = data[2:]
    frames = []
    headers = []
    prev1 = prev2 = 0
    index = 0
    blocks = len(payload) // BLOCK
    loop_sample = None
    for number in range(blocks * passes):
        if loop_sample is None and index == loop_off and number:
            loop_sample = len(frames)
        samples = decode_block(payload[index:index + BLOCK], prev1, prev2)
        if number < blocks:
            headers.append(samples and payload[index])
        frames.extend(samples)
        prev1, prev2 = samples[-1], samples[-2]
        index += BLOCK
        if index >= len(payload):
            index = loop_off
    return frames, headers, 0 if loop_sample is None else loop_sample


def gaussian_runs(samples):
    run = count = 0
    for sample in samples:
        if sample == MIN16:
            run += 1
            if run == 3:
                count += 1
        else:
            run = 0
    return count


def self_check_decoder():
    sine = bytes([
        0xC0, 0x00, 0x12, 0x23, 0x44, 0x55, 0x66, 0x77, 0x77, 0x9C, 0x5E, 0x00, 0x00, 0x00,
        0xF0, 0xF0, 0xE0, 0xFF, 0x7C, 0xAD, 0xBB, 0xCB, 0xBB, 0xCC, 0xBD, 0xCD, 0xDD, 0x79,
        0xBB, 0xAC, 0xBC, 0xBD, 0xDD, 0xEE, 0xF0, 0xF0,
    ])
    expected = [
        0, 0, 4096, 8192, 8192, 12288, 16384, 16384, 20480, 20480, 24576, 24576, 28672,
        28672, 28672, 28672, 30784, 30994, 30680, 29944, 28876, 27556, 26052, 24422, 22202,
        20050, 17474, 15106, 11920, 9144, 6232, 3256, 18, -2998, -6044, -9068, -11898,
        -14654, -17306, -19832, -22088, -24090, -25982, -27500, -28818, -29826, -30564,
        -31072, -31220, -31024, -30640, -29836, -28792, -27428, -25934, -24110, -22032,
        -19782, -17312, -14714, -11948, -8982, -6050, -3114,
    ]
    got = []
    prev1 = prev2 = 0
    for offset in range(0, len(sine), BLOCK):
        samples = decode_block(sine[offset:offset + BLOCK], prev1, prev2)
        got.extend(samples)
        prev1, prev2 = samples[-1], samples[-2]
    if got != expected:
        raise SystemExit("BRR decoder does not match Terrific Audio Driver's sine vector")


def source_report(name, cycle, harmonics, amp):
    body = pack_music.tone(cycle, harmonics, amp)
    wave = pack_music.instrument_wave(cycle, harmonics, amp)
    problems = []
    if len(wave) % 16:
        problems.append(f"length {len(wave)} is not a multiple of 16")
    if wave[:pack_music.LEAD] != [0] * pack_music.LEAD:
        problems.append("the forced filter-0 block is not silence")
    peak = max(abs(sample) for sample in body)
    if peak > 12000:
        problems.append(f"source peak {peak} leaves too little gaussian headroom")
    if any(abs(sample) >= 32767 for sample in wave):
        problems.append("source samples are already clipped")
    dc = sum(body) / len(body)
    if abs(dc) > 1:
        problems.append(f"DC offset {dc:.2f}")
    seam = body[0] - body[-1]
    neighbor = body[1] - body[0]
    if abs(seam - neighbor) > 2:
        problems.append(f"source loop step {seam} does not continue the wave ({neighbor})")
    return wave, body, problems, peak, dc


def loop_error(decoded, loop_sample, body):
    period = len(body)
    start = loop_sample + period
    window = decoded[start:start + period]
    best = None
    for shift in range(period):
        error = [window[index] - body[(index + shift) % period] for index in range(period)]
        rms = math.sqrt(sum(item * item for item in error) / period)
        peak = max(abs(item) for item in error)
        if best is None or rms < best[0]:
            best = (rms, peak, shift)
    source_step = max(abs(body[index] - body[index - 1]) for index in range(1, period))
    decoded_step = max(abs(window[index] - window[index - 1]) for index in range(1, period))
    seam = window[0] - decoded[start - 1]
    return best[0], best[1], decoded_step - source_step, seam, source_step


def encode(wav2brr, wave, destination):
    pack_music.write_wav(destination.with_suffix(".wav"), wave)
    result = subprocess.run(
        [
            str(wav2brr), str(destination.with_suffix(".wav")),
            "-o", str(destination),
            "-l", str(pack_music.LEAD),
            "--dupe-block-hack", str(pack_music.DUPE_BLOCKS),
        ],
        capture_output=True, text=True)
    return result


def inspect_samples(wav2brr):
    work = Path("/tmp/dragonkin-audio-diag")
    work.mkdir(exist_ok=True)
    print("samples")
    failed = False
    for name, cycle, harmonics, amp in pack_music.INSTRUMENTS:
        wave, body, problems, peak, dc = source_report(name, cycle, harmonics, amp)
        encoded = encode(wav2brr, wave, work / f"{name}.brr")
        gaussian = "gaussian overflow" in (encoded.stderr + encoded.stdout).lower() or encoded.returncode != 0
        if gaussian:
            problems.append(encoded.stderr.strip() or "wav2brr rejected the sample")
        else:
            decoded, _headers, loop_sample = decode_brr((work / f"{name}.brr").read_bytes())
            runs = gaussian_runs(decoded)
            if runs:
                problems.append(f"{runs} gaussian overflow runs (three -32768 samples)")
            rms, peak_error, excess, seam, source_step = loop_error(decoded, loop_sample, body)
            if peak_error > PEAK_ERROR_LIMIT:
                problems.append(f"decoded peak error {peak_error}")
            if excess > STEP_EXCESS_LIMIT:
                problems.append(f"decoded step exceeds the source by {excess}")
            print(
                f"  {name}: source peak {peak} dc {dc:.2f} step {source_step}; "
                f"loop rms {rms:.1f} peak error {peak_error} excess step {excess}"
            )
        if problems:
            failed = True
            for problem in problems:
                print(f"  {name}: {problem}")
    return failed


def compiler_check(compiler, project):
    result = subprocess.run([str(compiler), "check", str(project)], capture_output=True, text=True)
    text = (result.stdout + result.stderr).strip()
    print("tad-compiler check")
    print("  " + text.replace("\n", "\n  "))
    return result.returncode != 0 or "will fit in audio-RAM" not in text


def arrangement_project(directory):
    project = json.loads(PROJECT.read_text())
    for sample in project["brr_samples"]:
        sample["source"]["source"] = "samples/" + Path(sample["source"]["source"]).name
    songs = {
        "solo_pad": solo("pad", "adsr 4 2 7 4", (2, 5)),
        "solo_flute": solo("flute", "adsr 4 1 5 3", (3, 5)),
        "solo_bell": solo("bell", "adsr 10 5 2 8", (3, 6)),
        "bell_hard_off": bell_pattern(False),
        "bell_gain_release": bell_pattern(True),
        "dry": strip_echo((AUDIO / "boot.mml").read_text()),
        "boot": (AUDIO / "boot.mml").read_text(),
    }
    shutil.copyfile(AUDIO / project["sound_effect_file"], directory / project["sound_effect_file"])
    project["songs"] = []
    for name, text in songs.items():
        (directory / f"{name}.mml").write_text(text)
        project["songs"].append({"name": name, "source": f"{name}.mml"})
    path = directory / "diag.terrificaudio"
    path.write_text(json.dumps(project, indent=2) + "\n")
    sample_dir = directory / "samples"
    sample_dir.mkdir(exist_ok=True)
    pack_music.write_samples()
    for sample in project["brr_samples"]:
        shutil.copy(AUDIO / sample["source"]["source"], sample_dir)
    return path, list(songs)


def solo(name, envelope, octaves):
    first, last = octaves
    notes = " ".join(f"o{octave} c2" for octave in range(first, last + 1))
    return (
        f"#Title {name}\n#Tempo 64\n#ZenLen 192\n#MainVolume 56\n"
        f"@{name} {name} {envelope}\n"
        f"A @{name} l2 v8 p64\nA {notes}\n"
    )


def bell_pattern(gain_release):
    release = " q8,E18" if gain_release else ""
    return (
        "#Title bell\n#Tempo 64\n#ZenLen 192\n#MainVolume 56\n"
        "@bell bell adsr 10 5 2 8\n"
        f"A @bell l16 v8 p64{release}\n"
        "A o4 c d e f g a b >c <b a g f e d c\n"
    )


def strip_echo(text):
    kept = []
    for line in text.splitlines():
        if line.startswith("#Echo"):
            continue
        kept.append(line.replace(" E", ""))
    return "\n".join(kept) + "\n"


def render_songs(renderer, project, names, directory):
    print("emulator (same S-DSP as the TAD GUI, stereo)")
    failed = False
    for name in names:
        seconds = "6" if name in {"boot", "dry"} else "4"
        destination = directory / f"{name}.wav"
        result = subprocess.run(
            [str(renderer), str(project), name, seconds, str(destination)],
            capture_output=True, text=True)
        line = (result.stdout or result.stderr).strip()
        print(f"  {name}: {line}")
        if result.returncode != 0:
            failed = True
            continue
        if "clips 0" not in line:
            failed = True
            print(f"  {name}: mix reached the 16-bit rails")
    return failed


def browser_path():
    text = WEB.read_text()
    print("browser player")
    synced = '"audio_sync = true\\naudio_latency = 128\\n"' in text and "function freeRun()" in text
    fifo = "registerProcessor(\"emu-fifo\"" in text
    print(
        "  Both cores keep audio sync, run without vsync after start, and play through one worklet FIFO."
        if synced and fifo
        else "  the page emulator settings are not the ones the diagnostic expects."
    )
    print("  pumpAudio only resumes the page AudioContext. It does not resample emulator frames.")
    print("  Dragonkin has no webpage audio file. The theme is the emulated APU.")
    return not (synced and fifo)


def external_players():
    print("other players")
    found = [name for name in ("snes9x", "ares", "bsnes", "mame") if shutil.which(name)]
    if found:
        print("  installed: " + ", ".join(found))
    else:
        print("  no standalone SNES emulator is installed. The GUI comparison is tad-render.")
    return False


def main():
    self_check_decoder()
    wav2brr = find_tool("wav2brr")
    compiler = find_tool("tad-compiler")
    renderer = find_tool("tad-render")
    if wav2brr is None or compiler is None:
        raise SystemExit("wav2brr and tad-compiler are required (see scripts/ci/install_tad.py)")
    failed = inspect_samples(wav2brr)
    failed = compiler_check(compiler, PROJECT) or failed
    work = Path("/tmp/dragonkin-audio-diag")
    project, names = arrangement_project(work)
    failed = compiler_check(compiler, project) or failed
    spc = work / "boot.spc"
    exported = subprocess.run(
        [str(compiler), "song2spc", "-o", str(spc), str(project), "boot"],
        capture_output=True, text=True)
    if exported.returncode != 0:
        failed = True
        print(exported.stderr.strip())
    else:
        print(f"spc export: {spc} ({spc.stat().st_size} bytes)")
    if renderer is None:
        print("tad-render is not installed, so the songs were compiled but not played")
        failed = True
    else:
        failed = render_songs(renderer, project, names, work) or failed
    failed = browser_path() or failed
    failed = external_players() or failed
    if failed:
        raise SystemExit(1)
    print("audio path checks passed")


if __name__ == "__main__":
    main()
