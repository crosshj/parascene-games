"""Run with python3 tests/test_field_subjects.py from dragonkin."""
import json
from pathlib import Path
import shutil
import struct
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from pack_field_subjects import compile_subjects
from pack_regions import staging
from pack_story import compile_scenes

ART = ROOT / 'assets/field-subjects'


class FieldSubjects(unittest.TestCase):
    def test_staging_comes_from_roles_and_allows_overrides(self):
        self.assertEqual(staging({'actor': 'traveler', 'recruit': 'hero'}),
                         ([{'stage': 'meet'}], [], [{'stage': 'join'}]))
        self.assertEqual(staging({'actor': 'guard', 'enemy': 'boss'}),
                         ([{'stage': 'meet'}], [{'stage': 'challenge'}], []))
        self.assertEqual(staging({'object': 'bell', 'enemy': 'boss'}),
                         ([{'stage': 'inspect'}], [], []))
        self.assertEqual(staging({'object': 'stone', 'stage': 'meet'}),
                         ([{'stage': 'meet'}], [], []))
        for entry in ({'terrain': 'well'}, {'actor': 'smith', 'stage': 'none'}):
            self.assertEqual(staging(entry), ([], [], []))
        with self.assertRaisesRegex(ValueError, 'invalid field staging'):
            staging({'id': 'event', 'stage': 'unknown'})
        with self.assertRaisesRegex(ValueError, 'unknown stage motion'):
            compile_scenes({'sequences': {'Event': [{'stage': 'unknown'}]}}, {}, {})

    def test_named_copies_share_rom_until_their_pixels_differ(self):
        entries = [{'id': 'first', 'actor': 'guard', 'at': [2, 5, 6]},
                   {'id': 'second', 'object': 'statue', 'at': [2, 7, 8]}]
        palette = struct.pack('<16H', *(i * 0x842 for i in range(16)))
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            for filename in ('guard.png', 'statue.png'):
                shutil.copyfile(ART/'thornpath-guard.png', folder/filename)
            before, one = compile_subjects(entries, folder, palette)
            self.assertEqual(before['first'][0], before['second'][0])
            self.assertEqual((before['first'][1], before['second'][1]), (1, 0))
            shutil.copyfile(ART/'sanctuary-note.png', folder/'statue.png')
            after, two = compile_subjects(entries, folder, palette)
            self.assertNotEqual(after['first'][0], after['second'][0])
            self.assertTrue(two.startswith(one))

    def test_replacements_list_covers_every_named_sprite(self):
        steps = json.loads((ROOT/'data/story/regions.json').read_text())
        checklist = (ROOT/'docs/field-art-backlog.md').read_text()
        for step in steps:
            name = step.get('actor') or step.get('object')
            if name:
                self.assertIn(f'(../assets/field-subjects/{name}.png)', checklist)
                self.assertTrue((ART/(name+'.png')).is_file())

    def test_missing_or_ambiguous_subject_is_rejected(self):
        for fields in ({}, {'actor': 'guard', 'object': 'statue'}, {'actor': '../guard'}):
            with self.assertRaises(ValueError):
                compile_subjects([dict(id='event', at=[1, 2, 3], **fields)], ART, bytes(32))


if __name__ == '__main__':
    unittest.main()
