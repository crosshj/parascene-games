#!/usr/bin/env python3
"""Copy Runner discs from the newest build whose sources still match."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

from runner_sources import ROOT, inputs_changed

WANTED = ('runner-release', 'runner-web')


def candidate_runs(artifacts, current_run):
    grouped = {}
    for art in artifacts:
        if art.get('expired') or art.get('name') not in WANTED:
            continue
        run = art['workflow_run']
        if str(run['id']) == str(current_run):
            continue
        slot = grouped.setdefault(run['id'], {
            'id': run['id'], 'sha': run['head_sha'],
            'created': art['created_at'], 'names': set(),
        })
        slot['names'].add(art['name'])
        if art['created_at'] > slot['created']:
            slot['created'] = art['created_at']
    ready = [slot for slot in grouped.values() if set(WANTED) <= slot['names']]
    ready.sort(key=lambda slot: slot['created'], reverse=True)
    return ready


def _one(folder, name):
    matches = list(Path(folder).rglob(name))
    if len(matches) != 1:
        raise FileNotFoundError(f'{name} in {folder}')
    return matches[0]


def _zip_member(archive, filename):
    matches = [item for item in archive.namelist()
               if item == filename or item.endswith('/' + filename)]
    if len(matches) != 1:
        raise FileNotFoundError(filename)
    return matches[0]


def place_discs(release_dir, web_dir, build_dir):
    build_dir.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(_one(release_dir, 'runner.zip')) as archive:
        for name in ('runner.bin', 'runner.cue'):
            (build_dir / name).write_bytes(archive.read(_zip_member(archive, name)))
    shutil.copyfile(_one(web_dir, 'runner-web.bin'), build_dir / 'runner-web.bin')


def _gh_json(repo, page):
    raw = subprocess.check_output(
        ['gh', 'api', f'repos/{repo}/actions/artifacts?per_page=100&page={page}'],
        text=True)
    return json.loads(raw)['artifacts']


def _fetch(sha):
    subprocess.check_call(['git', 'fetch', '--quiet', '--depth=1', 'origin', sha])


def restore(root, repo, head, current_run, build_dir=None):
    artifacts = []
    for page in range(1, 4):
        batch = _gh_json(repo, page)
        artifacts.extend(batch)
        if len(batch) < 100:
            break
    build_dir = Path(build_dir or root / 'build')
    for slot in candidate_runs(artifacts, current_run):
        _fetch(slot['sha'])
        if inputs_changed(root, slot['sha'], head):
            print(f"skip run {slot['id']} ({slot['sha'][:12]}): Runner inputs differ")
            continue
        with tempfile.TemporaryDirectory() as folder:
            dest = Path(folder)
            for name, sub in (('runner-release', 'release'), ('runner-web', 'web')):
                subprocess.check_call([
                    'gh', 'run', 'download', str(slot['id']),
                    '-n', name, '-D', str(dest / sub), '-R', repo,
                ])
            place_discs(dest / 'release', dest / 'web', build_dir)
        print(f"Reusing Runner discs from run {slot['id']} ({slot['sha'][:12]})")
        return slot
    raise SystemExit('No earlier Runner discs match these sources')


def main():
    restore(
        ROOT,
        os.environ['GITHUB_REPOSITORY'],
        os.environ['GITHUB_SHA'],
        os.environ['GITHUB_RUN_ID'],
    )


if __name__ == '__main__':
    main()
