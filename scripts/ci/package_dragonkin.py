#!/usr/bin/env python3
"""Validate the Super Nintendo ROM and package the downloadable zip."""
import argparse
import hashlib
import json
import sys
from pathlib import Path
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "dragonkin" / "tools"))
import snes_rom

ASSETS = ('dragonkin.zip', 'dragonkin.zip.sha256', 'dragonkin-build.json')


def package(folder, out, commit, run_url=''):
    if len(commit) != 40 or any(c not in '0123456789abcdef' for c in commit):
        raise ValueError('A full source commit SHA is required')
    rom = folder / 'dragonkin.sfc'
    details = snes_rom.validate(rom.read_bytes())
    out.mkdir(parents=True, exist_ok=True)
    archive = out / 'dragonkin.zip'
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as target:
        target.write(rom, 'dragonkin.sfc')
    with zipfile.ZipFile(archive) as source:
        if source.testzip() is not None or source.namelist() != ['dragonkin.sfc']:
            raise ValueError('ROM archive failed its CRC check')
    with archive.open('rb') as stream:
        digest = hashlib.file_digest(stream, 'sha256').hexdigest()
    (out / 'dragonkin.zip.sha256').write_text(f'{digest}  dragonkin.zip\n')
    metadata = {
        **details, 'commit': commit, 'run_url': run_url, 'sha256': digest,
        'zip_bytes': archive.stat().st_size,
        'toolchain': json.loads(Path(__file__).with_name('dragonkin-toolchain.json').read_text()),
    }
    (out / 'dragonkin-build.json').write_text(json.dumps(metadata, indent=2) + '\n')
    return metadata


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--rom-dir', type=Path, default=Path('build'))
    parser.add_argument('--out', type=Path, default=Path('dragonkin/dist'))
    parser.add_argument('--commit', required=True)
    parser.add_argument('--run-url', default='')
    args = parser.parse_args()
    print(json.dumps(package(args.rom_dir, args.out, args.commit, args.run_url), indent=2))
