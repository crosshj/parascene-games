import { captureTown } from '../fixtures/battle/town.mjs';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { buildRom, captureRom } from '../fixtures/battle/snes-runner.mjs';
import { address, seed, text, value } from '../fixtures/battle/game-state.mjs';

function position(frame, x, y) {
  return ['player_x', 'player_y'].map((key, i) =>
    `seed ${frame} ${(address(key) + 1).toString(16)} u16 ${[x, y][i]}`);
}

function run(commands, snapshots) {
  const count = Math.max(...Object.values(snapshots)) + 10;
  return captureTown(buildRom('dragonkin'), [
    `frames ${count}`, `pause ${count}`, ...commands,
    ...Object.entries(snapshots).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], Object.keys(snapshots));
}

test('The outside of Kael’s house does not rest the party and the forest well leads to the chamber', () => {
  const house = run([
    'hold 720 1 up', 'hold 725 3 a',
  ], { house: 740 }).house;
  const townWell = run([
    ...position(750, 32, 193), 'hold 760 3 left', 'hold 770 3 a',
  ], { townWell: 820 }).townWell;
  const { well, back } = captureTown(buildRom('dragonkin'), [
    'frames 4000', 'pause 620',
    'put 15 28', 'press 30 down', 'warp 0', 'pause 200',
    'put 18 22', 'press 3 up', 'press 3 a', 'pause 80',
    'press 20 up', 'pause 80',
    'pause 2000',
    'dump 1400 wram 0 131072 well',
    'dump 1700 wram 0 131072 back',
  ], ['well', 'back']);
  const story = readFileSync(new URL('../../build/story-field.inc', import.meta.url), 'utf8');
  assert.equal(value(house, 'facing'), 1);
  assert.equal(value(house, 'rest_phase'), 0);
  assert.equal(value(house, 'town_day', 2), 1);
  assert.equal(value(townWell, 'map_id'), value(house, 'map_id'));
  assert.equal(value(well, 'map_id'), Number(story.match(/STORY_WELL_MAP (\d+)/)[1]));
  assert.equal(value(well, 'field_ui'), 0);
  assert.equal(value(back, 'map_id'), 0);
  assert.equal(value(back, 'player_x', 3) / 256, 18 * 16 + 4);
});

test('Board accepts a job, waits for deliberate delivery and pays exactly once', () => {
  const layout = JSON.parse(readFileSync(new URL('../../assets/veyrwood-town.json', import.meta.url)));
  const board = layout.stamps.find(s => s.object === 'job-board');
  const { need, ready, cancel, paid, repeat, away } = run([
    ...position(730, board.x, board.y + 17), 'hold 740 3 up', seed(740, 'btl_gold', 50, 2),
    'hold 750 3 a', 'hold 775 3 b', seed(790, 'farm_vegetables', 3),
    'hold 800 12 a', 'hold 820 3 b',
    'hold 850 3 a', 'hold 870 15 a', 'hold 900 3 a',
    'hold 930 3 a', 'hold 960 14 down',
  ], { need: 770, ready: 815, cancel: 840, paid: 890, repeat: 950, away: 980 });
  assert.equal(value(need, 'town_quest'), 1);
  assert.equal(value(need, 'field_ui'), 0);
  assert.ok(value(ready, 'sign_open'));
  assert.equal(value(cancel, 'sign_open'), 0);
  assert.equal(value(cancel, 'farm_vegetables'), 3);
  assert.equal(value(cancel, 'btl_gold', 2), 50);
  for (const state of [paid, repeat]) {
    assert.equal(value(state, 'town_quest'), 2);
    assert.equal(value(state, 'farm_vegetables'), 1);
    assert.equal(value(state, 'btl_gold', 2), 70);
  }
  assert.equal(value(away, 'sign_open'), 0);
});

test('The gate fades both ways and resets the safe travel period on each forest entry', () => {
  const { start, shifted, leaving, arriving, forest, fadingOut, fadingIn, town, again } = run([
    seed(730, 'wood_steps', 3),
    ...position(740, 240, 449), 'hold 750 13 down',
    'hold 820 5 up',
    seed(880, 'wood_steps', 1), seed(880, 'btl_gone', 1),
    ...position(890, 256, 449), 'hold 900 13 down',
  ], { start: 720, shifted: 745, leaving: 765, arriving: 773, forest: 800, fadingOut: 827, fadingIn: 835, town: 860, again: 950 });
  assert.equal(value(shifted, 'wood_steps'), 3);
  assert.equal(value(leaving, 'map_id'), value(start, 'map_id'));
  assert.equal(value(arriving, 'map_id'), 0);
  assert.equal(value(leaving, 'warp_effect'), 2);
  assert.equal(value(arriving, 'warp_effect'), 2);
  assert.equal(value(forest, 'warp_effect'), 0);
  assert.equal(value(forest, 'map_id'), 0);
  assert.ok(value(forest, 'wood_steps') > 100);
  assert.equal(value(fadingOut, 'map_id'), 0);
  assert.equal(value(fadingIn, 'map_id'), value(start, 'map_id'));
  assert.equal(value(fadingOut, 'warp_effect'), 2);
  assert.equal(value(fadingIn, 'warp_effect'), 2);
  assert.equal(value(town, 'warp_effect'), 0);
  assert.equal(value(town, 'map_id'), value(start, 'map_id'));
  assert.equal(value(again, 'map_id'), 0);
  assert.ok(value(again, 'wood_steps') > 100);
  assert.equal(value(again, 'btl_gone'), 1);
});

test('Room chest, herb cabinet, and refrigerator open and close cleanly after loading a save', () => {
  const rom = buildRom('dragonkin');
  const { 'output.srm': sram } = captureRom(rom, [
    'frames 1130', 'pause 1130',
    'hold 760 3 a', 'hold 810 3 a', 'hold 860 3 a',
    'hold 900 3 start', 'hold 930 3 up', 'hold 960 3 a', 'hold 1010 3 a', 'hold 1040 3 a', 'hold 1070 3 a',
    'save-sram',
  ], ['output.srm']);
  for (const [title, px, py, dir] of [
    ['HOUSE CHEST', 12 * 16, 7 * 16 + 1, 'down'],
    ['HERB CABINET', 3 * 16, 7 * 16 + 1, 'down'],
    ['REFRIGERATOR', 12 * 16, 5 * 16 + 1, 'up'],
  ]) {
    const s = captureRom(rom, [
      'frames 1280', 'pause 1280',
      'hold 790 3 a', 'hold 840 3 a',
      ...position(960, px, py), `hold 970 3 ${dir}`,
      'hold 990 3 a', 'dump 1050 wram 0 131072 mode',
      'hold 1090 3 a', 'dump 1140 wram 0 131072 item',
      'hold 1180 3 b', 'hold 1220 3 b', 'dump 1260 wram 0 131072 closed',
    ], ['mode', 'item', 'closed'], sram);
    assert.equal(value(s.mode, 'town_dialog'), 35);
    assert.match(text(s.mode).join(' '), new RegExp(title));
    assert.equal(value(s.item, 'town_dialog'), 36);
    assert.equal(value(s.closed, 'field_ui'), 0);
  }
});
