import { captureTown } from '../fixtures/battle/town.mjs';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { buildRom } from '../fixtures/battle/snes-runner.mjs';
import { address, value, text } from '../fixtures/battle/game-state.mjs';

test('Veyrwood garden opens only through the arch and returns to the path', () => {
  const rom = buildRom('dragonkin');
  const story = readFileSync(new URL('../../build/story-field.inc', import.meta.url), 'utf8');
  const farm = Number(story.match(/TOWN_FARM_MAP (\d+)/)[1]);
  const town = Number(story.match(/STORY_OPEN_MAP (\d+)/)[1]);
  const layout = JSON.parse(readFileSync(new URL('../../assets/veyrwood-town.json', import.meta.url)));
  const garden = layout.stamps.find(s => s.object === 'garden');
  const x = garden.x + 32 - 8, y = garden.y + 64 + 1;
  const place = (frame, px, py) => ['player_x', 'player_y'].map((key, i) =>
    `seed ${frame} ${(address(key) + 1).toString(16)} u16 ${[px, py][i]}`);
  const snapshots = { west: 770, across: 820, tap: 865, inside: 930, north: 1230, back: 1590, released: 1650 };
  const states = captureTown(rom, [
    'frames 1670', 'pause 1670',
    ...place(740, 20, 49), 'hold 750 16 left',
    ...place(785, x - 12, y), 'hold 790 20 right',
    ...place(830, x, y - 6), 'hold 850 2 up', 'hold 875 2 up', 'hold 940 285 up', 'hold 1250 360 down', 'hold 1620 3 down',
    ...Object.entries(snapshots).map(([name, frame]) => `dump ${frame} wram 0 8192 ${name}`),
  ], Object.keys(snapshots));
  assert.equal(value(states.west, 'map_id'), town);
  assert.ok(value(states.west, 'player_x', 3) / 256 >= 12);
  assert.equal(value(states.across, 'map_id'), town);
  assert.ok(value(states.across, 'player_x', 3) / 256 > x);
  assert.equal(value(states.tap, 'map_id'), town);
  assert.ok(value(states.tap, 'player_y', 3) / 256 < y - 6);
  assert.equal(value(states.inside, 'map_id'), farm);
  const { width, height } = JSON.parse(readFileSync(new URL('../../assets/veyrwood-farm.json', import.meta.url)));
  assert.equal(value(states.inside, 'player_x', 3) / 256, Math.floor(width / 2) * 16);
  assert.equal(value(states.inside, 'player_y', 3) / 256, (height - 2) * 16 + 1);
  assert.equal(value(states.inside, 'camera_y', 2), height * 16 - 224);
  assert.equal(value(states.north, 'camera_y', 2), 0);
  assert.equal(value(states.north, 'map_id'), farm);
  assert.equal(value(states.back, 'map_id'), town);
  assert.equal(value(states.back, 'player_x', 3) / 256, x);
  assert.equal(value(states.back, 'player_y', 3) / 256 + 13, garden.y + 64 + 8);
  assert.ok(value(states.released, 'player_y', 3) > value(states.back, 'player_y', 3));
  assert.equal(value(states.back, 'facing'), 0);
});

test('Walk below the tree by Kael’s house and use the shipping bin above the town square', () => {
  const rom = buildRom('dragonkin');
  const layout = JSON.parse(readFileSync(new URL('../../assets/veyrwood-town.json', import.meta.url)));
  const bin = layout.stamps.find(s => s.object === 'shipping-bin');
  const snapshots = { start: 740, bend: 770, grass: 805, wall: 870, belowTree: 945, dialog: 1050 };
  const states = captureTown(rom, [
    'frames 1070', 'pause 1070',
    'hold 750 13 down', 'hold 775 26 left',
    'hold 810 13 up', 'hold 830 32 left',
    'hold 875 33 down', 'hold 920 17 right',
    `seed 950 ${(address('player_x') + 1).toString(16)} u16 ${bin.x}`,
    `seed 950 ${(address('player_y') + 1).toString(16)} u16 ${bin.y + 17}`,
    'hold 960 6 up', 'hold 975 3 a',
    ...Object.entries(snapshots).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], Object.keys(snapshots));
  const feet = state => ['player_x', 'player_y'].map((key, i) =>
    Math.floor((value(state, key, 3) / 256 + [7, 13][i]) / 16));
  assert.deepEqual(feet(states.bend), [3, 4]);
  assert.deepEqual(feet(states.grass), [1, 4]);
  assert.deepEqual(feet(states.wall), [1, 3]);
  assert.equal(value(states.wall, 'map_id'), value(states.start, 'map_id'));
  assert.ok(value(states.wall, 'player_x', 3) / 256 >= 12);
  assert.deepEqual(feet(states.belowTree), [2, 6]);
  assert.match(text(states.dialog).join(' '), /SHIPPING BIN/);
  assert.equal(value(states.dialog, 'ui_row'), 0);
});

test('Planting in the garden defaults to YES and plants on A without moving the cursor', () => {
  const rom = buildRom('dragonkin');
  const layout = JSON.parse(readFileSync(new URL('../../assets/veyrwood-town.json', import.meta.url)));
  const garden = layout.stamps.find(s => s.object === 'garden');
  const gx = garden.x + 32 - 8, gy = garden.y + 64 + 1;
  const place = (frame, px, py) => ['player_x', 'player_y'].map((key, i) =>
    `seed ${frame} ${(address(key) + 1).toString(16)} u16 ${[px, py][i]}`);
  const s = captureTown(rom, [
    'frames 1120', 'pause 1120',
    ...place(740, gx, gy - 6), 'hold 750 12 up',
    ...place(900, 11 * 16, 21 * 16 + 1), 'hold 910 3 up', 'hold 930 3 a', 'hold 990 3 a',
    'dump 965 wram 0 131072 prompt',
    'dump 1050 wram 0 131072 planted',
  ], ['prompt', 'planted']);
  assert.equal(value(s.prompt, 'ui_row'), 0);
  assert.equal(value(s.planted, 'farm_plots') & 3, 1);
});
