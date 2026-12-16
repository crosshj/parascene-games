import assert from 'node:assert/strict';
import test from 'node:test';
import { buildRom, captureRom } from '../fixtures/battle/snes-runner.mjs';
import { playGame } from '../fixtures/battle/play-game.mjs';
import { walkToPeon } from '../fixtures/battle/play-peon-encounter.mjs';
import { address, party, world, text, value, seed } from '../fixtures/battle/game-state.mjs';

const openMenu = ['pause 120', 'press 3 start'];
const tap = button => ['pause 20', `press 3 ${button}`];

test('Field root exits with B and Start, preserving party, map, position, facing, camera, peon and music', () => {
  const { open, afterB, reopened, afterStart } = playGame({
    actions: [...openMenu, 'press 10 right', 'pause 20', 'press 3 b', 'pause 30', 'press 3 start', 'pause 30', 'press 3 start', 'pause 50'],
    snapshots: { open: 8, afterB: 50, reopened: 75, afterStart: 115 },
  });
  assert.match(text(open).join('\n'), /Party[\s\S]*Inventory[\s\S]*Map[\s\S]*Journal[\s\S]*Config[\s\S]*Save/);
  assert.equal(value(open, 'field_ui'), 1);
  assert.equal(value(reopened, 'field_ui'), 1);
  for (const state of [afterB, afterStart]) {
    assert.equal(value(state, 'field_ui'), 0);
    assert.deepEqual(party(state), party(open));
    assert.deepEqual(world(state), world(open));
    // TAD's public runtime record: currently playing, same selected song.
    assert.equal(state[0x102], 0x82);
    assert.equal(state[0x10c], open[0x10c]);
  }
});

test('Closing the Start overlay shows the field without any blank or partial frames', () => {
  const frames = [720, 799, 800, 801, 802, 803, 859, 860, 861, 862, 863];
  const shots = captureRom(buildRom('dragonkin'), [
    'frames 870', 'pause 870', 'hold 730 3 start', 'hold 800 3 b',
    'hold 830 3 start', 'hold 860 3 start',
    ...frames.map(f => `shot ${f} ${f}.png`),
  ], frames.map(f => `${f}.png`));
  const field = shots['720.png'];
  for (const close of [800, 860]) {
    const menu = shots[`${close - 1}.png`];
    assert.ok(!menu.equals(field));
    for (let f = close; f <= close + 3; f++) {
      const frame = shots[`${f}.png`];
      assert.ok(frame.equals(menu) || frame.equals(field), `Unexpected frame ${f}`);
    }
    assert.ok(shots[`${close + 3}.png`].equals(field));
  }
});

test('Start opens the party roster, and a character opens status with chevrons instead of left/right words', () => {
  const states = playGame({
    actions: [...openMenu, ...tap('a'), 'pause 180', ...tap('a'), 'pause 40', ...tap('a'),
      'pause 40', ...tap('right'), 'pause 40', ...tap('right'), 'pause 40', ...tap('right'), 'pause 40'],
    snapshots: { party: 200, Kael: 310, Lyra: 370, Theron: 430, Mira: 490 },
  });
  assert.equal(value(states.party, 'field_ui'), 5);
  for (const [index, name] of ['Kael', 'Lyra', 'Theron', 'Mira'].entries()) {
    const row = 5 + index * 3;
    assert.match(text(states.party)[row], new RegExp(name));
    assert.match(text(states.party)[row], new RegExp(`${[48, 43, 35, 38][index]}/`));
    assert.equal(value(states.party, 'ui_map', 2, (4 + index * 3) * 32 + 3), 0x3100 + index * 4);
  }
  assert.match(text(states.party).join('\n'), /\d+\s+G/);
  // Full HP bars are thin green strips (palette 0), not full-cell slabs or rule tiles.
  const panel = value(states.party, 'ui_map', 2, 10 * 32 + 2) & 0x3ff;
  for (const index of [0, 1, 2, 3]) {
    const word = value(states.party, 'ui_map', 2, (6 + index * 3) * 32 + 22);
    assert.notEqual(word & 0x3ff, panel);
    assert.equal((word >> 10) & 7, 0);
  }
  for (const [name, hp, mp, attack, defense, weapon, armor, needed] of [
    ['Kael', 48, 18, 16, 3, 'Hearthfang', 'Village Scale Vest', 30],
    ['Lyra', 43, 12, 19, 2, 'Wayfarer Sword', 'Leather Coat', 24],
    ['Theron', 35, 28, 12, 2, 'Ashwood Bow', 'Scholar Mantle', 42],
    ['Mira', 38, 30, 10, 2, 'Tideglass Rod', 'Seafarer Robe', 36],
  ]) {
    const rows = text(states[name]);
    const actor = ['Kael', 'Lyra', 'Theron', 'Mira'].indexOf(name);
    assert.equal(value(states[name], 'ui_map', 2, 2 * 32 + 5), 0x3100 + actor * 4);
    assert.match(rows[2], new RegExp(`${name}[\\s\\S]*Lv\\s+3`));
    assert.match(rows[2], />/);
    assert.doesNotMatch(rows.join('\n'), /Left|Right/);
    assert.match(rows[7], new RegExp(`HP\\s+${hp}/${hp}`));
    assert.match(rows[9], new RegExp(`MP\\s+${mp}/${mp}`));
    assert.match(rows[11], new RegExp(`Attack\\s+${attack}$`));
    assert.match(rows[13], new RegExp(`Defense\\s+${defense}`));
    assert.match(rows[15], new RegExp(`EXP\\s+0/${needed}`));
    assert.equal(rows[18].replace(/^Weapon\s+/, ''), weapon);
    assert.equal(rows[20].replace(/^Armor\s+/, ''), armor);
    assert.doesNotMatch(rows.join('\n'), /Crowns|B Back/);
    assert.equal(value(states[name], 'field_ui'), 4);
    // No silver rules under the header or in the old footer band.
    const fill = value(states[name], 'ui_map', 2, 10 * 32 + 2) & 0x3ff;
    for (const row of [4, 5, 22]) {
      assert.equal(value(states[name], 'ui_map', 2, row * 32 + 2) & 0x3ff, fill);
    }
  }
});

