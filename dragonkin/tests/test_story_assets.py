"""Run after building the ROM with python3 tests/test_story_assets.py."""
import json
from pathlib import Path
import struct
import sys
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from pack_rules import formation_hp
from pack_story import bind_encounters
from pack_veyrwood_town import _snes_word


class StoryAssets(unittest.TestCase):
    def test_compact_inns_use_the_sheet_sign_above_the_door(self):
        config = json.loads((ROOT/'data/story/villages.json').read_text())
        build = ROOT/'build'
        chr_data = (build/'town.chr').read_bytes()
        palette = struct.unpack('<256H', (build/'town.pal').read_bytes())
        signs = json.loads((ROOT/'assets/town-signs.json').read_text())
        sign = int(next(i for i, role in signs.items() if role == 'inn'))
        sheet = Image.open(ROOT/'assets/ff1-town-tiles.png').convert('RGB')
        sy, sx = divmod(sign, sheet.width//16)
        for town in config['villages']:
            doors = town.get('doors', config['doors'])
            if 'inn' not in doors:
                continue
            slug = town['name'].lower().replace(' ', '-')
            data = (build/f'story-{slug}.map').read_bytes()
            for y in range(16):
                for x in range(16):
                    word = _snes_word(doors['inn']*2 + x//8, 42 + y//8)
                    tile = struct.unpack_from('<H', data, word*2)[0]
                    index = sum(((chr_data[tile*64 + (p//2)*16 + (y%8)*2 + p%2]
                                  >> (7-x%8)) & 1) << p for p in range(8))
                    rgb = sheet.getpixel((sx*16+x, sy*16+y))
                    expected = sum((c >> 3) << (5*i) for i,c in enumerate(rgb))
                    self.assertEqual(palette[index], expected, (slug,x,y))

    def test_reordered_encounters_bind_by_name(self):
        encounters = [{'id': 'other'}, {'id': 'keeper'}]
        campaign = {'bosses': [{'approach': {'scene': 'gate'}, 'encounter': 'keeper'}]}
        scenes = {'sequences': {'gate': [{'battle': 'keeper'}]}}
        bind_encounters(encounters, campaign, scenes)
        self.assertEqual(campaign['bosses'][0]['encounter'], 1)
        self.assertEqual(scenes['sequences']['gate'], [{'battle': 1}])
        with self.assertRaisesRegex(ValueError, 'Unknown story formation'):
            bind_encounters(encounters, {}, {'sequences': {'gate': [{'battle': 'missing'}]}})

    def test_formation_hp_preserves_total_and_living_members(self):
        species = {'boss': {'hp': 255}, 'minion': {'hp': 10}}
        fight = {'id': 'example', '_members': ['boss','minion','minion']}
        self.assertEqual(formation_hp(fight, species), [255,10,10])
        for total in (3, 4, 80, 200, 275):
            values = formation_hp(dict(fight, hp_budget=total), species)
            self.assertEqual(sum(values), total)
            self.assertGreater(min(values), 0)
        with self.assertRaises(ValueError):
            formation_hp(dict(fight, hp_budget=2), species)


if __name__ == '__main__':
    unittest.main()
