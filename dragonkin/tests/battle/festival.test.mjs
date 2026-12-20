import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { buildRom, captureRom } from '../fixtures/battle/snes-runner.mjs';
import { address, seed, text, value } from '../fixtures/battle/game-state.mjs';
import { captureTown } from '../fixtures/battle/town.mjs';

const { festival } = JSON.parse(readFileSync(new URL('../../assets/veyrwood-town.json', import.meta.url)));
const windowInc = readFileSync(new URL('../../build/window.inc', import.meta.url), 'utf8');
const glyphBytes = windowInc.split('MenuGlyph:')[1].split('YellowGlyph:')[0]
  .match(/\d+/g).map(Number);
const glyphToChar = new Map([[2, '<'], [3, '>'], [4, ':'], [5, '']]);
for (let code = 0; code < glyphBytes.length; code++) {
  if (glyphBytes[code] && !glyphToChar.has(glyphBytes[code])) {
    glyphToChar.set(glyphBytes[code], String.fromCharCode(code));
  }
}
function speech(state) {
  const offset = 0x10000; // MenuLine at $7F0000 (2 x 26 tiles)
  return Array.from({ length: 2 }, (_, row) =>
    Array.from(state.subarray(offset + row * 26, offset + (row + 1) * 26),
      g => glyphToChar.get(g) ?? '').join('').trim()).join('\n');
}

const forest = {
  wick: [8, 7], glass: [23, 7], frame: [17, 23],
  elder: [17, 21], lyra: [14, 4], well: [18, 22],
};
function visit(frame, name) {
  const [x, y] = festival[name];
  return [
    `seed ${frame} ${(address('player_x') + 1).toString(16)} u16 ${x * 16}`,
    `seed ${frame} ${(address('player_y') + 1).toString(16)} u16 ${y * 16 + 17}`,
    seed(frame, 'facing', 1), `hold ${frame + 15} 3 a`,
  ];
}
function closeSpeech() {
  return ['press 3 b', 'pause 20', 'press 3 b', 'pause 20'];
}
function toForest() {
  return [...closeSpeech(), 'put 15 28', 'press 30 down', 'warp 0', 'pause 200'];
}
function toTown() {
  return [...closeSpeech(), 'pause 80', 'put 7 16', 'pause 30', 'press 30 up', 'warp 16', 'pause 200'];
}
function visitForest(name, keys = ['a']) {
  const [x, y] = forest[name];
  if (name === 'elder') {
    return [`put ${x - 1} ${y}`, 'press 3 right', ...keys.flatMap(key => [`press 3 ${key}`, 'pause 25'])];
  }
  return [`put ${x} ${y + 1}`, 'press 3 up', ...keys.flatMap(key => [`press 3 ${key}`, 'pause 25'])];
}
function finishFight() {
  return [
    ...Array.from({ length: 36 }, () => ['press 3 a', 'pause 70']).flat(),
    'pause 900',
    ...Array.from({ length: 6 }, () => ['press 3 a', 'pause 40']).flat(),
    'press 3 b', 'pause 40',
  ];
}
function visitTownWalk(name, keys = ['a']) {
  const [x, y] = festival[name];
  return [`put ${x} ${y + 1}`, 'press 3 up', ...keys.flatMap(key => [`press 3 ${key}`, 'pause 25'])];
}
function walkRun(commands, dumps) {
  const frames = 12000;
  return captureTown(buildRom('dragonkin'), [
    `frames ${frames}`, 'pause 620', ...commands, 'pause 2500',
    ...Object.entries(dumps).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], Object.keys(dumps));
}
function taps(frame, count, step = 12, key = 'a') {
  return Array.from({ length: count }, (_, i) => `hold ${frame + i * step} 3 ${key}`);
}
function run(commands, frames, sram) {
  const end = Math.max(...Object.values(frames)) + 10;
  return captureTown(buildRom('dragonkin'), [
    `frames ${end}`, `pause ${end}`, ...commands,
    ...Object.entries(frames).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], Object.keys(frames), sram);
}
const flags = s => value(s, 'festival_flags');
const screen = s => text(s).join('\n');
const wake = ['hold 510 2 a', 'hold 515 2 a', 'hold 520 2 a'];

