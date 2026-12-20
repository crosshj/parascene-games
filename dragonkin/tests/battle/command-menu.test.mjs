import assert from 'node:assert/strict';
import test from 'node:test';
import { buildRom, captureRom } from '../fixtures/battle/snes-runner.mjs';
import { briarwolfFight } from '../fixtures/battle/town.mjs';
import { address } from '../fixtures/battle/game-state.mjs';

test('B retraces battle selections and preserves the command cursor and bottom border', () => {
  const rom = buildRom('dragonkin');
  const commands = [
    'frames 2920', 'hold 710 3 start',
    ...[2310,2320,2330].map(f => `hold ${f} 3 a`),
    ...briarwolfFight(2400),
  ];
  const files = [];
  const modes = { root: 0, enemy: 1, skill: 2, item: 3, magic: 4, ally: 5 };
  let frame = 2670;
  function press(button, menu) {
    commands.push(`hold ${frame} 3 ${button}`,
      `expect ${frame+9} ${address('btl_mode').toString(16)} u8 ${modes[menu]}`);
    frame += 12;
  }
  for (const [index, menu] of ['root','magic','skill','item'].entries()) {
    if (index) {
      press('down', 'root');
      press('a', menu);
    }
    press('a', menu === 'item' ? 'ally' : 'enemy');
    press('b', menu);
    if (index) press('b', 'root');
    commands.push(`expect ${frame-3} ${address('btl_cmd').toString(16)} u8 ${index}`);
    // BG2 row 27, including the two inset corners, after each return.
    for (let i = 0; i < 4; i++) {
      const file = `${menu}-${i}.bin`;
      files.push(file);
      commands.push(`dump ${frame-4+i} vram b6c0 64 ${file}`);
    }
  }
  const rows = captureRom(rom, commands, files);
  const first = rows[files[0]];
  assert.equal(first.readUInt16LE(0), first.readUInt16LE(2));
  assert.equal(first.readUInt16LE(22), first.readUInt16LE(24));
  assert.notEqual(first.readUInt16LE(2), first.readUInt16LE(4));
  for (const file of files) assert.deepEqual(rows[file], first, file);
});
