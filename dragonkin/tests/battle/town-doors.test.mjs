import { captureTown } from '../fixtures/battle/town.mjs';
import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import { buildRom } from '../fixtures/battle/snes-runner.mjs';
import { address, value } from '../fixtures/battle/game-state.mjs';

function walk(commands, frames) {
  const count = Math.max(...Object.values(frames)) + 10;
  return captureTown(buildRom('dragonkin'), [
    `frames ${count}`, `pause ${count}`, 'hold 750 4 up', ...commands,
    ...Object.entries(frames).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], Object.keys(frames));
}

test('Kael faces the camera outside and stands centered on both sides of his door', () => {
  const { start, inside, back } = walk(['hold 830 5 down'], { start: 730, inside: 815, back: 930 });
  const pose = state => [value(state, 'player_x', 3) / 256, value(state, 'player_y', 3) / 256, value(state, 'facing')];
  assert.deepEqual(pose(start), [48, 49, 0]);
  assert.deepEqual(pose(inside), [128, 170, 1]);
  assert.equal(value(back, 'map_id'), value(start, 'map_id'));
  assert.deepEqual(pose(back), pose(start));
});

test('Save opens from the Start menu, not the bedside desk, and loading restores Kael’s facing', () => {
  const { desk, saved, opening, widening, loaded } = walk([
    // Interacting with the desk inside Kael's house must not open the save menu.
    `seed 820 ${(address('player_x') + 1).toString(16)} u16 64`,
    `seed 820 ${(address('player_y') + 1).toString(16)} u16 81`,
    'hold 830 3 up', 'hold 850 3 a',
    ...['start', 'up', 'a', 'a', 'a', 'a', 'down', 'a', 'a', 'a'].map((button, i) =>
      `hold ${900 + i * 40} 3 ${button}`),
  ], { desk: 880, saved: 1125, opening: 1274, widening: 1280, loaded: 1300 });
  assert.equal(value(desk, 'field_ui'), 0);
  assert.equal(value(saved, 'diary_notice'), 2);
  assert.equal(value(saved, 'facing'), 1);
  // The black margins shrink on both axes before control returns.
  for (const offset of [0, 4]) {
    assert.ok(value(opening, 'load_window', 1, offset) > value(widening, 'load_window', 1, offset));
    assert.ok(value(widening, 'load_window', 1, offset) > 0);
  }
  assert.equal(value(loaded, 'field_ui'), 0);
  assert.equal(value(loaded, 'diary_notice'), 3);
  assert.equal(value(loaded, 'facing'), value(saved, 'facing'));
});

test('Half-tile edges block walking into Kael’s house and the red-roofed building, and the red roof is not an inn', () => {
  const layout = JSON.parse(readFileSync(new URL('../../assets/veyrwood-town.json', import.meta.url), 'utf8'));
  const red = layout.stamps.find(s => s.object === 'ff1-inn-red');
  assert.equal(red.sign, undefined);
  const put = (f, x, y) => [
    `seed ${f} ${(address('player_x') + 1).toString(16)} u16 ${x}`,
    `seed ${f} ${(address('player_y') + 1).toString(16)} u16 ${y}`,
  ];
  const r = captureTown(buildRom('dragonkin'), [
    'frames 920', 'pause 920',
    ...put(730, 32, 58), 'hold 740 30 up',
    ...put(790, 176, 40), 'hold 800 30 right',
    ...put(850, 320, 40), 'hold 860 30 left',
    'dump 780 wram 0 256 kael',
    'dump 840 wram 0 256 left',
    'dump 900 wram 0 256 right',
  ], ['kael', 'left', 'right']);
  assert.equal(r.kael.readUInt16LE(0x14), 45);
  assert.equal(r.left.readUInt16LE(0x11), 188);
  assert.equal(r.right.readUInt16LE(0x11), 308);
});

test('Red-roofed building door triggers when centered and lands centered on exit', () => {
  const put = (f, x, y) => [
    `seed ${f} ${(address('player_x') + 1).toString(16)} u16 ${x}`,
    `seed ${f} ${(address('player_y') + 1).toString(16)} u16 ${y}`,
  ];
  const r = captureTown(buildRom('dragonkin'), [
    'frames 1020', 'pause 1020',
    ...put(730, 264, 65), 'hold 740 12 up',
    ...put(780, 248, 65), 'hold 790 12 up',
    'hold 870 10 down',
    'dump 770 wram 0 256 missed',
    'dump 850 wram 0 256 inside',
    'dump 960 wram 0 256 exited',
  ], ['missed', 'inside', 'exited']);
  assert.equal(value(r.missed, 'map_id'), 16);
  assert.notEqual(value(r.inside, 'map_id'), 16);
  assert.equal(value(r.exited, 'map_id'), 16);
  assert.deepEqual([value(r.exited, 'player_x', 3) / 256, value(r.exited, 'player_y', 3) / 256, value(r.exited, 'facing')], [248, 65, 0]);
});