test('Party HP bars use green above half, yellow through half, and red at one fifth', () => {
  const bar = (state, index) => value(state, 'ui_map', 2, (6 + index * 3) * 32 + 22);
  const { party } = playGame({
    actions: [...openMenu, ...tap('a'), 'pause 180'],
    seeds: [
      seed('until+2', 'btl_hp', 24, 2, 0), // 24/48 = 50% yellow
      seed('until+2', 'btl_hp', 8, 2, 1),  // 8/43 <= 20% red
      seed('until+2', 'btl_hp', 30, 2, 2), // 30/35 > 50% green
    ],
    snapshots: { party: 200 },
  });
  assert.equal((bar(party, 0) >> 10) & 7, 1);
  assert.equal((bar(party, 1) >> 10) & 7, 2);
  assert.equal((bar(party, 2) >> 10) & 7, 0);
  assert.equal(bar(party, 0) & 0x3ff, bar(party, 3) & 0x3ff);
});

const openItems = [
  ...tap('a'), 'pause 180', ...tap('a'), 'pause 40',
  ...tap('down'), 'pause 30', ...tap('down'), 'pause 30', ...tap('down'), 'pause 40',
  ...tap('a'), 'pause 40',
];

test('Muted commands stay on the current menu', () => {
  const { inventory, equip } = playGame({
    actions: [...openMenu, ...tap('down'), ...tap('a'), ...tap('up'), ...tap('a'), 'pause 180', ...tap('a'), 'pause 40', ...tap('down'), ...tap('a'), 'pause 40'],
    snapshots: { inventory: 55, equip: 360 },
  });
  assert.equal(value(inventory, 'field_ui'), 1);
  assert.equal(value(inventory, 'ui_row'), 1);
  assert.equal(value(equip, 'field_ui'), 6);
  assert.equal(value(equip, 'ui_row'), 1);
  // Popup covers Kael/Lyra stats; Lyra's level must not bleed into the panel.
  assert.doesNotMatch(text(equip)[8], /\d/);
  assert.match(text(equip)[8], /Switch|Use Item|Skills|Equip|Status/);
});

test('Field Potion uses the selected character, heals 25, caps the next use, then refuses a full bar', () => {
  const r = playGame({
    actions: [...openMenu, ...openItems, ...tap('a'), ...tap('a'), ...tap('a'), 'pause 80'],
    seeds: [seed('until+2', 'btl_hp', 14, 2)],
    snapshots: { healed: 540, capped: 560, full: 580 },
  });
  assert.equal(value(r.healed, 'field_ui'), 2);
  assert.equal(party(r.healed).members[0].hp, 39);
  assert.equal(party(r.healed).potions, 4);
  assert.equal(text(r.healed)[21], 'Recovered.');
  assert.equal(party(r.capped).members[0].hp, 48);
  assert.equal(party(r.capped).potions, 3);
  assert.equal(party(r.full).potions, 3);
  assert.equal(value(r.full, 'field_ui'), 2);
  assert.equal(text(r.full)[21], 'Already full');
});

test('A fallen character is refused without spending; B returns to that character\'s commands', () => {
  const r = playGame({
    actions: [...openMenu, ...openItems, ...tap('a'), ...tap('b'), 'pause 60'],
    seeds: [seed('until+2', 'btl_hp', 0, 2)],
    snapshots: { refused: 540, commands: 600 },
  });
  assert.equal(value(r.refused, 'field_ui'), 2);
  assert.equal(text(r.refused)[21], 'Cannot heal a fallen ally');
  assert.equal(party(r.refused).members[0].hp, 0);
  assert.equal(party(r.refused).potions, 5);
  assert.equal(value(r.commands, 'field_ui'), 6);
  assert.equal(value(r.commands, 'ui_row'), 3);
});

