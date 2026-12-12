"""Runner rebuilds only when its disc inputs change."""
import subprocess
import unittest
from pathlib import Path

from runner_sources import (
    DISC_EXTRA, RECIPE, ROOT, affects_discs, diff_changes_inputs, disc_recipe, inputs_changed,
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

    def test_cache_commit_left_the_discs_unchanged(self):
        # The commit that introduced disc reuse did not touch Runner sources.
        self.assertFalse(inputs_changed(
            ROOT,
            'a2abd61c49173b59cc9dea031e627b54021ef813',
            '1714ec1c1e72eb9d478057f2c03080bbfb1de4f4'))

    def test_a_runner_source_commit_is_a_change(self):
        sha = subprocess.check_output(
            ['git', 'log', '-1', '--format=%H', '--', 'runner/src'],
            cwd=ROOT, text=True).strip()
        parent = subprocess.check_output(
            ['git', 'rev-parse', sha + '^'], cwd=ROOT, text=True).strip()
        self.assertTrue(inputs_changed(ROOT, parent, sha))
        self.assertTrue((Path(ROOT) / 'runner/src').is_dir())