test('Opening bedside scene plays three button-advanced pages and stays solo', () => {
  const r = captureRom(buildRom('dragonkin'), [
    'frames 560', 'pause 560',
    'hold 488 2 up', 'hold 492 2 down', 'hold 496 2 left', 'hold 500 2 right',
    'hold 508 2 y', 'hold 522 2 x', 'hold 536 2 start',
    ...Object.entries({ p1: 504, p2: 515, p3: 529, done: 548 })
      .map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
  ], ['p1', 'p2', 'p3', 'done']);
  assert.equal(value(r.p1, 'sign_open'), 4);
  assert.match(speech(r.p1), /KAEL:\n<yawn>/);
  assert.equal(value(r.p2, 'sign_open'), 4);
  assert.match(speech(r.p2), /Today is the festival!!/);
  assert.equal(value(r.p3, 'sign_open'), 3);
  assert.match(speech(r.p3), /Guess I better/);
  assert.equal(value(r.done, 'sign_open'), 0);
  assert.equal(value(r.done, 'field_ui'), 0);
  assert.equal(value(r.done, 'party_count'), 1);
  assert.equal(value(r.done, 'roster_mask', 2), 1);
});

for (const [order, initial] of [['first', 8], ['second', 9], ['last', 11]]) {
  test(`Collecting the frame ${order} updates the journal without a fight`, () => {
    const r = captureTown(buildRom('dragonkin'), [
      'frames 1850', 'pause 620', 'put 15 28', 'press 30 down', 'warp 0',
      seed(750, 'festival_flags', initial), 'pause 200', ...visitForest('frame'),
      'pause 600', 'hold 1490 3 b', ...journal(1540), 'pause 400',
      'dump 1470 wram 0 131072 found', 'dump 1740 wram 0 131072 journal',
    ], ['found', 'journal']);
    assert.equal(flags(r.found), initial | 4);
    assert.equal(value(r.found, 'scripted_encounter'), 0);
    assert.equal(value(r.found, 'battle'), 0);
    assert.equal(value(r.found, 'btl_gold', 2), 0);
    assert.doesNotMatch(screen(r.journal), /FRAME/);
    assert.match(screen(r.journal), order === 'last' ? /BRAM/ : /EAST LOOKOUT/);
  });
}

test('Bram accepts, tracks unique parts and pays once after the frame pickup', () => {
  const r = walkRun([
    ...toForest(), ...visitForest('wick'), 'press 3 b', 'pause 20',
    ...toTown(), ...visitTownWalk('bram'), 'press 3 b', 'pause 30',
    ...visitTownWalk('bram', ['a', 'a', 'a']),
    ...toForest(), ...visitForest('wick'), 'press 3 b', 'pause 20',
    ...toTown(), ...visitTownWalk('bram'), 'press 3 a', 'pause 30',
    ...toForest(), ...visitForest('glass'), 'press 3 b', 'pause 20',
    ...visitForest('frame'), 'pause 200',
    ...toTown(), ...visitTownWalk('bram', ['a', 'a', 'a', 'a']),
    'press 3 a', 'pause 30', 'press 3 a', 'pause 30',
    ...visitTownWalk('bram'),
  ], { locked: 1400, offered: 1850, declined: 1890, active: 2050, wick: 2500, progress: 2900,
    ready: 3500, paid: 4300, again: 4600 });
  assert.equal(flags(r.locked), 0);
  assert.match(speech(r.offered), /lantern parts\?/);
  assert.equal(flags(r.declined), 0);
  assert.equal(flags(r.active), 8);
  assert.equal(flags(r.wick), 9);
  assert.match(speech(r.progress), /Still missing parts/);
  assert.equal(value(r.ready, 'battle'), 0);
  assert.equal(flags(r.ready), 15);
  for (const state of [r.paid, r.again]) {
    assert.equal(flags(state), 31);
    assert.equal(value(state, 'btl_gold', 2), 90);
    assert.equal(value(state, 'roster_mask', 2), 5);
  }
});

test('Journal shows only missing parts, and full pockets preserve the reward', () => {
  const r = run([
    seed(730, 'festival_flags', 9), 'hold 740 3 start', 'hold 770 3 down', 'hold 800 3 down',
    'hold 830 3 down', 'hold 860 3 a', 'hold 920 3 b',
    seed(990, 'festival_flags', 47), seed(990, 'btl_pot', 254), seed(990, 'btl_gold', 125, 2),
    ...visit(990, 'bram'), 'hold 1060 3 a',
  ], { journal: 905, full: 1100 });
  assert.match(screen(r.journal), /EAST LOOKOUT/);
  assert.doesNotMatch(screen(r.journal), /WICK/);
  assert.match(speech(r.full), /Make room/);
  assert.equal(flags(r.full), 47);
  assert.equal(value(r.full, 'btl_gold', 2), 125);
});

