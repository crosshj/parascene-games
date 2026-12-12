"""The Runner disc cache must follow Runner inputs and ignore the other game."""
import unittest

from runner_sources import EXTRA, RECIPE, disc_recipe, fingerprint, sources


class RunnerSourceTests(unittest.TestCase):
    def test_disc_inputs_leave_dragonkin_out(self):
        files = sources()
        self.assertIn('runner/CMakeLists.txt', files)
        self.assertIn('runner/src/main.c', files)
        for extra in EXTRA:
            self.assertIn(extra, files)
        self.assertTrue(all(not name.startswith('dragonkin/') for name in files))
        self.assertTrue(all(not name.startswith('web/') or name == 'web/brand/m5x7.ttf'
                            for name in files))

    def test_configure_line_is_the_cached_recipe(self):
        text = (
            '  - run: |\n'
            f'      {RECIPE}\n'
            '      cmake --build runner/build --parallel 2\n'
        )
        self.assertEqual(disc_recipe(text), RECIPE)
        with self.assertRaises(ValueError):
            disc_recipe(text.replace('RUNNER_XA_MUSIC=OFF', 'RUNNER_XA_MUSIC=ON'))

    def test_fingerprint_is_stable(self):
        self.assertEqual(fingerprint(), fingerprint())
        self.assertEqual(len(fingerprint()), 64)
