"""Pick an earlier Runner build and unpack the discs the release step needs."""
import tempfile
import unittest
import zipfile
from pathlib import Path

from restore_runner_discs import candidate_runs, place_discs


def art(name, run, sha, created, expired=False):
    return {
        'name': name, 'expired': expired, 'created_at': created,
        'workflow_run': {'id': run, 'head_sha': sha},
    }


class RestoreDiscTests(unittest.TestCase):
    def test_newest_complete_run_wins_and_the_current_run_is_ignored(self):
        artifacts = [
            art('runner-release', 3, 'new', '2026-12-12T15:00:00Z'),
            art('runner-web', 3, 'new', '2026-12-12T15:00:01Z'),
            art('runner-release', 9, 'self', '2026-12-12T16:00:00Z'),
            art('runner-web', 9, 'self', '2026-12-12T16:00:01Z'),
            art('runner-release', 2, 'old', '2026-12-11T00:00:00Z'),
            art('runner-web', 2, 'old', '2026-12-11T00:00:01Z'),
            art('dragonkin-web', 3, 'new', '2026-12-12T15:00:02Z'),
            art('runner-web', 1, 'partial', '2026-12-12T15:30:00Z'),
            art('runner-release', 4, 'gone', '2026-12-12T17:00:00Z', expired=True),
            art('runner-web', 4, 'gone', '2026-12-12T17:00:01Z', expired=True),
        ]
        chosen = candidate_runs(artifacts, current_run=9)
        self.assertEqual([slot['id'] for slot in chosen], [3, 2])
        self.assertEqual(chosen[0]['sha'], 'new')

    def test_place_discs_writes_the_files_the_package_step_reads(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            release = root / 'release'
            web = root / 'web' / 'build'
            release.mkdir()
            web.mkdir(parents=True)
            with zipfile.ZipFile(release / 'runner.zip', 'w') as archive:
                archive.writestr('runner.bin', b'bin')
                archive.writestr('runner.cue', b'cue')
            (web / 'runner-web.bin').write_bytes(b'web')
            build = root / 'out'
            place_discs(release, root / 'web', build)
            self.assertEqual((build / 'runner.bin').read_bytes(), b'bin')
            self.assertEqual((build / 'runner.cue').read_bytes(), b'cue')
            self.assertEqual((build / 'runner-web.bin').read_bytes(), b'web')