for (const progress of [9, 63]) {
  test(`Title Continue restores festival flags ${progress} from a real diary write`, () => {
    const sram = captureRom(buildRom('dragonkin'), [
      'frames 1100', 'pause 1100', 'save-sram',
      ...wake,
      seed(600, 'festival_flags', progress), seed(600, 'gear_stock', 7, 1, 14),
      'hold 630 3 start', 'hold 660 3 up', 'hold 690 3 a', 'hold 750 3 a', 'hold 790 3 a', 'hold 830 3 a',
    ], 'output.srm');
    assert.equal(sram.length, 8192);
    assert.equal(sram.readUInt16LE(2), 5);
    // Poison the unused tail so an older checksum cannot silently import
    // uninitialized roster, bond or reserve records.
    for (const [version, length] of [[1, 107], [2, 126], [3, 139], [4, 154]]) {
      const old = Buffer.from(sram);
      old.writeUInt16LE(version, 2);
      if (version >= 2 && progress === 63) old[6 + 108] = 31;
      let crc = 0xffff;
      for (const byte of old.subarray(6, 6 + length)) {
        crc ^= byte << 8;
        for (let bit = 0; bit < 8; bit++) crc = ((crc << 1) ^ (crc & 0x8000 ? 0x1021 : 0)) & 0xffff;
      }
      old.writeUInt16LE(crc, 4);
      old.fill(0xff, 6 + length, 2048);
      const { migrated } = run(['hold 790 3 a', 'hold 840 3 a'], { migrated: 970 }, old);
      assert.equal(value(migrated, 'gear_stock', 1, 14), version >= 4 ? 7 : 0);
      assert.equal(flags(migrated), progress);
      const expectedMask = version === 1 ? (progress === 63 ? 31 : 15) : (progress === 63 ? 31 : 1);
      assert.equal(value(migrated, 'roster_mask', 2), expectedMask);
      assert.equal(value(migrated, 'song_flags'), 0);
      assert.equal(value(migrated, 'bonds', 1, 11), 0);
      assert.equal(value(migrated, 'reserve_id'), 4);
      assert.equal(value(migrated, 'reserve_hp', 2), 52);
    }
    if (progress === 63) {
      const clean = captureRom(buildRom('dragonkin'), [
        'frames 910', 'pause 910', 'hold 790 3 up', 'hold 830 3 a',
        'dump 900 wram 0 131072 fresh', 'save-sram',
      ], ['fresh', 'output.srm'], sram);
      assert.equal(value(clean.fresh, 'field_ui'), 0);
      assert.equal(flags(clean.fresh), 0);
      assert.deepEqual(clean['output.srm'], sram);
      const corrupt = Buffer.from(sram);
      corrupt[6] ^= 1; // Invalidate the payload while preserving the signature.
      const { rejected } = run([], { rejected: 780 }, corrupt);
      assert.equal(value(rejected, 'field_ui'), 0);
      assert.equal(flags(rejected), 0);
    }
    const r = run([
      'hold 790 3 a', 'hold 840 3 a',
      `seed 965 ${(address('player_x') + 1).toString(16)} u16 128`,
      `seed 965 ${(address('player_y') + 1).toString(16)} u16 170`,
      'hold 970 8 down', ...visit(1100, 'bram'),
    ], { title: 770, loaded: 960, bram: 1150 }, sram);
    assert.match(screen(r.title), /CONTINUE/);
    assert.equal(flags(r.title), 0);
    assert.equal(flags(r.loaded), progress);
    assert.equal(value(r.loaded, 'gear_stock', 1, 14), 7);
    assert.equal(value(r.loaded, 'field_ui'), 0);
    assert.match(speech(r.bram), progress === 9 ? /Still missing/ : /lanterns glow/i);
  });
}

function journal(frame) {
  return ['start', 'down', 'down', 'down', 'a'].map((key, i) => `hold ${frame + 30 * i} 3 ${key}`);
}

