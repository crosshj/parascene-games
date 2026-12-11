#!/usr/bin/env python3
"""Build the macOS 12 snes9x capture core used by capture.py.

Official Mesen macOS builds are produced on a newer OS and do not run here.
This compiles snes9x 1.63 with -mmacosx-version-min=12.0 and a small debug hook.
"""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import urllib.request

SHA256 = "84560ce38a734ac8299645883d8e0c0423b7da2430bde5f88276bba1be6d5330"
URL = "https://github.com/snes9xgit/snes9x/archive/refs/tags/1.63.tar.gz"
ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / ".tools" / "snes-capture"
SRC = DEST / "src" / "snes9x-1.63"
MIN = "12.0"


def _sources(makefile):
    text = makefile.read_text()
    found = {}
    for key in ("SOURCES_C", "SOURCES_CXX"):
        lines = []
        grab = False
        for line in text.splitlines():
            if not grab:
                if line.startswith(key):
                    grab = True
                    line = line.split(":=", 1)[1]
                else:
                    continue
            cont = line.rstrip().endswith("\\")
            lines.append(line.replace("\\", " "))
            if not cont:
                break
        paths = []
        for tok in " ".join(lines).split():
            if tok.startswith("$(CORE_DIR)/"):
                paths.append(tok[len("$(CORE_DIR)/"):])
        if not paths:
            raise ValueError(f"{makefile} has no {key}")
        found[key] = paths
    return found["SOURCES_C"], found["SOURCES_CXX"]


def _patch(cpuexec):
    text = cpuexec.read_text()
    if "SnesProfileSample" not in text:
        decl = 'extern "C" void (*SnesProfileSample)(uint32_t pc, uint8_t op);\n\n'
        if "void S9xMainLoop (void)\n" not in text:
            raise ValueError("snes9x CPU loop has no S9xMainLoop")
        text = text.replace("void S9xMainLoop (void)\n", decl + "void S9xMainLoop (void)\n", 1)
        needle = "\t\tRegisters.PCw++;\n\t\t(*Opcodes[Op].S9xOpcode)();\n"
        hook = (
            "\t\tif (SnesProfileSample)\n"
            "\t\t\tSnesProfileSample(Registers.PBPC, Op);\n"
            + needle
        )
        if text.count(needle) != 1:
            raise ValueError("snes9x CPU loop did not match the capture patch")
        cpuexec.write_text(text.replace(needle, hook, 1))
    memmap = cpuexec.with_name("memmap.cpp")
    noisy = memmap.read_text()
    line = '\tprintf("Map_LoROMMap\\n");\n'
    if line in noisy:
        memmap.write_text(noisy.replace(line, "", 1))


def _extract(archive):
    root = DEST / "src"
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    with tarfile.open(archive) as source:
        for entry in source.getmembers():
            name = entry.name
            if name.startswith("/") or ".." in Path(name).parts:
                raise ValueError("snes9x archive contains an invalid path")
            if entry.issym() or entry.islnk():
                raise ValueError("snes9x archive contains a link")
        source.extractall(root)


def _fetch():
    DEST.mkdir(parents=True, exist_ok=True)
    archive = DEST / "snes9x-1.63.tar.gz"
    if not archive.exists():
        print("downloading snes9x 1.63", flush=True)
        with tempfile.NamedTemporaryFile(dir=DEST, delete=False) as tmp:
            tmp_path = Path(tmp.name)
            with urllib.request.urlopen(URL, timeout=120) as response:
                shutil.copyfileobj(response, tmp)
        digest = hashlib.sha256(tmp_path.read_bytes()).hexdigest()
        if digest != SHA256:
            tmp_path.unlink()
            raise ValueError("snes9x archive checksum mismatch")
        tmp_path.replace(archive)
    else:
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        if digest != SHA256:
            raise ValueError("cached snes9x archive checksum mismatch")
    if not (SRC / "cpuexec.cpp").exists():
        _extract(archive)
    _patch(SRC / "cpuexec.cpp")


def _compile(cmd, label):
    result = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode != 0:
        tail = "\n".join(result.stdout.splitlines()[-40:])
        raise ValueError(f"compile failed for {label}\n{tail}")


def _minos(path):
    out = subprocess.run(["otool", "-l", str(path)], check=True, stdout=subprocess.PIPE, text=True).stdout
    lines = out.splitlines()
    for i, line in enumerate(lines):
        if "LC_BUILD_VERSION" not in line and "LC_VERSION_MIN_MACOSX" not in line:
            continue
        for nxt in lines[i:i + 8]:
            part = nxt.strip().split()
            if len(part) == 2 and part[0] in ("minos", "version"):
                return part[1]
    raise ValueError(f"{path} has no macOS deployment target")


