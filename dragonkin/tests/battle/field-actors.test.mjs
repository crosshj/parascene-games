import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { buildRom } from '../fixtures/battle/snes-runner.mjs';
import { captureTown } from '../fixtures/battle/town.mjs';
import { address, seed, value } from '../fixtures/battle/game-state.mjs';

const asset = name => readFileSync(new URL('../../build/' + name, import.meta.url));

function checkScanlines(oam) {
  const counts = new Uint8Array(224);
  const tiles = new Uint8Array(224);
  for (let i = 0; i < 128; ++i) {
    const high = oam[512 + (i >> 2)] >> (2 * (i & 3));
    const size = high & 2 ? 16 : 8;
    for (let dy = 0; dy < size; ++dy) {
      const y = (oam[4*i+1] + dy) & 255;
      if (y >= 224) continue;
      assert.ok(++counts[y] <= 32, 'sprite overflow on line ' + y);
      tiles[y] += size / 8;
      assert.ok(tiles[y] <= 34, 'tile overflow on line ' + y);
    }
  }
}

for (const plateau of [true, false]) {
  test('Field speech keeps ' + (plateau ? 'Lyra and wolf' : 'elder without old boss markers') + ' intact', () => {
    const sram = readFileSync(new URL('../fixtures/campaign-v5/parts.srm', import.meta.url));
    const r = captureTown(buildRom('dragonkin'), [
      'frames 1550', 'hold 710 3 start', 'hold 790 3 a', 'hold 840 3 a',
      seed(990,'festival_flags',16), seed(990,'song_flags',plateau ? 1 : 33),
      ...['player_x','player_y'].map((key,i) =>
        `seed 1100 ${(address(key)+1).toString(16)} u16 ${16*(plateau ? [14,5] : [16,21])[i]+i}`),
      'hold 1100 3 '+(plateau ? 'up' : 'right'), 'hold 1110 3 a',
      'dump 1530 wram 0 131072 state', 'dump 1530 oam 0 544 sprites',
      'dump 1530 cgram 120 224 colors', 'dump 1530 vram c000 3072 names',
    ], ['state', 'sprites', 'colors', 'names'], sram);
    assert.equal(value(r.state, 'map_id'), 0);
    assert.equal(value(r.state, 'sign_open'), plateau ? 4 : 3);
    assert.equal(value(r.state, 'overlay_end'), 96);
    assert.equal(r.sprites[5], 0xf0, 'no second guest');
    checkScanlines(r.sprites);
    const actors = [];
    for (let slot = 96; slot < value(r.state, 'oam_n'); ++slot) {
      const high = r.sprites[512 + (slot >> 2)] >> (2 * (slot & 3));
      actors.push([r.sprites[4*slot+2], r.sprites[4*slot+3], high & 3]);
    }
    if (plateau) assert.deepEqual(actors, [[68, 0x32, 2], [64, 0x7c, 2]]);
    else {
      assert.deepEqual(actors[0], [66, 0x3c, 2]);
      assert.equal(actors.length, 1);
    }
    assert.deepEqual(r.colors.subarray(0, 32), asset('party.pal'));
    assert.deepEqual(r.colors.subarray(160), asset('story-actor.pal'));
    for (const [tile, data] of [[64, asset('story-actor.chr')], [66, asset('story-elder.chr')]]) {
      for (const row of [0, 1]) {
        const dest = (tile + 16 * row) * 32;
        const src = tile === 64 ? dest : row * 64;
        assert.deepEqual(r.names.subarray(dest, dest + 64), data.subarray(src, src + 64));
      }
    }
  });
}

