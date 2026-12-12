#!/usr/bin/env python3
"""Hash the inputs of the CI Runner discs.

A matching hash means the discs already built for that hash can be packaged
again. Dragonkin and the site do not belong in the hash. The configure line
below is the one in `.github/workflows/pages.yml`; changing either without
the other fails this check, so a stale disc is not reused.
"""
import hashlib
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RECIPE = 'cmake -S runner -B runner/build -G Ninja -DRUNNER_XA_MUSIC=OFF'
EXTRA = (
    'web/brand/m5x7.ttf',
    'scripts/ci/runner-toolchain.json',
    'scripts/ci/install_runner_sdk.py',
    'scripts/ci/runner_sources.py',
)


def disc_recipe(text):
    found = [line.strip() for line in text.splitlines() if 'cmake -S runner ' in line]
    if found != [RECIPE]:
        raise ValueError('Runner configure line does not match the cached disc recipe')
    return RECIPE


def sources(root=ROOT):
    listed = subprocess.check_output(
        ['git', 'ls-files', '-z', '--', 'runner'], cwd=root)
    files = [item.decode() for item in listed.split(b'\0') if item]
    for extra in EXTRA:
        if not (root / extra).is_file():
            raise FileNotFoundError(extra)
        files.append(extra)
    return tuple(sorted(set(files)))


def fingerprint(root=ROOT):
    root = Path(root)
    recipe = disc_recipe((root / '.github/workflows/pages.yml').read_text())
    digest = hashlib.sha256()
    digest.update(recipe.encode())
    digest.update(b'\0')
    for rel in sources(root):
        digest.update(rel.encode())
        digest.update(b'\0')
        digest.update((root / rel).read_bytes())
        digest.update(b'\0')
    return digest.hexdigest()


if __name__ == '__main__':
    print(fingerprint())
