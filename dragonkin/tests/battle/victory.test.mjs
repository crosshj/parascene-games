import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import { playGame } from '../fixtures/battle/play-game.mjs';
import { address, party, value, seed } from '../fixtures/battle/game-state.mjs';

// Use the fixed lantern guard so victory timing is independent of wild rolls.
const guard = () => [seed(550, 'festival_flags', 8),
  'pause 120', 'put 17 28', 'press 2 up', 'pause 20', 'press 3 a', 'pause 35',
  'press 3 a', 'pause 165'];
const fight = () => [...guard(), ...Array.from({ length: 35 }, () => ['press 3 a', 'pause 15']).flat(), 'pause 1500'];
const banner = state => {
  const offset = address('btl_scratch') - 0x7e0000;
  return state.subarray(offset, offset + 30).toString('ascii').trim();
};

const arrow = (state, index) => {
  const start = address('btl_oam') - 0x7e0000 + 80 + index * 4;
  return [...state.subarray(start, start + 4)];
};
const row = (state, index) => {
  const start = address('btl_right') - 0x7e0000 + index * 17;
  return state.subarray(start, start + 17);
};
const gauge = (state, index) => [...row(state, index).subarray(12, 17)];

test('All four XP meters fill together, then each profile keeps its own remainder', () => {
  const r = playGame({
    actions: fight(), until: ['btl_mode', 7],
    holds: [15, 110, 180, 246].map(frame => `hold until+${frame} 3 a`),
    snapshots: { exp: 10, charging: 100, lyra: 150, risen: 180, kael: 240, crowns: 300, field: 700 },
  });
  assert.equal(value(r.field, 'festival_flags'), 44, 'guard victory awards the frame');
  assert.equal(banner(r.exp), 'Earned 32 EXP!');
  assert.equal(row(r.exp, 2).toString('ascii', 1, 10), 'Theron Lv');
  const charging = [0, 1, 2, 3].map(index => value(r.charging, 'victory_exp', 2, index));
  assert.deepEqual(charging, Array(4).fill(charging[0]));
  assert.ok(charging[0] > 0 && charging[0] < 24, `still below the fastest threshold: ${charging[0]}`);
  assert.equal(value(r.lyra, 'victory_pending'), 0b0010);
  // The arrow shares OBJ palette 5 with every recruit. Its two colors
  // must survive changes to the party sprite quantization.
  const palette = readFileSync(new URL('../../build/party.pal', import.meta.url));
  assert.equal(palette.readUInt16LE(2 * 2), 0x0000, 'black arrow outline');
  assert.equal(palette.readUInt16LE(3 * 2), 0x2abe, 'orange arrow fill');
  assert.deepEqual(arrow(r.lyra, 1).slice(2), [0x6d, 0x3b]);
  assert.ok(arrow(r.risen, 1)[1] < arrow(r.lyra, 1)[1]);
  assert.equal(row(r.lyra, 1).toString('ascii', 0, 12), '>Lyra   Lv 4');
  assert.deepEqual(gauge(r.lyra, 1), [24, 25, 25, 25, 26]);
  for (const index of [0, 2, 3]) {
    assert.equal(arrow(r.lyra, index)[1], 0xf0);
    assert.equal(row(r.lyra, index)[0], ' '.charCodeAt(0));
    assert.equal(row(r.lyra, index).toString('ascii', 7, 12), ' Lv 3');
  }
  assert.equal(new Set([0, 2, 3].map(index => gauge(r.lyra, index).join())).size, 3);
  assert.equal(value(r.kael, 'victory_pending'), 0b0001);
  assert.deepEqual(arrow(r.kael, 0).slice(2), [0x6d, 0x3b]);
  assert.equal(row(r.kael, 0).toString('ascii', 0, 12), '>Kael   Lv 4');
  assert.deepEqual(gauge(r.kael, 0), [24, 25, 25, 25, 26]);
  for (const index of [1, 2, 3]) assert.equal(arrow(r.kael, index)[1], 0xf0);
  assert.equal(banner(r.crowns), 'Earned 45 crowns!');
  assert.deepEqual([0, 1, 2, 3].map(index => value(r.crowns, 'victory_level', 1, index)), [4, 4, 3, 3]);
  assert.deepEqual([0, 1, 2, 3].map(index => value(r.crowns, 'victory_exp', 2, index)), [2, 8, 32, 32]);
  assert.equal(new Set([0, 1, 2, 3].map(index => gauge(r.crowns, index).join())).size, 4);
  assert.equal(value(r.field, 'battle'), 0);
  assert.equal(party(r.field).crowns, 45);
  assert.deepEqual(party(r.field), party(r.exp));
  assert.deepEqual(party(r.field).members.map(member => [member.level, member.experience]), [
    [4, 2], [4, 8], [3, 32], [3, 32],
  ]);
});

