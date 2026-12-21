import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { briarwolfFight } from '../fixtures/battle/town.mjs';
import { buildRom, captureRom } from '../fixtures/battle/snes-runner.mjs';
import { address, seed, text, value } from '../fixtures/battle/game-state.mjs';

const formations = JSON.parse(readFileSync(new URL('../../data/battle-formations.json', import.meta.url)));
function checkBoss(state, name) {
  const id = formations.encounters.findIndex(e => e.id === name);
  assert.notEqual(id, -1);
  const encounter = formations.encounters[id];
  assert.equal(value(state,'scripted_fight'), id);
  assert.equal(value(state,'wood_encounter'), id);
  assert.equal(value(state,'wood_layout'), formations.layouts.findIndex(l => l.id === encounter.layout));
  assert.equal(value(state,'wood_count'), encounter.types.reduce((n,t) => n+t.count,0));
}

const legacy = name => readFileSync(new URL(`../fixtures/campaign-v5/${name}.srm`, import.meta.url));
const tap = (...times) => times.map(t => `hold ${t} 3 a`);
const repeat = (start, count, gap) => tap(...Array.from({length: count}, (_, i) => start + gap * i));
const position = (t, x, y, key, frames = 3) => [
  ...['player_x', 'player_y'].map((symbol, i) =>
    `seed ${t} ${(address(symbol) + 1).toString(16)} u16 ${[16*x, 16*y+1][i]}`),
  `hold ${t} ${frames} ${key}`,
];
// Place the cursor at the confirmation prompt. A runs the cartridge's real save routine.
const save = (t, slot = 0) => [
  seed(t, 'field_ui', 7), seed(t, 'town_dialog', 34), seed(t, 'ui_row', 0),
  seed(t, 'diary_action', 0), seed(t, 'diary_slot', slot), ...tap(t),
];
function boot(sram, commands, captures) {
  const names = Object.keys(captures);
  const result = captureRom(buildRom('dragonkin'), [
    `frames ${Math.max(...Object.values(captures)) + 30}`,
    'hold 710 3 start', ...tap(790, 840), ...commands, 'save-sram',
    ...names.map(name => `dump ${captures[name]} wram 0 131072 ${name}`),
  ], [...names, 'output.srm'], sram);
  return {...result, sram: result['output.srm']};
}
function campaign(bytes, offset) {
  return [bytes.readUInt16LE(offset), bytes.readUInt32LE(offset + 2), bytes.readUInt16LE(offset + 6)];
}
const progress = state => campaign(state, address('diary_record') - 0x7e0000 + 162);
const cases = {home: [100,0,0], parts: [300,0,3], wolf: [650,0,0],
  elder: [700,0,0], keepers: [900,0,0], village: [900,1,0]};
for (const [i, [name, expected]] of Object.entries(cases).entries()) {
  test(`v5 ${name} migrates on load and resaves as native v6`, () => {
    const old = legacy(name);
    const slot = i % 3;
    const offset = slot * 2048;
    const {loaded, sram} = boot(old, save(980, slot), {loaded:960, saved:1100});
    assert.equal(old.readUInt16LE(2), 5);
    assert.deepEqual(progress(loaded), expected);
    assert.equal(sram.readUInt16LE(offset + 2), 6);
    assert.deepEqual(sram.subarray(offset + 6, offset + 168), old.subarray(6, 168));
    assert.deepEqual(campaign(sram, offset + 168), expected);
    if (slot) assert.deepEqual(sram.subarray(0, 2048), old.subarray(0, 2048));
    const {reloaded} = boot(sram, [], {reloaded:960});
    assert.deepEqual(progress(reloaded), expected);
    assert.equal(value(reloaded, 'map_id'), old[160]);
  });
}

const tower = position(1200, 28, 2, 'up', 24);
test('tower, Briarwild and well refuse early entry', () => {
  const result = boot(legacy('wolf'), [...tower, ...tap(1300),
    ...position(1400,15,28,'down',28), ...tap(1510),
    ...position(1600,18,22,'up'), ...tap(1610)],
  {tower:1280, bridge:1490, well:1670});
  for (const state of [result.tower, result.bridge, result.well]) {
    assert.equal(value(state, 'map_id'), 0);
    assert.equal(value(state, 'sign_open'), 3);
    assert.deepEqual(progress(state), cases.wolf);
  }
});

