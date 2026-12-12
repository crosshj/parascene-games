"""Runner rebuilds only when its disc inputs change."""
import subprocess
import tempfile
import unittest
from pathlib import Path

from runner_sources import (
    DISC_EXTRA, RECIPE, affects_discs, diff_changes_inputs, disc_recipe, inputs_changed,
)


class RunnerSourceTests(unittest.TestCase):
    def test_dragonkin_and_the_site_are_not_disc_inputs(self):
        self.assertFalse(affects_discs('dragonkin/src/main.asm'))
        self.assertFalse(affects_discs('web/index.html'))
        self.assertFalse(affects_discs('scripts/ci/runner_sources.py'))
        self.assertFalse(affects_discs('runner/docs/releases.md'))
        self.assertFalse(affects_discs('runner/cover.png'))
        self.assertTrue(affects_discs('runner/src/main.c'))
        for extra in DISC_EXTRA:
            self.assertTrue(affects_discs(extra))

    def test_only_runner_inputs_and_the_recipe_force_a_build(self):
        self.assertFalse(diff_changes_inputs(
            ['dragonkin/audio/battle.mml', 'web/index.html', 'runner/docs/releases.md'],
            RECIPE, RECIPE))
        self.assertTrue(diff_changes_inputs(['runner/src/main.c'], RECIPE, RECIPE))
        self.assertTrue(diff_changes_inputs([], RECIPE, RECIPE.replace('OFF', 'ON')))
        self.assertTrue(diff_changes_inputs([], None, RECIPE))

    def test_configure_line_is_the_disc_recipe(self):
        text = f'  - run: |\n      {RECIPE}\n'
        self.assertEqual(disc_recipe(text), RECIPE)
        with self.assertRaises(ValueError):
            disc_recipe(text.replace('RUNNER_XA_MUSIC=OFF', 'RUNNER_XA_MUSIC=ON'))

    def test_history_ignores_dragonkin_and_notes(self):
        # CI checks out one commit, so this uses its own repository.
        with tempfile.TemporaryDirectory() as folder:
            repo = Path(folder)
            workflow = repo / '.github' / 'workflows'
            source = repo / 'runner' / 'src'
            notes = repo / 'runner' / 'docs'
            workflow.mkdir(parents=True)
            source.mkdir(parents=True)
            notes.mkdir(parents=True)
            (workflow / 'pages.yml').write_text(f'      {RECIPE}\n')
            (source / 'main.c').write_text('int main(void) { return 0; }\n')
            (notes / 'releases.md').write_text('notes\n')
            _git(repo, 'init', '-b', 'main')
            _git(repo, 'add', '.')
            _commit(repo, 'base')
            base = _head(repo)

            (repo / 'dragonkin').mkdir()
            (repo / 'dragonkin' / 'main.asm').write_text('nop\n')
            _git(repo, 'add', '.')
            _commit(repo, 'dragonkin')
            dragonkin = _head(repo)
            self.assertFalse(inputs_changed(repo, base, dragonkin))

            (notes / 'releases.md').write_text('more notes\n')
            _git(repo, 'add', '.')
            _commit(repo, 'notes')
            noted = _head(repo)
            self.assertFalse(inputs_changed(repo, dragonkin, noted))

            (source / 'main.c').write_text('int main(void) { return 1; }\n')
            _git(repo, 'add', '.')
            _commit(repo, 'code')
            code = _head(repo)
            self.assertTrue(inputs_changed(repo, noted, code))

            (workflow / 'pages.yml').write_text(
                '      ' + RECIPE.replace('OFF', 'ON') + '\n')
            _git(repo, 'add', '.')
            _commit(repo, 'recipe')
            self.assertTrue(inputs_changed(repo, code, _head(repo)))


def _git(repo, *args):
    subprocess.check_call(['git', '-C', str(repo), *args], stdout=subprocess.DEVNULL)


def _commit(repo, message):
    subprocess.check_call([
        'git', '-C', str(repo),
        '-c', 'user.email=ci@example.com', '-c', 'user.name=ci',
        '-c', 'commit.gpgsign=false',
        'commit', '-m', message,
    ], stdout=subprocess.DEVNULL)


def _head(repo):
    return subprocess.check_output(
        ['git', '-C', str(repo), 'rev-parse', 'HEAD'], text=True).strip()
