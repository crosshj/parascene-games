import assert from 'node:assert/strict';
import test from 'node:test';
import { captureTown } from '../fixtures/battle/town.mjs';
import { walkToSign } from '../fixtures/battle/forest.mjs';
import { buildRom } from '../fixtures/battle/snes-runner.mjs';
import { address, seed, value } from '../fixtures/battle/game-state.mjs';

const gate = ['player_x','player_y'].map((name, i) =>
  `seed 730 ${(address(name)+1).toString(16)} u16 ${[240,449][i]}`);
function forest(actions, frames) {
  const end = frames.at(-1)+5;
  const files = frames.map(f => f+'.bin');
  const r = captureTown(buildRom('dragonkin'), [
    `frames ${end}`, `pause ${end}`, ...gate, 'hold 750 13 down', ...actions,
    ...frames.map(f => `dump ${f} wram 0 131072 ${f}.bin`),
  ], files);
  return files.map(file => r[file]);
}

function field(actions, dumps) {
  return captureTown(buildRom('dragonkin'), [
    'frames 20000',
    ...walkToSign(),
    ...actions,
    ...dumps.map(name => `dump until+90 wram 0 131072 ${name}`),
  ], dumps);
}

test('Forest travel counts movement only and leaves the field free of enemy sprites', () => {
  const [arrived, idle, moved, menu, closed] = forest([
    'hold 925 12 down','hold 960 3 start','hold 1010 3 b',
  ], [845,920,955,995,1040]);
  assert.equal(value(arrived,'map_id'),0);
  assert.equal(value(idle,'field_oam',1,5),0xf0);
  assert.equal(value(arrived,'wood_steps'),value(idle,'wood_steps'));
  assert.ok(value(moved,'wood_steps') < value(idle,'wood_steps'));
  assert.equal(value(menu,'field_ui'),1);
  assert.equal(value(closed,'field_ui'),0);
  assert.equal(value(moved,'wood_steps'),value(closed,'wood_steps'));
});

test('Solo Kael can target the rear rank, finish both foes and receive one reward', () => {
  // Seed only the travel clock and entropy. All targeting and attacks use the pad.
  const [fieldState, transition, ready, front, rear, hit, victory, returned] = forest([
    seed(920,'wood_steps',0), seed(920,'wood_roll',60), 'hold 925 10 down',
    'hold 1210 3 a','hold 1250 3 right',
    ...Array.from({length:50},(_,i)=>`hold ${1280+i*18} 3 a`),
  ], [915,940,1130,1220,1270,1380,2110,2510]);
  assert.equal(value(fieldState,'party_count'),1);
  assert.equal(value(transition,'battle'),2);
  assert.equal(value(ready,'battle'),4);
  assert.ok(value(ready,'btl_hp',2)<48);
  assert.equal(value(ready,'wood_id',2),0x0102);
  assert.equal(value(ready,'wood_hp'),19);
  assert.equal(value(ready,'wood_hp',1,1),12);
  assert.equal(value(front,'wood_cursor'),0);
  assert.equal(value(rear,'wood_cursor'),1);
  const mark = s => [0,1,2].map(i=>value(s,'btl_oam',1,80+i));
  assert.deepEqual(mark(front),[44,72,108]);
  assert.deepEqual(mark(rear),[104,104,108]);
  assert.equal(value(hit,'wood_hp'),19);
  assert.equal(value(hit,'wood_hp',1,1),0);
  assert.equal(value(hit,'btl_gold',2),0);
  assert.equal(value(victory,'wood_hp',2),0);
  assert.equal(value(victory,'btl_mode'),7);
  assert.equal(value(returned,'battle'),0);
  assert.equal(value(returned,'festival_flags'),0);
  assert.equal(value(returned,'btl_gold',2),22);
  assert.equal(value(returned,'btl_level'),3);
  assert.equal(value(returned,'btl_exp',2),16);
  assert.ok(value(returned,'wood_steps')>100);
});