test('Warden victory, sigil, answering song and mother’s message survive cold boots', () => {
  const boss = boot(legacy('village'), [
    ...position(970,15,28,'down',28), ...tower, ...position(1460,6,13,'up',30),
    // No confirm button until combat. Kael walks from the left to the arch.
    ...repeat(1735,51,55), ...tap(4825,4875), ...save(4975),
  ], {approach:1467, aligned:1544, fight:1730, won:4815, summit:5025});
  assert.equal(value(boss.approach, 'battle'), 0);
  assert.equal(value(boss.aligned, 'player_x', 3), 8 * 4096);
  assert.equal(value(boss.aligned, 'player_y', 3), 11 * 4096);
  assert.equal(value(boss.fight, 'battle'), 4);
  checkBoss(boss.fight,'watchtower-warden');
  assert.equal(value(boss.fight, 'wood_id'), 15);
  assert.ok(value(boss.fight, 'battle_bg') >= 7 && value(boss.fight, 'battle_bg') <= 9);
  assert.equal(value(boss.won, 'btl_outcome'), 1);
  assert.equal(value(boss.won, 'sign_open'), 4);
  assert.deepEqual(progress(boss.summit), [1000,1,0]);
  const sigil = boot(boss.sram, [
    // Walk through the cleared arch to the summit, then examine from off center.
    'hold 970 62 up', ...tap(1040,1130,1180,1230,1430,1480,1530), ...save(1610),
  ], {before:960, atStar:1095, music:1250, reply:1410, after:1670});
  assert.equal(value(sigil.atStar,'player_x',3), 9 * 4096);
  assert.equal(value(sigil.atStar,'player_y',3), 5 * 4096);
  assert.equal(value(sigil.atStar,'sign_open'), 4);
  assert.equal(value(sigil.before, 'btl_dragon'), 0);
  assert.equal(value(sigil.music, 'btl_dragon'), 1);
  assert.equal(value(sigil.reply, 'scene_actor'), 1);
  assert.deepEqual(progress(sigil.after), [1100,1,0]);
  const well = boot(sigil.sram, [
    ...position(970,8,28,'down',25), ...position(1200,16,21,'right'),
    ...tap(1210), ...repeat(1330,9,50), ...save(1850),
  ], {returning:960, message:1400, done:1900});
  assert.equal(value(well.returning,'btl_dragon'), 1);
  assert.equal(value(well.message, 'sign_open'), 4);
  assert.deepEqual(progress(well.done), [1300,1,0]);
  const end = boot(well.sram, ['hold 1000 3 start', 'hold 1030 3 down',
    'hold 1060 3 down', 'hold 1090 3 down', ...tap(1120), 'hold 1250 3 b',
    ...position(1400,15,28,'down',28)], {journal:1200, bridge:1490});
  assert.match(text(end.journal).join(' '), /Go find Bram/i);
  assert.equal(value(end.bridge, 'map_id'), 0);
  assert.equal(value(end.bridge, 'sign_open'), 3);
  assert.deepEqual(progress(end.bridge), [1300,1,0]);

  const bram = boot(well.sram, [
    ...position(970,7,16,'up',30), ...position(1210,13,11,'up'),
    ...tap(1220,1300,1380,1460), ...save(1550),
  ], {before:1215, asked:1260, joined:1510, saved:1600});
  assert.equal(value(bram.before,'map_id'), 16);
  assert.equal(value(bram.asked,'roster_mask'), 15);
  assert.deepEqual(progress(bram.joined), [1400,1,0]);
  const reload = boot(bram.sram, [...tap(980,1060)], {loaded:960, repeat:1120});
  for (const state of [bram.joined, reload.loaded, reload.repeat]) {
    assert.deepEqual(progress(state), [1400,1,0]);
    assert.equal(value(state,'roster_mask'), 31);
    assert.equal(value(state,'reserve_id'), 4);
    assert.equal(value(state,'party_count'), 4);
  }

  // Kael fell in the Warden fight. Restore HP to exercise the learned skill.
  const skill = boot(well.sram, [seed(965,'btl_hp',40,2), ...position(970,16,17,'up'),
    // A at the old Vanguard site does nothing. Use a stable target for Ember Wyrm.
    ...tap(980), seed(990,'btl_meet',1), ...briarwolfFight(990),
    ...tap(1320,1400,1450), 'hold 1240 3 down', 'hold 1280 3 down',
    'hold 1360 3 up'], {oldSite:988, menu:1380, hit:1500});
  assert.equal(value(skill.oldSite,'battle'),0);
  assert.equal(value(skill.menu,'btl_kinds',1,3), 8);
  assert.equal(value(skill.hit,'btl_dused'), 1);
  const damage = value(skill.hit,'btl_dtens') * 10 + value(skill.hit,'btl_dones');
  assert.equal(damage, 2 * value(skill.hit,'core_attack',2));
});

