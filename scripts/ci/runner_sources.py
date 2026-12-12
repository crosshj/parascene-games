#!/usr/bin/env python3
"""Decide whether a push needs a new Runner disc build.

The discs follow the runner tree, the shared credit font, and the pinned SDK.
Dragonkin, the site, and this script do not. The configure line below is the
one in `.github/workflows/pages.yml`.
"""
import argparse
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RECIPE = 'cmake -S runner -B runner/build -G Ninja -DRUNNER_XA_MUSIC=OFF'
DISC_EXTRA = (
    'web/brand/m5x7.ttf',
    'scripts/ci/runner-toolchain.json',
    'scripts/ci/install_runner_sdk.py',
)


def disc_recipe(text):
    found = [line.strip() for line in text.splitlines() if 'cmake -S runner ' in line]
    if found != [RECIPE]:
        raise ValueError('Runner configure line does not match the disc recipe')
    return RECIPE


def recipe_at(root, rev):
    try:
        text = subprocess.check_output(
            ['git', 'show', f'{rev}:.github/workflows/pages.yml'],
            cwd=root, text=True, stderr=subprocess.DEVNULL)
    except subprocess.CalledProcessError:
        return None
    found = [line.strip() for line in text.splitlines() if 'cmake -S runner ' in line]
    return found[0] if len(found) == 1 else None


def changed_paths(root, base, head):
    out = subprocess.check_output(
        ['git', 'diff', '--name-only', base, head, '--', 'runner', *DISC_EXTRA],
        cwd=root, text=True)
    return [line for line in out.splitlines() if line]


# Notes, backups, and the site images are not linked into the discs.
IGNORED = (
    'runner/docs/',
    'runner/bak/',
    'runner/README.txt',
    'runner/TODO.md',
    'runner/TODO-story.md',
    'runner/cover.png',
    'runner/share.png',
)


def affects_discs(path):
    if path in DISC_EXTRA:
        return True
    if not path.startswith('runner/'):
        return False
    return not any(path == item or path.startswith(item) for item in IGNORED)


def diff_changes_inputs(paths, base_recipe, head_recipe):
    if not head_recipe or base_recipe != head_recipe:
        return True
    return any(affects_discs(path) for path in paths)


def inputs_changed(root, base, head):
    return diff_changes_inputs(changed_paths(root, base, head), recipe_at(root, base), recipe_at(root, head))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--diff', nargs=2, metavar=('BASE', 'HEAD'))
    args = parser.parse_args()
    disc_recipe((ROOT / '.github/workflows/pages.yml').read_text())
    if not args.diff:
        raise SystemExit('pass --diff BASE HEAD')
    changed = inputs_changed(ROOT, *args.diff)
    print(f'changed={"true" if changed else "false"}')


if __name__ == '__main__':
    main()