test('Walking from the gate rolls a wild formation without seeding combat or travel', () => {
  const [walk, battle, swing, survivor] = forest([
    ...Array.from({length:6},(_,i)=>[
      `hold ${920+i*44} 22 down`, `hold ${942+i*44} 22 up`,
    ]).flat(),
    ...Array.from({length:36},(_,i)=>`hold ${1320+i*18} 3 a`),
  ], [1060,1220,1270,2110]);
  assert.equal(value(walk,'battle'),0);
  assert.equal(value(battle,'battle'),4);
  assert.equal(value(battle,'wood_encounter'),20);
  assert.equal(value(battle,'wood_count'),4);
  assert.deepEqual([0,1,2,3].map(i=>value(battle,'wood_id',1,i)), [2,2,1,1]);
  assert.equal(value(survivor,'wood_hp'),0);
  assert.equal(value(survivor,'wood_hp',1,1),19);
  assert.equal(value(survivor,'wood_cursor'),1);
  assert.equal(value(survivor,'btl_gold',2),0);
});

test('Briarwild walking starts a regional formation on a regional background', () => {
  const r = field([
    'put 15 28', 'press 30 down', 'warp 2', 'pause 200',
    'put 13 8',
    ...Array.from({length:40}, (_, i) => `press 18 ${i % 2 ? 'up' : 'down'}`),
    'until 7e0120 u8 4',
  ], ['fight.bin']);
  const fight = r['fight.bin'];
  assert.equal(value(fight,'map_id'),2);
  assert.equal(value(fight,'battle'),4);
  assert.ok(value(fight,'battle_bg') >= 4 && value(fight,'battle_bg') <= 6);
  assert.ok(value(fight,'wood_encounter') >= 26 && value(fight,'wood_encounter') <= 33);
  assert.ok(value(fight,'wood_count') >= 1);
});

test('Ashen Coast walking starts a coast formation on a coast background', () => {
  const r = field([
    'put 15 28', 'press 30 down', 'warp 2', 'pause 200',
    'put 15 28', 'press 30 down', 'warp 3', 'pause 200',
    'put 14 5',
    ...Array.from({length:40}, (_, i) => `press 18 ${i % 2 ? 'up' : 'down'}`),
    'until 7e0120 u8 4',
  ], ['fight.bin']);
  const fight = r['fight.bin'];
  assert.equal(value(fight,'map_id'),3);
  assert.equal(value(fight,'battle'),4);
  assert.ok(value(fight,'battle_bg') >= 1 && value(fight,'battle_bg') <= 3);
  assert.ok(value(fight,'wood_encounter') >= 39 && value(fight,'wood_encounter') <= 46);
});

test('Hunter Rest stays safe while walking', () => {
  const r = captureTown(buildRom('dragonkin'), [
    'frames 8000',
    ...walkToSign(),
    'put 15 28', 'press 30 down', 'warp 2', 'pause 200',
    'until 7e0042 u8 2',
    'put 20 14',
    ...Array.from({length:16}, (_, i) => `press 16 ${i % 2 ? 'left' : 'right'}`),
    'dump until+500 wram 0 131072 rest.bin',
  ], ['rest.bin']);
  assert.equal(value(r['rest.bin'],'map_id'),2);
  assert.equal(value(r['rest.bin'],'battle'),0);
});

test('A on the Watchtower Warden tile starts that boss fight', () => {
  const r = field([
    'put 28 2', 'press 30 up', 'warp 1', 'pause 200',
    'put 8 6', 'pause 20', 'press 4 a',
    'until 7e0120 u8 4',
  ], ['fight.bin']);
  const fight = r['fight.bin'];
  assert.equal(value(fight,'map_id'),1);
  assert.equal(value(fight,'battle'),4);
  assert.equal(value(fight,'wood_encounter'),63);
  assert.equal(value(fight,'wood_id'),15);
  assert.ok(value(fight,'battle_bg') >= 7 && value(fight,'battle_bg') <= 9);
});