const lio = [...position(970,16,13,'up'), ...tap(990,1040,1090)];
for (const name of ['keepers','village']) {
  test(`Lio’s ${name} route reproduces the original payout and roster`, () => {
    const result = boot(legacy('elder'), [...lio,
      ...(name === 'village' ? ['hold 1160 3 down'] : []),
      ...tap(1210,1260,1310), ...repeat(1540,8,50), ...save(2010)],
    {choice:1120, finished:2000, written:2100});
    assert.deepEqual(progress(result.choice), [800,0,0]);
    assert.deepEqual(progress(result.finished), cases[name]);
    // Everything before the location bytes, including bonds and inventory.
    assert.deepEqual(result.sram.subarray(6,160), legacy(name).subarray(6,160));
  });
}

test('declining or overflowing the purse leaves the song choice open', () => {
  const result = boot(legacy('elder'), [...lio, 'hold 1150 3 b',
    ...tap(1210,1260,1310), seed(1330,'btl_gold',65535,2), ...tap(1360,1410)],
  {cancel:1180, full:1380, done:1450});
  for (const state of [result.cancel,result.full,result.done]) {
    assert.deepEqual(progress(state), [800,0,0]);
    assert.equal(value(state,'bonds',1,1), 0);
  }
  assert.equal(value(result.full,'sign_open'), 3);
  assert.equal(value(result.done,'btl_gold',2), 65535);
  assert.equal(value(result.done,'sign_open'), 0);
});

test('the raid threshold opens the same Briarwild exit that refused the party', () => {
  const addressHex = (address('diary_record') + 162).toString(16);
  const r = boot(legacy('wolf'), [
    `seed 970 ${addressHex} u16 1499`, ...position(990,15,28,'down',25), ...tap(1080),
    `seed 1150 ${addressHex} u16 1500`, ...position(1170,15,28,'down',25),
  ], {closed:1060, open:1390});
  assert.equal(value(r.closed,'map_id'), 0);
  assert.equal(value(r.closed,'sign_open'), 3);
  assert.equal(value(r.open,'map_id'), 2);
});

// A real save facing Bram after the bridge request. Fight with ordinary
// attacks, then save on the near bank before the Commander intercepts us.
for (const river of [false, true]) {
  test(`raid via ${river ? 'the river' : 'the sanctuary'} reaches Thornpath and seals the return`, () => {
    const enlisted = readFileSync(new URL('../fixtures/campaign-v6/enlisted.srm', import.meta.url));
    const flags = river ? 3 : 1;
    const square = boot(enlisted, [
      ...tap(980,1070,1140), ...repeat(1550,44,55), ...tap(4110,4190,4380),
      ...(river ? ['hold 4420 3 down'] : []), ...tap(4460,4630), ...save(4740),
    ], {start:960, vanguard:1930, choice:4410, bridge:4690, saved:4800});
    assert.deepEqual(progress(square.start), [1400,1,0]);
    checkBoss(square.vanguard,'ashen-vanguard');
    assert.deepEqual(progress(square.choice), [1420,1,0]);
    assert.deepEqual(progress(square.bridge), [1450,flags,0]);
    assert.equal(value(square.bridge,'map_id'), 0);
    const crossing = boot(square.sram, [
      'hold 980 90 down', ...tap(1120,1190), ...repeat(1400,43,60),
      ...tap(4100,4250,4400,4550,4700,4800,4900,5000,5100,5900,6000,6100,6200), ...save(6360),
    ], {loaded:960, commander:1450, memory:5800, ridge:6330, saved:6450});
    assert.deepEqual(progress(crossing.loaded), [1450,flags,0]);
    checkBoss(crossing.commander,'ashen-commander');
    assert.equal(value(crossing.memory,'scene_actor'), river ? 1 : 3);
    assert.deepEqual(progress(crossing.ridge), [1500,flags,0]);
    assert.equal(value(crossing.ridge,'map_id'), 2);
    assert.equal(value(crossing.ridge,'sign_open'), 0);
    const back = boot(crossing.sram, ['hold 980 70 up'], {blocked:1060});
    assert.deepEqual(progress(back.blocked), [1500,flags,0]);
    assert.equal(value(back.blocked,'map_id'), 2);
    assert.equal(value(back.blocked,'sign_open'), 3);
  });
}

const thornpath = () => readFileSync(new URL('../fixtures/campaign-v6/thornpath.srm', import.meta.url));

