import assert from 'node:assert/strict';
import test from 'node:test';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdtempSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const game = fileURLToPath(new URL('../../', import.meta.url));

for (const [kind, file, change, expected] of [
  ['enemies', 'dew-moth', row => { row.sheet_cell = 1; }, /one enemy per sheet cell/],
  ['enemies', 'nut-imp', row => { row.speed = 128; }, /speed must fit a pair/],
  ['enemies', 'dew-moth', row => { delete row.experience; }, /invalid experience/],
  ['enemies', 'dew-moth', row => { row.experience = -1; }, /invalid experience/],
  ['enemies', 'dew-moth', row => { delete row.crowns; }, /invalid crowns/],
  ['enemies', 'dew-moth', row => { row.crowns = -1; }, /invalid crowns/],
  ['characters', 'kael', row => { row.weapon = 'missing-sword'; }, /invalid weapon reference missing-sword/],
  ['characters', 'lyra', row => { row.growth = 'mythic'; }, /unknown growth profile mythic/],
  ['equipment', 'hearthfang', row => { row.usable_by.push('missing-hero'); }, /unknown character missing-hero/],
  ['equipment', 'hearthfang', row => { row.sockets[0].gem = 'missing-gem'; }, /unknown gem missing-gem/],
  ['equipment', 'ironbound-blade', row => { row.craft_cost = { 'missing-material': 3 }; }, /unknown material missing-material/],
]) test(`Data pack refuses an unresolved reference in ${kind}/${file}.json`, () => {
  const dir = mkdtempSync(join(tmpdir(), 'dragonkin-data-'));
  try {
    cpSync(join(game, 'data'), join(dir, 'data'), { recursive: true });
    const path = join(dir, 'data', kind, `${file}.json`);
    const row = JSON.parse(readFileSync(path));
    change(row);
    writeFileSync(path, JSON.stringify(row));
    const result = spawnSync(process.env.PYTHON || 'python3', [join(game, 'tools/pack_rules.py'), join(dir, 'data'), join(dir, 'rules.inc')], { encoding: 'utf8' });
    assert.equal(result.status, 1);
    assert.match(result.stderr, expected);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
