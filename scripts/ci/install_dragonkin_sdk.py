#!/usr/bin/env python3
"""Build the checksum-pinned WLA DX assembler used for Super Nintendo ROMs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tarfile
import tempfile
import urllib.request

MANIFEST = Path(__file__).with_name('dragonkin-toolchain.json')
TOOLS = ('wla-65816', 'wla-spc700', 'wlalink')


def executable_name(name):
    return name + '.exe' if os.name == 'nt' else name


def _extract(archive, destination):
    with tarfile.open(archive) as source:
        for entry in source.getmembers():
            name = entry.name
            if name.startswith('/') or '..' in Path(name).parts:
                raise ValueError('Toolchain archive contains an invalid path')
            target = (destination / name).resolve()
            if not target.is_relative_to(destination.resolve()):
                raise ValueError('Toolchain archive contains an invalid path')
            if entry.issym() or entry.islnk():
                link = Path(entry.linkname)
                if link.is_absolute() or '..' in link.parts:
                    raise ValueError('Toolchain archive contains an invalid symbolic link')
        source.extractall(destination)


def install(destination, archive=None):
    config = json.loads(MANIFEST.read_text())
    source = destination / config['directory']
    bindir = destination / 'bin'
    marker = destination / 'installed.sha256'
    ready = all(os.access(bindir / executable_name(name), os.X_OK) for name in TOOLS)
    if not marker.exists() or marker.read_text().strip() != config['sha256'] or not ready:
        destination.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory() as folder:
            package = Path(folder) / 'wla-dx.tar.gz'
            if archive:
                shutil.copyfile(archive, package)
            else:
                with urllib.request.urlopen(config['url'], timeout=120) as response, package.open('wb') as out:
                    shutil.copyfileobj(response, out)
            with package.open('rb') as stream:
                digest = hashlib.file_digest(stream, 'sha256').hexdigest()
            if digest != config['sha256']:
                raise ValueError('Toolchain archive checksum mismatch')
            if source.exists():
                shutil.rmtree(source)
            _extract(package, destination)
        build = destination / 'build'
        if build.exists():
            shutil.rmtree(build)
        subprocess.run(
            ['cmake', '-S', str(source), '-B', str(build), '-DCMAKE_BUILD_TYPE=Release',
             '-DCMAKE_POLICY_VERSION_MINIMUM=3.5'],
            check=True)
        subprocess.run(
            ['cmake', '--build', str(build), '--target', *TOOLS, '--parallel'],
            check=True)
        bindir.mkdir(parents=True, exist_ok=True)
        found = {}
        expected = {executable_name(name): name for name in TOOLS}
        for path in build.rglob('*'):
            if path.name in expected and path.is_file() and not path.is_symlink():
                found.setdefault(expected[path.name], path)
        missing = [name for name in TOOLS if name not in found]
        if missing:
            raise ValueError(f'Toolchain build did not produce: {", ".join(missing)}')
        for name, path in found.items():
            target = bindir / executable_name(name)
            shutil.copyfile(path, target)
            target.chmod(target.stat().st_mode | stat.S_IEXEC | stat.S_IXGRP | stat.S_IXOTH)
        marker.write_text(config['sha256'] + '\n')
    for name in TOOLS:
        tool = bindir / executable_name(name)
        if not os.access(tool, os.X_OK):
            raise ValueError(f'Toolchain tool missing or not executable: {name}')
    return bindir


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--destination', type=Path, required=True)
    parser.add_argument('--archive', type=Path, help='Verify/install an already downloaded archive')
    args = parser.parse_args()
    bindir = install(args.destination.resolve(), args.archive)
    print(bindir)
    if os.environ.get('GITHUB_PATH'):
        with open(os.environ['GITHUB_PATH'], 'a') as out:
            out.write(f'{bindir}\n')
