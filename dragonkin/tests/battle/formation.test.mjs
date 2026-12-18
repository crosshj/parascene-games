import { captureParty } from '../fixtures/battle/town.mjs';
import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import { buildRom } from '../fixtures/battle/snes-runner.mjs';
import { address, seed, value, text, party } from '../fixtures/battle/game-state.mjs';

const tap = (when, ...keys) => keys.map((key, i) => `hold ${when + i*45} 3 ${key}`);
const ids = s => [0,1,2,3].map(i => value(s,'active_ids',1,i));
const screen = s => text(s).join('\n');
function run(actions, frames, save = false, sram) {
  const end = Math.max(...Object.values(frames)) + 20;
  return captureParty(buildRom('dragonkin'), [
    `frames ${end}`, `pause ${end}`, ...actions,
    ...Object.entries(frames).map(([k, f]) => `dump ${f} wram 0 131072 ${k}`),
    ...(save ? ['save-sram'] : []),
  ], [...Object.keys(frames), ...(save ? ['output.srm'] : [])], sram);
}

const recruit = [seed(730,'festival_flags',63), seed(730,'roster_mask',31,2)];
const selectLyra = tap(750,'start','a','down','a','up','a');

test('Switch confirms the reserve and restores personal records after switching back', () => {
  const r = run([...recruit, seed(740,'btl_hp',17,2,1), seed(740,'btl_exp',12,2,1),
    ...selectLyra, ...tap(1040,'b','a','up','a','a'),
    ...tap(1300,'a','a'), seed(1430,'btl_hp',29,2,1),
    ...tap(1460,'b','up','a','a'),
  ], { before: 870, confirm: 1015, cancel: 1075, swapped: 1270, status: 1415, back: 1660 });
  assert.match(screen(r.confirm), /To reserve +Lyra/);
  assert.match(screen(r.confirm), /Joining +Bram/);
  assert.deepEqual(ids(r.cancel), [0,1,2,3]);
  assert.deepEqual(ids(r.swapped), [0,4,2,3]);
  assert.match(screen(r.swapped), /Reserve +Lyra/);
  assert.equal(value(r.swapped,'reserve_hp',2), 17);
  assert.match(screen(r.status), /Bram/);
  assert.match(screen(r.status), /Starter Weapon/i);
  assert.match(screen(r.status), /Travel Clothes/i);
  assert.deepEqual(party(r.swapped).members[1], {hp:52,mp:10,level:2,experience:0,maxHp:52,maxMp:10,attack:12,weapon:8,armor:11});
  assert.deepEqual(ids(r.back), [0,1,2,3]);
  assert.deepEqual(party(r.back), party(r.before));
  assert.equal(value(r.back,'reserve_hp',2),29);
});

test('Switch stays unavailable before recruitment and on Kael, and protects the last living ally', () => {
  const r = run([...selectLyra, ...tap(1060,'b','up','a','up','a'),
    seed(1090,'roster_mask',31,2),
    ...[0,2,3].map(i => seed(1250,'btl_hp',0,2,i)), seed(1250,'reserve_hp',0,2),
    ...tap(1330,'b','down','a','up','a','a'),
  ], { locked:1020, leader:1300, blocked:1610 });
  assert.equal(value(r.locked,'field_ui'),6);
  assert.equal(value(r.leader,'field_ui'),6);
  assert.match(screen(r.blocked), /Keep one hero standing/);
  assert.deepEqual(ids(r.blocked),[0,1,2,3]);
});

const position = (when,x,y) => ['player_x','player_y'].map((key,i) =>
  `seed ${when} ${(address(key)+1).toString(16)} u16 ${[x,y][i]}`);

test('Continue restores forest coordinates and facing after a restart', () => {
  const r = run([...position(730,240,449), 'hold 750 13 down',
    ...tap(880,'start','up','a','a','a','a'),
  ], { saved:1190 }, true);
  assert.equal(value(r.saved,'diary_notice'),2);
  const s = run(tap(790,'a','a'), { loaded:960 }, false, r['output.srm']);
  assert.equal(value(r.saved, 'map_id'), 0);
  for (const [field, bytes] of [['map_id',1], ['player_x',3], ['player_y',3], ['facing',1]]) {
    assert.equal(value(s.loaded, field, bytes), value(r.saved, field, bytes), field);
  }
});