test('Thornpath journal opens and the west and coast roads refuse early travel', () => {
  const r = boot(thornpath(), ['hold 1000 3 start', 'hold 1030 3 down', 'hold 1060 3 down',
    'hold 1090 3 down', ...tap(1120), 'hold 1250 3 b',
    ...position(1400,2,15,'left',24), ...tap(1510),
    ...position(1630,15,28,'down',24)],
  {journal:1200, west:1480, coast:1710});
  assert.match(text(r.journal).join(' '), /Thornpath/i);
  for (const state of [r.west,r.coast]) {
    assert.equal(value(state,'map_id'), 2);
    assert.equal(value(state,'sign_open'), 3);
    assert.deepEqual(progress(state), [1500,3,0]);
  }
});

test('Hunters Rest inn keeps its own exit after a cold boot', () => {
  const enter = boot(thornpath(), [
    ...position(970,21,15,'up',24), ...position(1160,12,24,'up',20),
    ...position(1340,8,7,'up'), ...tap(1350), 'hold 1430 3 b', ...save(1520)],
  {village:1120, inn:1400, saved:1600});
  assert.equal(value(enter.village,'map_id'), 46);
  assert.equal(value(enter.inn,'map_id'), 56);
  assert.equal(value(enter.inn,'sign_open'), 3);
  const leave = boot(enter.sram, [
    ...position(970,8,10,'down',24), ...position(1170,15,28,'down',25)],
  {loaded:960, village:1140, outside:1330});
  assert.equal(value(leave.loaded,'map_id'), 56);
  assert.equal(value(leave.village,'map_id'), 46);
  assert.equal(value(leave.outside,'map_id'), 2);
});

test('Veyrwood swirl uses town pixels, including lit lanterns, with room for the walker', () => {
  const enlisted = readFileSync(new URL('../fixtures/campaign-v6/enlisted.srm', import.meta.url));
  const {swirl, fight} = boot(enlisted, tap(980,1070,1140,1550,1605,1660), {swirl:1700, fight:1900});
  assert.equal(value(fight,'battle_bg'), 41, 'raid uses the independent town square');
  assert.equal(value(swirl,'battle'), 2);
  assert.ok(value(swirl,'cap_n',2) < 255);
  const map = readFileSync(new URL('../../build/town-lit.map', import.meta.url));
  const chr = readFileSync(new URL('../../build/town.chr', import.meta.url));
  // Compare the snapshot's chunky pixels to the field's planar graphics.
  // Check a roof, a lit lamp and the inn on opposite nametable screens.
  for (const [x,y] of [[16,10],[24,22],[38,22],[39,23],[33,9]]) {
    const word = (y>>5)*2048 + (x>>5)*1024 + (y%32)*32 + x%32;
    const source = map.readUInt16LE(word*2)*64;
    const col = x - (value(swirl,'shown_x',2)>>3) + 10;
    const row = y - (value(swirl,'shown_y',2)>>3) + 10;
    const tile = swirl[0x2400 + row*53 + col];
    assert.ok(tile > 0);
    for (let i=0; i<64; i++) {
      let expected = 0;
      for (let p=0; p<8; p++) {
        const bits = chr[source + (p>>1)*16 + (i>>3)*2 + (p&1)];
        expected |= ((bits >> (7-i%8)) & 1) << p;
      }
      assert.equal(swirl[0x3001 + tile*128 + 2*i], expected, `tile ${x},${y} pixel ${i}`);
    }
  }
});

test('both sides of the village sign open the two pages without advancing the story', () => {
  const r = boot(thornpath(), [...position(970,21,15,'up',24),
    ...position(1160,15,24,'up',18), ...tap(1210,1280,1350),
    ...position(1400,16,24,'up',18), ...tap(1450,1520,1590)],
  {left:1240,notice:1310,right:1480,repeat:1550,closed:1630});
  for (const state of [r.left, r.right]) assert.equal(value(state,'sign_open'),4);
  for (const state of [r.notice, r.repeat]) assert.equal(value(state,'sign_open'),3);
  assert.equal(value(r.closed,'sign_open'),0);
  assert.deepEqual(progress(r.closed),[1500,3,0]);
});

