import assert from 'node:assert/strict';
import test from 'node:test';
import { buildRom, captureRom } from '../fixtures/battle/snes-runner.mjs';
import { address, value } from '../fixtures/battle/game-state.mjs';

function walk(commands, frames) {
  const count = Math.max(...Object.values(frames)) + 10;
  return captureRom(buildRom('dragonkin'), [
    `frames ${count}`, `pause ${count}`, 'hold 750 4 up', ...commands,
    ...Object.entries(frames).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], Object.keys(frames));
}

test('Kael faces the camera at startup and stands centered on both sides of his door', () => {
  const { start, inside, back } = walk(['hold 830 5 down'], { start: 730, inside: 815, back: 930 });
  const pose = state => [value(state, 'player_x', 3) / 256, value(state, 'player_y', 3) / 256, value(state, 'facing')];
  assert.deepEqual(pose(start), [48, 49, 0]);
  assert.deepEqual(pose(inside), [128, 170, 1]);
  assert.equal(value(back, 'map_id'), value(start, 'map_id'));
  assert.deepEqual(pose(back), pose(start));
});

test('Loading a diary save turns Kael toward the camera', () => {
  const { saved, loaded } = walk([
    // Stand facing the diary and operate the save and load menus.
    `seed 820 ${(address('player_x') + 1).toString(16)} u16 64`,
    `seed 820 ${(address('player_y') + 1).toString(16)} u16 81`,
    'hold 840 3 a',
    ...['a', 'a', 'up', 'a', 'down', 'a', 'a', 'up', 'a'].map((button, i) =>
      `hold ${900 + i * 40} 3 ${button}`),
  ], { saved: 1045, loaded: 1260 });
  assert.equal(value(saved, 'diary_notice'), 2);
  assert.equal(value(saved, 'facing'), 1);
  assert.equal(value(loaded, 'diary_notice'), 3);
  assert.equal(value(loaded, 'facing'), 0);
});