test('An item with zero stock remains listed and refuses without leaving the item list', () => {
  const { empty } = playGame({
    actions: [...openMenu, ...openItems, ...tap('a'), 'pause 80'],
    seeds: [seed('until+2', 'btl_pot', 0)], snapshots: { empty: 540 },
  });
  assert.equal(value(empty, 'field_ui'), 2);
  assert.match(text(empty)[6], /Potion\s+0/);
  assert.equal(text(empty)[21], 'None left');
  assert.equal(party(empty).potions, 0);
});

test('Field Ether uses the character who opened Use Item', () => {
  const openTheronItems = [
    ...tap('a'), 'pause 180', ...tap('down'), 'pause 30', ...tap('down'), 'pause 40', ...tap('a'), 'pause 40',
    ...tap('down'), 'pause 30', ...tap('down'), 'pause 30', ...tap('down'), 'pause 40',
    ...tap('a'), 'pause 40',
  ];
  const { restored } = playGame({
    actions: [...openMenu, ...openTheronItems, ...tap('down'), 'pause 30', ...tap('down'), 'pause 40', ...tap('a'), 'pause 80'],
    seeds: [seed('until+2', 'btl_mp', 8, 1, 2)],
    snapshots: { restored: 800 },
  });
  assert.equal(value(restored, 'field_ui'), 2);
  assert.equal(party(restored).members[2].mp, 20);
  assert.equal(party(restored).ethers, 1);
});

test('Kael’s bed rests the party directly, advances one day and waits for fresh input', () => {
  const r = playGame({
    until: ['phase', 3], actions: ['pause 400'],
    holds: ['hold until+50 4 up', 'hold until+120 3 up', 'hold until+132 65 a',
      'hold until+138 3 start', 'hold until+235 3 start', 'hold until+270 3 b', 'hold until+295 3 start'],
    seeds: [
      `seed until+110 ${(address('player_x') + 1).toString(16)} u16 48`,
      `seed until+110 ${(address('player_y') + 1).toString(16)} u16 97`,
      seed('until+110', 'btl_hp', 0, 2), seed('until+110', 'btl_hp', 7, 2, 1),
      seed('until+110', 'btl_mp', 0), seed('until+110', 'btl_gold', 90, 2),
      seed('until+110', 'farm_plots', 1),
    ],
    snapshots: { before: 130, black: 149, message: 180, held: 260, dismissed: 280, menu: 310 },
  });
  assert.equal(value(r.black, 'field_ui'), 0);
  assert.equal(value(r.dismissed, 'town_day', 2), value(r.before, 'town_day', 2) + 1);
  assert.ok(value(r.dismissed, 'farm_plots') > 1);
  assert.equal(party(r.before).members[0].hp, 0);
  assert.equal(value(r.black, 'rest_phase'), 2);
  for (const person of party(r.black).members) {
    assert.equal(person.hp, person.maxHp);
    assert.equal(person.mp, person.maxMp);
  }
  assert.equal(value(r.message, 'rest_phase'), 3);
  assert.equal(value(r.message, 'sign_open'), 1);
  assert.equal(value(r.held, 'rest_phase'), 3); // Held A and fresh Start do not dismiss.
  assert.equal(value(r.held, 'field_ui'), 0);
  assert.equal(value(r.dismissed, 'rest_phase'), 0);
  assert.equal(value(r.menu, 'field_ui'), 1);
  assert.equal(party(r.message).crowns, 90);
  assert.deepEqual(world(r.message), world(r.before));
});

test('Facing a neighboring tile and pressing A does not rest or change the party', () => {
  const r = playGame({
    until: ['phase', 3],
    actions: ['pause 120', 'press 3 right', 'pause 10', 'press 3 a', 'pause 120'],
    seeds: [seed('until+60', 'btl_hp', 0, 2)], snapshots: { before: 100, after: 190 },
  });
  assert.equal(value(r.after, 'rest_phase'), 0);
  assert.equal(value(r.after, 'sign_open'), 0);
  assert.deepEqual(party(r.after), party(r.before));
});

test('B still reads a forest sign; Start leaves it open and A still talks to it', () => {
  const route = walkToPeon().slice(0, -2); // Stop before walking into the peon.
  const r = playGame({
    actions: [...route, 'goto 14 22', 'press 3 right', 'pause 10', 'press 3 b',
      'pause 10', 'press 3 start', 'pause 30', 'press 3 a', 'pause 20', 'press 20 left', 'pause 40'],
    until: ['sign_open', 1], snapshots: { opened: 5, start: 30, talked: 60, walked: 110 },
  });
  for (const state of [r.opened, r.start, r.talked]) {
    assert.equal(value(state, 'sign_open'), 1);
    assert.equal(value(state, 'field_ui'), 0);
    assert.equal(value(state, 'rest_phase'), 0);
  }
  assert.equal(value(r.walked, 'sign_open'), 0);
});