test('Thornpath guard blocks walking, then yields his cell and OBJ slot to Rhydan', () => {
  const result = captureRom(buildRom('dragonkin'), [
    'frames 1900', 'hold 710 3 start', ...tap(790,840),
    ...position(970,14,6,'up',32), ...tap(1020,1495,1560,1625,1690),
    ...position(1760,14,6,'up',32),
    'dump 1010 wram 0 131072 blocked', 'dump 1800 wram 0 131072 open',
    'dump 1010 vram c840 576 guard', 'dump 1800 vram c840 576 rhydan',
  ], ['blocked','open','guard','rhydan'], thornpath());
  assert.equal(progress(result.blocked)[0], 1500);
  assert.equal(progress(result.open)[0], 1510);
  assert.ok((value(result.blocked, 'player_y', 3) >> 8) + 11 >= 6*16);
  assert.ok((value(result.open, 'player_y', 3) >> 8) + 11 < 6*16);
  for (const state of [result.blocked, result.open]) {
    assert.equal(value(state, 'subject_solid'), 1);
    assert.equal(value(state, 'subject_loaded', 2), value(state, 'subject_chr', 2));
    const slot = value(state, 'overlay_end');
    assert.equal(value(state, 'resident_end'), slot + 1);
    assert.equal(value(state, 'field_oam', 1, slot*4 + 2), 66);
  }
  for (const start of [0,512]) {
    assert.notDeepEqual(result.guard.subarray(start,start+64), result.rhydan.subarray(start,start+64));
  }
});

test('A resident appearing on Kael lets him leave and blocks reentry', () => {
  const r = boot(thornpath(), [
    ...position(970,14,6,'up'), ...tap(980,1455,1520,1585),
    // Stand on the next resident's cell before the last page closes.
    ...position(1630,13,8,'up',1),
    ...tap(1650), 'hold 1720 18 down', 'hold 1760 35 up',
  ], {spawn:1700, clear:1750, return:1810});
  assert.equal(progress(r.spawn)[0], 1510);
  assert.equal(value(r.spawn,'subject_blocking'),0);
  assert.equal(value(r.clear,'subject_blocking'),1);
  assert.equal(value(r.return,'subject_blocking'),1);
  assert.ok((value(r.return,'player_y',3) >> 8) + 11 >= 9*16);
});

test('Rhydan joins on screen before progress changes and Mira steps clear of the refugee', () => {
  const r = boot(thornpath(), [
    ...position(970,14,6,'up'), ...tap(980), ...repeat(1455,4,65),
    ...position(1725,13,9,'up'), ...repeat(1735,7,65),
    ...position(2200,13,13,'up'), ...repeat(2210,4,65),
    ...position(2480,18,15,'up'), ...repeat(2490,3,65),
    ...position(2695,21,17,'up'), ...repeat(2705,4,65),
    ...position(2975,21,15,'up',24),
    `seed 3120 ${(address('player_x')+1).toString(16)} u16 224`,
    `seed 3120 ${(address('player_y')+1).toString(16)} u16 380`, 'hold 3120 3 right',
    ...tap(3130), 'hold 3133 10 left',
  ], {near:2132, closer:2138, joined:2154, aligned:3141, guest:3170});
  function resident(state, axis) {
    const slot = value(state,'overlay_end');
    assert.equal(value(state,'resident_end'), slot + 1);
    return value(state,'field_oam',1,slot*4 + axis);
  }
  assert.equal(progress(r.near)[0],1510);
  assert.equal(progress(r.closer)[0],1510);
  assert.ok(resident(r.near,1) < resident(r.closer,1));
  assert.ok(resident(r.closer,1) < value(r.closer,'screen_y'));
  assert.equal(progress(r.joined)[0],1520);
  assert.equal(value(r.aligned,'player_x',3) >> 8,220);
  assert.equal(value(r.aligned,'player_y',3) >> 8,384);
  assert.equal(value(r.guest,'scene_actor'),3);
  assert.equal(value(r.guest,'scene_facing'),2);
  const center = value(r.guest,'screen_x');
  assert.equal(value(r.guest,'field_oam',1,4),center-20);
  assert.equal(resident(r.guest,0),center+20);
});

test('Thornpath map switches between local and world and returns to the menu', () => {
  const r = boot(thornpath(), ['hold 1000 3 start', 'hold 1030 3 down', 'hold 1060 3 down',
    ...tap(1090), 'hold 1200 3 right', 'hold 1300 3 left', 'hold 1400 3 b'],
  {local:1160, world:1270, back:1370, menu:1460});
  for (const [state, page] of [[r.local,2], [r.world,3], [r.back,2]]) {
    assert.equal(value(state,'chart_page'), page);
    assert.equal(value(state,'field_ui'), 8);
  }
  assert.equal(value(r.menu,'field_ui'), 1);
  assert.equal(value(r.menu,'map_id'), 2);
  assert.deepEqual(progress(r.menu), [1500,3,0]);
});