test('A switched party wins a real fight, saves, resumes, and rotates the reserve into another slot', () => {
  const r = run([...recruit, seed(740,'btl_hp',19,2,1), seed(740,'btl_exp',7,2,1),
    ...selectLyra, ...tap(1030,'a','b','b'),
    ...position(1250,240,449),'hold 1270 13 down',
    seed(1370,'peon_wx',112,2), seed(1370,'peon_wy',256,2),
    ...Array.from({length:30}, (_,i) => `hold ${1570+18*i} 3 a`),
    'hold 3120 5 up',
    ...tap(3250,'start','up','a','a','a','a'),
  ], { switched:1070, forest:1360, battle:1550, won:3000, saved:3660 }, true);
  assert.deepEqual(ids(r.switched), [0,4,2,3]);
  assert.equal(value(r.forest,'map_id'),0);
  assert.equal(value(r.battle,'battle'),4);
  const row = address('btl_right') - 0x7e0000 + 18;
  assert.match(r.battle.toString('ascii',row,row+12), /Bram/);
  assert.equal(value(r.won,'btl_outcome'),1);
  assert.equal(value(r.won,'reserve_exp',2),7);
  assert.equal(value(r.won,'reserve_hp',2),19);
  assert.equal(value(r.won,'btl_level',1,1),3);
  assert.equal(value(r.won,'btl_exp',2,1),12);
  assert.equal(value(r.saved,'diary_notice'),2);
  const s = run([...tap(790,'a','a'), ...tap(1000,'start','a','down','down','a','up','a','a')],
    { loaded:960, moved:1370 }, false, r['output.srm']);
  assert.deepEqual(ids(s.loaded),[0,4,2,3]);
  assert.deepEqual(party(s.loaded),party(r.won));
  assert.equal(value(s.loaded,'reserve_id'),1);
  assert.deepEqual(ids(s.moved),[0,4,1,3]);
  assert.equal(value(s.moved,'reserve_id'),2);
  assert.equal(value(s.moved,'btl_hp',2,2),19);
  assert.equal(value(s.moved,'btl_exp',2,2),7);
});

test('Hammer Blow replaces Cross Cut and Kael loses Dawnbreakers while Lyra is in reserve', () => {
  const r = run([...recruit, ...selectLyra, ...tap(1030,'a','b','b'),
    ...position(1250,240,449), 'hold 1270 13 down',
    seed(1360,'btl_meet',1), seed(1370,'peon_wx',112,2), seed(1370,'peon_wy',241,2),
    ...tap(1560,'down','down','a','b','right','down','down','a','a','a'),
  ], { kael:1680, bram:1900, hit:2030 });
  assert.equal(value(r.kael,'btl_actor'),0);
  assert.equal(value(r.kael,'btl_n'),2);
  assert.equal(value(r.bram,'btl_actor'),1);
  assert.equal(value(r.bram,'btl_n'),2);
  const right = address('btl_right') - 0x7e0000;
  assert.match(r.bram.toString('ascii',right,right+18), /Hammer Blow/);
  assert.ok(value(r.hit,'btl_enemy',2)<58);
});

test('Dawnbreakers finds Lyra in a different slot and charges only its two partners', () => {
  const r = run([...recruit, ...selectLyra, ...tap(1030,'a','down','a','up','a','a','b','b'),
    ...position(1470,240,449), 'hold 1490 13 down',
    seed(1580,'btl_meet',1), seed(1590,'peon_wx',112,2), seed(1590,'peon_wy',256,2),
    ...tap(1780,'down','down','a','up','a','a'),
  ], { menu:1900, hit:2150 });
  assert.deepEqual(ids(r.menu),[0,4,1,3]);
  assert.equal(value(r.menu,'btl_n'),3);
  assert.deepEqual(party(r.hit).members.map(m=>m.mp),[14,10,8,30]);
});

test('Enemy target marker tracks the Briarwolf instead of wrapping into PartyFormations', () => {
  const inc = readFileSync(new URL('../../build/window.inc', import.meta.url), 'utf8');
  const def = name => Number(inc.match(new RegExp(`\\.define ${name}\\s+(\\d+)`))[1]);
  const r = run([
    ...position(730,240,449), 'hold 750 13 down',
    seed(845,'peon_wx',112,2), seed(845,'peon_wy',241,2),
    'hold 1040 3 a',
  ], { root: 1030, target: 1055 });
  const oam = address('btl_oam') - 0x7e0000;
  assert.equal(value(r.target, 'btl_mode'), 1);
  assert.deepEqual([...r.target.subarray(oam + 80, oam + 82)], [
    def('FORMATION_X') + def('ENEMY0_MARK_DX'),
    def('FORMATION_Y') + def('ENEMY0_MARK_DY'),
  ]);
  const wolfY = r.root[oam + 1];
  assert.equal(wolfY, def('FORMATION_Y'));
  assert.equal(wolfY + 48, 126);
});
