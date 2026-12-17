import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { buildRom, captureRom } from '../fixtures/battle/snes-runner.mjs';
import { address, seed, text, value } from '../fixtures/battle/game-state.mjs';

const { festival } = JSON.parse(readFileSync(new URL('../../assets/veyrwood-town.json', import.meta.url)));
function visit(frame, name) {
  const [x, y] = festival[name];
  return [
    `seed ${frame} ${(address('player_x') + 1).toString(16)} u16 ${x * 16}`,
    `seed ${frame} ${(address('player_y') + 1).toString(16)} u16 ${y * 16 + 17}`,
    `hold ${frame + 10} 3 up`, `hold ${frame + 20} 3 a`,
  ];
}
function run(commands, frames, sram) {
  const end = Math.max(...Object.values(frames)) + 10;
  return captureRom(buildRom('dragonkin'), [
    `frames ${end}`, `pause ${end}`, ...commands,
    ...Object.entries(frames).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], Object.keys(frames), sram);
}
const flags = s => value(s, 'festival_flags');
const screen = s => text(s).join('\n');

test('Bram accepts, tracks unique parts, waits for victory and pays once', () => {
  const r = run([
    ...visit(730, 'wick'), 'hold 780 3 b',
    ...visit(810, 'bram'), 'hold 880 3 b',
    'hold 960 3 a', 'hold 1010 3 a', 'hold 1060 3 b',
    ...visit(1120, 'wick'), 'hold 1170 3 b',
    'hold 1220 3 a', 'hold 1250 3 b',
    ...visit(1280, 'bram'), 'hold 1350 3 b',
    ...visit(1410, 'glass'), 'hold 1460 3 b',
    ...visit(1490, 'frame'), 'hold 1540 3 b',
    'hold 1590 3 a', 'hold 1630 3 a', 'hold 1780 3 l+r',
    // Escape, dismiss the result and retry from the same field position.
    'hold 2090 3 a', 'hold 2210 3 a', 'hold 2260 3 a',
    ...Array.from({ length: 27 }, (_, i) => `hold ${2410 + 18*i} 3 a`),
    'hold 3650 3 b',
    seed(3730, 'btl_gold', 50, 2), seed(3730, 'btl_pot', 4),
    ...visit(3730, 'bram'), 'hold 3800 3 a', 'hold 3850 3 b',
    'hold 3930 3 a', 'hold 3980 3 a',
  ], { locked: 770, offered: 865, declined: 920, active: 1040, wick: 1240, progress: 1340,
    guarded: 1530, escaped: 2190, ready: 3590, paid: 3830, again: 4030 });
  assert.equal(flags(r.locked), 0);
  assert.match(screen(r.offered), /LANTERN PARTS/);
  assert.equal(flags(r.declined), 0);
  assert.equal(flags(r.active), 8);
  assert.equal(flags(r.wick), 9);
  assert.match(screen(r.progress), /STILL MISSING/);
  assert.doesNotMatch(screen(r.progress), /WICK/);
  assert.equal(flags(r.guarded), 11);
  assert.equal(value(r.escaped, 'btl_outcome'), 3);
  assert.equal(value(r.escaped, 'battle'), 0);
  assert.equal(flags(r.escaped), 11);
  assert.equal(value(r.ready, 'btl_outcome'), 1);
  assert.equal(value(r.ready, 'battle'), 0);
  assert.ok(value(r.ready, 'sign_open'));
  assert.equal(flags(r.ready), 47);
  for (const state of [r.paid, r.again]) {
    assert.equal(flags(state), 63);
    assert.equal(value(state, 'btl_gold', 2), 140);
    assert.equal(value(state, 'btl_pot'), 6);
  }
});

test('Journal shows only missing parts, and full pockets preserve the reward', () => {
  const r = run([
    seed(730, 'festival_flags', 9), 'hold 740 3 start', 'hold 770 3 down', 'hold 800 3 down',
    'hold 830 3 down', 'hold 860 3 a', 'hold 920 3 b',
    seed(990, 'festival_flags', 47), seed(990, 'btl_pot', 254), seed(990, 'btl_gold', 125, 2),
    ...visit(990, 'bram'), 'hold 1060 3 a',
  ], { journal: 905, full: 1100 });
  assert.match(screen(r.journal), /GLASS EAST/);
  assert.doesNotMatch(screen(r.journal), /WICK/);
  assert.match(screen(r.full), /MAKE ROOM/);
  assert.equal(flags(r.full), 47);
  assert.equal(value(r.full, 'btl_gold', 2), 125);
});

for (const progress of [9, 63]) {
  test(`Title Continue restores festival flags ${progress} from a real diary write`, () => {
    const sram = captureRom(buildRom('dragonkin'), [
      'frames 1100', 'pause 1100', 'save-sram',
      'hold 750 4 up', seed(820, 'festival_flags', progress),
      `seed 820 ${(address('player_x') + 1).toString(16)} u16 64`,
      `seed 820 ${(address('player_y') + 1).toString(16)} u16 81`,
      'hold 840 3 a', 'hold 900 3 a', 'hold 940 3 a', 'hold 980 3 up', 'hold 1020 3 a',
    ], 'output.srm');
    assert.equal(sram.length, 8192);
    if (progress === 63) {
      const clean = captureRom(buildRom('dragonkin'), [
        'frames 910', 'pause 910', 'hold 790 3 up', 'hold 830 3 a',
        'dump 900 wram 0 131072 fresh', 'save-sram',
      ], ['fresh', 'output.srm'], sram);
      assert.equal(value(clean.fresh, 'field_ui'), 0);
      assert.equal(flags(clean.fresh), 0);
      assert.deepEqual(clean['output.srm'], sram);
      const corrupt = Buffer.from(sram);
      corrupt[6] ^= 1; // Invalidate the payload while preserving the signature.
      const { rejected } = run([], { rejected: 780 }, corrupt);
      assert.equal(value(rejected, 'field_ui'), 0);
      assert.equal(flags(rejected), 0);
    }
    const r = run([
      'hold 790 3 a', 'hold 840 3 up', 'hold 890 3 a', ...visit(980, 'bram'),
    ], { title: 770, loaded: 960, bram: 1050 }, sram);
    assert.match(screen(r.title), /CONTINUE/);
    assert.equal(flags(r.title), 0);
    assert.equal(flags(r.loaded), progress);
    assert.equal(value(r.loaded, 'field_ui'), 0);
    assert.match(screen(r.bram), progress === 9 ? /STILL MISSING/ : /LANTERNS GLOW/);
  });
}