test('Only the profiles that cross their threshold finish at the next level', () => {
  const r = playGame({
    actions: fight(), until: ['btl_mode', 7],
    snapshots: { field: 700 },
  });
  const [kael, lyra, theron, mira] = party(r.field).members;
  assert.deepEqual([kael.level, lyra.level, theron.level, mira.level], [4, 4, 3, 3]);
  assert.deepEqual([kael.experience, lyra.experience, theron.experience, mira.experience], [2, 8, 32, 32]);
  assert.deepEqual([kael.maxHp, lyra.maxHp, theron.maxHp, mira.maxHp], [51, 46, 35, 38]);
});

test('Holding A through the finishing hit does not skip the victory messages', () => {
  const r = playGame({
    actions: [...guard(), ...Array.from({ length: 22 }, () => ['press 3 a', 'pause 15']).flat(),
      'press 400 a', 'pause 1500'], until: ['btl_mode', 7],
    snapshots: { level: 300, field: 700 },
  });
  assert.equal(value(r.level, 'battle'), 4);
  assert.equal(value(r.level, 'btl_mode'), 7);
  assert.equal(banner(r.level), 'Earned 45 crowns!');
  assert.equal(value(r.field, 'battle'), 0);
  assert.equal(party(r.field).crowns, 45);
});

test('A level-5 party below its next threshold sees EXP and crowns without any level message', () => {
  const r = playGame({
    actions: fight(), until: ['btl_mode', 7],
    seeds: [0, 1, 2, 3].map(index => seed(550, 'btl_level', 5, 1, index)),
    snapshots: { exp: 10, gauges: 100, crowns: 180, field: 500 },
  });
  assert.equal(banner(r.exp), 'Earned 32 EXP!');
  assert.equal(banner(r.gauges), 'Earned 32 EXP!');
  assert.equal(banner(r.crowns), 'Earned 45 crowns!');
  assert.equal(value(r.crowns, 'victory_step'), 3);
  for (const person of party(r.field).members) {
    assert.equal(person.level, 5);
    assert.equal(person.experience, 32);
  }
  assert.equal(value(r.field, 'battle'), 0);
});

test('The first battle preserves HP and inventory changed by the field menu', () => {
  const r = playGame({
    actions: ['pause 120', 'press 3 start',
      'pause 20', 'press 3 a', 'pause 180', 'press 3 a', 'pause 40',
      'pause 20', 'press 3 down', 'pause 30', 'press 3 down', 'pause 30', 'press 3 down', 'pause 40',
      'pause 20', 'press 3 a', 'pause 40', 'press 3 a', 'pause 40',
      'pause 30', 'press 3 b', 'pause 40', 'press 3 b', 'pause 40', 'press 3 b',
      'pause 40', 'press 3 b', 'pause 60', 'press 3 b', 'pause 80', ...guard(), 'pause 500'],
    until: ['btl_enemy', 58, 16],
    // Damage Kael after the party is live and before the potion confirm.
    seeds: [seed('550', 'btl_hp', 14, 2)], snapshots: { start: 0 },
  });
  assert.equal(party(r.start).members[0].hp, 39);
  assert.equal(party(r.start).potions, 4);
  assert.equal(party(r.start).members[0].level, 3);
});