def _accepts_this_os(version):
    major = int(version.split(".")[0])
    # arm64 macOS starts at 11. A binary stamped 13 or newer will not launch on 12.5.
    return 11 <= major <= 12


def _build():
    c_sources, cxx_sources = _sources(SRC / "libretro" / "Makefile.common")
    obj = DEST / "obj"
    obj.mkdir(parents=True, exist_ok=True)
    tools = Path(__file__).resolve().parent
    compat = DEST / "include"
    compat.mkdir(parents=True, exist_ok=True)
    inline = compat / "retro_inline.h"
    if not inline.exists():
        inline.write_text(
            "#ifndef RETRO_INLINE_H\n#define RETRO_INLINE_H\n"
            "#ifndef INLINE\n#define INLINE inline\n#endif\n#endif\n")
    includes = [
        f"-I{SRC}", f"-I{SRC / 'apu'}", f"-I{SRC / 'apu' / 'bapu'}", f"-I{SRC / 'libretro'}",
        f"-I{compat}", f"-I{tools}",
    ]
    common = [
        "-O2", "-DNDEBUG", "-fPIC", "-fomit-frame-pointer", f"-mmacosx-version-min={MIN}",
        "-DRIGHTSHIFT_IS_SAR", "-D__LIBRETRO__", "-DALLOW_CPU_OVERCLOCK",
        "-DHAVE_STDINT_H", "-DHAVE_STRINGS_H", *includes,
    ]
    env = os.environ.copy()
    env["MACOSX_DEPLOYMENT_TARGET"] = MIN
    objects = []
    jobs = []
    for rel in c_sources:
        src = SRC / rel
        out = obj / (rel.replace("/", "_") + ".o")
        objects.append(out)
        if not out.exists() or src.stat().st_mtime > out.stat().st_mtime:
            jobs.append((
                ["clang", *common, "-w", "-c", str(src), "-o", str(out)],
                rel,
            ))
    for rel in cxx_sources:
        src = SRC / rel
        out = obj / (rel.replace("/", "_") + ".o")
        objects.append(out)
        if not out.exists() or src.stat().st_mtime > out.stat().st_mtime:
            jobs.append((
                ["clang++", *common, "-std=c++14", "-fno-exceptions", "-fno-rtti", "-w",
                 "-c", str(src), "-o", str(out)],
                rel,
            ))
    debug_src = tools / "snes_debug.cpp"
    debug_obj = obj / "snes_debug.o"
    objects.append(debug_obj)
    if not debug_obj.exists() or debug_src.stat().st_mtime > debug_obj.stat().st_mtime:
        jobs.append((
            ["clang++", *common, "-std=c++14", "-fno-exceptions", "-fno-rtti",
             "-Wall", "-Wextra", "-Wno-unused-parameter", "-c", str(debug_src), "-o", str(debug_obj)],
            "snes_debug.cpp",
        ))
    if jobs:
        print(f"compiling snes9x capture core ({len(jobs)} files)", flush=True)
        import concurrent.futures
        with concurrent.futures.ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as pool:
            futures = [pool.submit(_compile, cmd, label) for cmd, label in jobs]
            for future in concurrent.futures.as_completed(futures):
                future.result()
    dylib = DEST / "snes9x_libretro.dylib"
    newest = max(path.stat().st_mtime for path in objects)
    if not dylib.exists() or newest > dylib.stat().st_mtime:
        subprocess.run(
            ["clang++", f"-mmacosx-version-min={MIN}", "-dynamiclib", "-o", str(dylib),
             *[str(path) for path in objects], "-lm"],
            check=True, env=env)
    host_src = tools / "snes_host.c"
    host = DEST / "snes_host"
    if not host.exists() or host_src.stat().st_mtime > host.stat().st_mtime or newest > host.stat().st_mtime:
        subprocess.run(
            ["clang", f"-mmacosx-version-min={MIN}", "-O2", "-Wall", "-Wextra", "-Wno-unused-parameter",
             f"-I{SRC / 'libretro'}", f"-I{tools}", "-o", str(host), str(host_src), "-ldl", "-lz"],
            check=True, env=env)
    for path in (dylib, host):
        version = _minos(path)
        if not _accepts_this_os(version):
            raise ValueError(
                f"{path.name} requires macOS {version}; this machine needs a binary marked 12.x or older")
    return host, dylib


def ensure():
    _fetch()
    return _build()


if __name__ == "__main__":
    host, dylib = ensure()
    print(host)
    print(dylib)
