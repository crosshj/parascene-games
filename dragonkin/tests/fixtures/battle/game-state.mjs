// Read the game's declared RAM layout. These helpers only seed and inspect bytes.
import { readFileSync } from 'node:fs';

const sources = ['main.asm', 'battle-core-ram.inc', 'field-ui-ram.inc']
  .map(name => readFileSync(new URL(`../../../src/${name}`, import.meta.url), 'utf8')).join('\n');
const addresses = new Map([...sources.matchAll(/^\.define\s+(\w+)\s+\$([\da-f]+)/gim)]
  .map(([, name, hex]) => [name, parseInt(hex, 16)]));

export function address(name) {
  const value = addresses.get(name);
  if (value === undefined) throw new Error(`Unknown game RAM symbol ${name}`);
  return value < 0x2000 ? 0x7e0000 + value : value;
}
export function value(state, name, bytes = 1, index = 0) {
  return state.readUIntLE(address(name) - 0x7e0000 + index * bytes, bytes);
}
export function seed(when, name, input, bytes = 1, index = 0) {
  return `seed ${when} ${(address(name) + index * bytes).toString(16)} u${bytes * 8} ${input}`;
}
export function text(state) {
  const offset = address('ui_text') - 0x7e0000;
  return Array.from({ length: 28 }, (_, row) => state.subarray(offset + row * 32, offset + (row + 1) * 32).toString('ascii').trim());
}
export function party(state) {
  return {
    members: Array.from({ length: 4 }, (_, index) => Object.fromEntries([
      ['hp', 'btl_hp', 2], ['mp', 'btl_mp', 1], ['level', 'btl_level', 1],
      ['experience', 'btl_exp', 2], ['maxHp', 'btl_maxhp', 2], ['maxMp', 'btl_maxmp', 1],
      ['attack', 'btl_attack', 1], ['weapon', 'btl_weapon', 1], ['armor', 'btl_armor', 1],
    ].map(([key, symbol, bytes]) => [key, value(state, symbol, bytes, index)]))),
    potions: value(state, 'btl_pot'), herbs: value(state, 'btl_herb'), ethers: value(state, 'btl_ether'),
    crowns: value(state, 'btl_gold', 2),
  };
}
export function world(state) {
  return Object.fromEntries([
    ['map_id', 1], ['player_x', 3], ['player_y', 3], ['facing', 1],
    ['camera_x', 2], ['camera_y', 2], ['wood_steps', 1], ['wood_roll', 1], ['battle_latch', 1],
  ].map(([symbol, bytes]) => [symbol, value(state, symbol, bytes)]));
}