test('A level-1 win presents each profile\'s own crossings without changing the stored reward', () => {
  const r = playGame({
    actions: fight(), until: ['btl_mode', 7],
    seeds: [0, 1, 2, 3].map(index => seed('550', 'btl_level', 1, 1, index)),
    snapshots: { during: 125, crowns: 600, field: 900 },
  });
  assert.equal(banner(r.crowns), 'Earned 45 crowns!');
  assert.equal(value(r.field, 'battle'), 0);
  assert.deepEqual(party(r.during), party(r.field));
  assert.deepEqual(party(r.field).members.map(member => [member.level, member.experience]), [
    [3, 2], [3, 8], [2, 18], [2, 20],
  ]);
});

test('Losing restores the pre-fight party without crowns, experience, or level growth', () => {
  const r = playGame({
    actions: [...guard(), 'pause 2500'], until: ['btl_mode', 7],
    seeds: [0, 1, 2, 3].map(index => seed('550', 'btl_hp', 1, 2, index)),
    snapshots: { loss: 10, field: 500 },
  });
  assert.match(banner(r.loss), /party falls/);
  assert.equal(value(r.field, 'battle'), 0);
  assert.equal(party(r.field).crowns, 0);
  for (const person of party(r.field).members) {
    assert.equal(person.hp, 1);
    assert.equal(person.experience, 0);
    assert.equal(person.level, 3);
  }
});

test('The finishing impact stores rewards before the enemy dissolve and victory presentation', () => {
  const r = playGame({ actions: fight(), until: ['core_rewarded', 1], snapshots: { impact: 2 } });
  assert.equal(value(r.impact, 'btl_enemy', 2), 0);
  assert.notEqual(value(r.impact, 'btl_mode'), 7);
  assert.equal(party(r.impact).crowns, 45);
  assert.deepEqual(party(r.impact).members.map(person => [person.level, person.experience]), [
    [4, 2], [4, 8], [3, 32], [3, 32],
  ]);
});

function winWild(poolIndex) {
  const gate = ['player_x', 'player_y'].map((name, i) =>
    `seed 730 ${(address(name) + 1).toString(16)} u16 ${[240, 449][i]}`);
  return playGame({
    actions: [
      'pause 9000', 'hold 750 13 down', 'hold 925 10 down',
      ...Array.from({ length: 30 }, (_, i) => `hold ${1180 + i * 20} 3 a`),
    ],
    until: ['btl_mode', 7],
    seeds: [...gate, seed(920, 'wood_steps', 0), seed(950, 'wood_roll', poolIndex)],
    snapshots: { exp: 10, crowns: 140, field: 500 },
  });
}

test('Wild encounter EXP and crowns match the sum of defeated enemies and update the banner', () => {
  // Pool 0 is solo Dew Moth (6 EXP, 8 crowns); pool 6 is Dew Moth + Nut Imp (16 EXP, 22 crowns).
  const solo = winWild(0);
  assert.equal(value(solo.exp, 'wood_count'), 1);
  assert.equal(value(solo.exp, 'wood_exp', 2), 6);
  assert.equal(value(solo.exp, 'wood_crowns', 2), 8);
  assert.equal(banner(solo.exp), 'Earned 6 EXP!');
  assert.equal(banner(solo.crowns), 'Earned 8 crowns!');
  assert.equal(party(solo.field).crowns, 8);
  assert.deepEqual(party(solo.field).members.map(m => [m.level, m.experience]), [
    [3, 6], [3, 6], [3, 6], [3, 6],
  ]);

  const pair = winWild(6);
  assert.equal(value(pair.exp, 'wood_count'), 2);
  assert.equal(value(pair.exp, 'wood_exp', 2), 16);
  assert.equal(value(pair.exp, 'wood_crowns', 2), 22);
  assert.equal(banner(pair.exp), 'Earned 16 EXP!');
  assert.equal(banner(pair.crowns), 'Earned 22 crowns!');
  assert.equal(party(pair.field).crowns, 22);
  assert.deepEqual(party(pair.field).members.map(m => [m.level, m.experience]), [
    [3, 16], [3, 16], [3, 16], [3, 16],
  ]);
});
