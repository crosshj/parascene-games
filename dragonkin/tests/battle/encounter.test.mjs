import assert from 'node:assert/strict';
import test from 'node:test';
import { captureTown } from '../fixtures/battle/town.mjs';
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
  const [field, transition, ready, front, rear, hit, victory, returned] = forest([
    seed(920,'wood_steps',0), seed(920,'wood_roll',20), 'hold 925 10 down',
    'hold 1210 3 a','hold 1250 3 right',
    ...Array.from({length:50},(_,i)=>`hold ${1280+i*18} 3 a`),
  ], [915,940,1130,1220,1270,1380,2110,2510]);
  assert.equal(value(field,'party_count'),1);
  assert.equal(value(transition,'battle'),2);
  assert.equal(value(ready,'battle'),4);
  assert.ok(value(ready,'btl_hp',2)<48);
  assert.equal(value(ready,'wood_id',2),0x0201);
  assert.equal(value(front,'wood_cursor'),0);
  assert.equal(value(rear,'wood_cursor'),1);
  const sprite = (s,slot) => [0,1,2].map(i=>value(s,'btl_oam',1,slot*4+i));
  assert.deepEqual(sprite(front,0),[68,107,128]);
  assert.deepEqual(sprite(rear,8),[18,68,136]);
  assert.deepEqual(sprite(front,20),[96,98,108]);
  assert.deepEqual(sprite(rear,20),[46,59,108]);
  assert.equal(value(hit,'wood_hp'),12);
  assert.ok(value(hit,'wood_hp',1,1)<19);
  assert.equal(value(hit,'btl_gold',2),0);
  assert.equal(value(victory,'wood_hp',2),0);
  assert.equal(value(victory,'btl_mode'),7);
  assert.equal(value(returned,'battle'),0);
  assert.equal(value(returned,'festival_flags'),0);
  assert.equal(value(returned,'btl_gold',2),45);
  assert.equal(value(returned,'btl_level'),4);
  assert.equal(value(returned,'btl_exp',2),2);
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
  assert.equal(value(battle,'wood_id',2),0x0202);
  // Only the acting imp changes palette. All 16 pieces retain position and tile.
  for (let i=0; i<16; i++) {
    for (let j=0; j<3; j++) {
      assert.equal(value(swing,'btl_oam',1,4*i+j),value(battle,'btl_oam',1,4*i+j));
    }
    assert.equal(value(swing,'btl_oam',1,4*i+3),i<8 ? 0x3f : 0x3d);
  }
  assert.equal(value(survivor,'wood_hp'),0);
  assert.equal(value(survivor,'wood_hp',1,1),19);
  assert.equal(value(survivor,'wood_cursor'),1);
  assert.equal(value(survivor,'btl_oam',1,1),0xf0);
  assert.equal(value(survivor,'btl_gold',2),0);
});