for (const shared of [false, true]) {
  test(`Song Before Dawn — ${shared ? 'village' : 'keepers'} choice pays once and survives a cold boot`, () => {
    const shots = { locked: 1140, theron: 1450, lio: 1550, hint: 1900, lyra: 3460, wellHint: 3533, missing: 6200,
      both: 6800, ready: 7100, choice: 7170, cancel: 7240, paid: 7500, repeat: 8360 };
    const r = captureTown(buildRom('dragonkin'), [
      'frames 20000', 'save-sram', 'pause 620',
      ...visitTownWalk('lio'), 'press 3 a', 'pause 40',
      'pause 80',
      seed(1280, 'festival_flags', 47), seed(1280, 'btl_gold', 50, 2),
      ...closeSpeech(),
      ...visitTownWalk('bram', ['a', 'a', 'a', 'a']),
      ...closeSpeech(),
      ...visitTownWalk('lio', ['a', 'a']), ...closeSpeech(),
      ...toForest(), ...visitForest('elder'), ...closeSpeech(),
      ...visitForest('lyra', ['a', 'a', 'a']),
      ...finishFight(),
      ...Array.from({ length: 6 }, () => ['press 3 a', 'pause 30']).flat(),
      ...closeSpeech(),
      'press 3 start', 'pause 20', 'press 3 down', 'pause 20', 'press 3 down', 'pause 20',
      'press 3 down', 'pause 20', 'press 3 a', 'pause 40', 'press 3 b', 'pause 20',
      ...visitForest('elder', ['a', 'a', 'a', 'a', 'a', 'a']),
      ...closeSpeech(),
      ...toTown(), ...visitTownWalk('lio'), 'pause 4400',
      'hold 7120 3 a', 'hold 7150 3 a', 'hold 7200 3 b',
      ...taps(7280, 3, 35), ...(shared ? ['hold 7400 3 down'] : []),
      ...taps(7450, 3, 35), ...taps(7700, 9, 40),
      ...journal(8130), 'hold 8400 3 b',
      ...['start','up','a','a','a','a','a'].map((key,i) => `hold ${8500+i*50} 3 ${key}`),
      ...Object.entries(shots).map(([name, frame]) => `dump ${frame} wram 0 131072 ${name}`),
    ], [...Object.keys(shots), 'output.srm']);
    assert.match(speech(r.locked), /No lanterns yet/);
    assert.equal(value(r.locked, 'roster_mask', 2), 1);
    assert.equal(value(r.theron, 'roster_mask', 2), 5);
    assert.match(speech(r.lio), /two verses/);
    assert.match(speech(r.hint), /Find Lyra/);
    assert.equal(value(r.hint, 'song_flags'), 1);
    assert.match(speech(r.lyra), /LYRA: I sang her verse/);
    assert.equal(value(r.lyra, 'song_flags'), 65, 'wolf beaten, conversation still open');
    assert.equal(value(r.lyra, 'roster_mask', 2), 7, 'Lyra already joined for the fight');
    assert.match(speech(r.wellHint), /The old well knows/);
    assert.match(screen(r.missing), /OLD WELL/);
    assert.equal(value(r.both, 'song_flags'), 199);
    assert.equal(value(r.both, 'roster_mask', 2), 15);
    assert.equal(value(r.ready, 'song_flags'), 207);
    assert.match(speech(r.choice), /> The keepers/);
    assert.equal(value(r.cancel, 'sign_open'), 0);
    assert.match(screen(r.repeat), /AN ANSWER IN THE HILLS/);
    assert.equal(value(r.cancel, 'btl_gold', 2), 185);
    assert.equal(value(r.cancel, 'song_flags'), 207);
    // Party order after recruitment is Kael (0), Theron (1), Lyra (2), Mira (3).
    const { loaded, party, status } = run([
      'hold 790 3 a', 'hold 840 3 a',
      'hold 990 3 start', 'hold 1040 3 a', 'hold 1130 3 down', 'hold 1180 3 down',
      'hold 1230 3 a', 'hold 1280 3 a',
    ], { loaded: 970, party: 1110, status: 1350 }, r['output.srm']);
    assert.match(screen(party), /Mira/);
    assert.match(screen(status), shared ? /Bond +1/ : /Bond +2/);
    for (const s of [r.paid, r.repeat, loaded]) {
      assert.equal(value(s, 'song_flags'), shared ? 239 : 223);
      assert.equal(value(s, 'btl_gold', 2), 275);
      assert.equal(value(s, 'roster_mask', 2), 15);
      assert.deepEqual([0, 1, 2, 3, 4].map(i => value(s, 'bonds', 1, i)),
        shared ? [1, 1, 1, 1, 0] : [0, 2, 0, 0, 0]);
    }
  });
}

test('Song rewards follow character IDs, skip empty slots and wait for room in the purse', () => {
  const r = run([
    seed(730, 'festival_flags', 63), seed(730, 'song_flags', 15),
    seed(730, 'roster_mask', 31, 2), seed(730, 'btl_gold', 65500, 2),
    // Future formation fixture. Bram takes Lyra's slot and the last slot is empty.
    seed(730, 'active_ids', 4, 1, 1), seed(730, 'active_ids', 255, 1, 3),
    seed(730, 'bonds', 255, 1, 2),
    ...visit(750, 'lio'), ...taps(800, 2, 40), 'hold 930 3 down', 'hold 970 3 a', 'hold 1020 3 b',
    seed(1080, 'btl_gold', 0, 2), ...visit(1100, 'lio'), ...taps(1150, 2, 40), 'hold 1280 3 down', 'hold 1320 3 a',
  ], { full: 1000, paid: 1360 });
  assert.match(speech(r.full), /Make room/);
  assert.equal(value(r.full, 'btl_gold', 2), 65500);
  assert.equal(value(r.full, 'song_flags'), 15);
  assert.equal(value(r.full, 'bonds', 1, 4), 0);
  assert.equal(value(r.paid, 'btl_gold', 2), 90);
  assert.deepEqual([0, 1, 2, 3, 4].map(i => value(r.paid, 'bonds', 1, i)), [1, 0, 255, 0, 1]);
});