// Reconstruct opaque OBJ pixels independently from the live planar tiles.
// During the swirl each must be a Mode 7 pixel, even with OBJ switched off.
function checkSnapshot({ sprites, graphics, mode7, state }, expected) {
  assert.equal(value(state, 'battle'), 2);
  const fineX = value(state, 'shown_x', 2) & 7;
  const fineY = value(state, 'shown_y', 2) & 7;
  const slots = [0];
  for (let i = value(state, 'overlay_end'); i < value(state, 'resident_end'); i++) slots.push(i);
  assert.deepEqual(slots.slice(1).map(i => sprites[4*i+2]), expected);
  for (const slot of slots) {
    const [left, top, name, attr] = sprites.subarray(4*slot, 4*slot+4);
    let opaque = 0;
    for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
      const sx = attr & 0x40 ? 15-x : x;
      const sy = attr & 0x80 ? 15-y : y;
      const tile = name + (sx >> 3) + (sy >> 3)*16;
      const row = tile*32 + 2*(sy & 7);
      let ink = 0;
      for (let p = 0; p < 4; p++) {
        const bits = graphics[row + (p >> 1)*16 + (p & 1)];
        ink |= ((bits >> (7-(sx & 7))) & 1) << p;
      }
      if (!ink) continue;
      opaque++;
      const u = 80 + left + fineX + x;
      const v = 80 + top + fineY + y;
      const cell = mode7[2*((v >> 3)*128 + (u >> 3))];
      const pixel = mode7[2*(cell*64 + (v & 7)*8 + (u & 7)) + 1];
      assert.equal(pixel, 128 + ((attr >> 1) & 7)*16 + ink, 'slot ' + slot + ' at ' + [x,y]);
    }
    assert.ok(opaque > 0);
  }
}

for (const ridge of [false, true]) {
  test('Mode 7 captures Kael and ' + (ridge ? 'Lyra with the flipped wolf' : 'the elder by the well'), () => {
    const checkpoint = 'parts';
    const sram = readFileSync(new URL(`../fixtures/campaign-v5/${checkpoint}.srm`, import.meta.url));
    const r = captureTown(buildRom('dragonkin'), [
      'frames 1600', 'hold 710 3 start', 'hold 790 3 a', 'hold 840 3 a',
      seed(990, 'festival_flags', ridge ? 16 : 0), seed(990, 'song_flags', ridge ? 1 : 0),
      ...['player_x','player_y'].map((key,i) =>
        `seed 1100 ${(address(key)+1).toString(16)} u16 ${16*(ridge ? [14,5] : [16,21])[i]+i}`),
      seed(1500, 'wood_steps', 0), 'hold 1504 8 down',
      'dump 1503 oam 0 544 sprites', 'dump 1503 vram c000 3072 graphics',
      'dump 1548 vram 0 32768 mode7', 'dump 1548 wram 0 131072 state',
    ], ['sprites','graphics','mode7','state'], sram);
    checkSnapshot(r, ridge ? [68, 64] : [66]);
  });
}

test('Lantern crates preserve each site’s terrain and disappear when collected', () => {
  const rom = buildRom('dragonkin');
  const terrain = asset('story-veyrwood.map');
  const pixels = asset('story.pix');
  function forestMap(flags) {
    return captureTown(rom, [
      'frames 1550', 'pause 620', 'put 15 28', 'press 30 down', 'warp 0',
      seed(750, 'festival_flags', flags), 'pause 500', 'dump 1500 vram 0 8192 map',
    ], 'map');
  }
  const active = forestMap(8);
  const taken = forestMap(15);
  for (const [x, y] of [[8,7], [23,7], [17,23]]) {
    const corner = (y >> 4)*2048 + (x >> 4)*1024 + (y & 15)*64 + (x & 15)*2;
    let changed = 0;
    for (let j = 0; j < 16; j++) for (let i = 0; i < 16; i++) {
      const offset = 2*(corner + (j >> 3)*32 + (i >> 3));
      const pixel = map => pixels[map.readUInt16LE(offset)*64 + (j & 7)*8 + (i & 7)];
      const ground = pixel(terrain);
      assert.equal(pixel(taken), ground);
      const ink = pixel(active);
      if (ink !== ground) changed++;
      // The outer columns, bottom edge and space around the glint are clear.
      if (!i || i === 15 || j === 15 || (j < 3 && (i < 6 || i > 8))) {
        assert.equal(ink, ground, 'lost terrain at site ' + [x,y] + ' pixel ' + [i,j]);
      }
    }
    assert.ok(changed > 100, 'missing crate at ' + [x,y]);
  }
});
