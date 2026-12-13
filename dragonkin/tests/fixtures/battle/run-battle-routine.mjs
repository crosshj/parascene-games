import { readFileSync } from 'node:fs';
import { buildRom, captureRom } from './snes-runner.mjs';

const party = { Kael: 0, Lyra: 1, Theron: 2, Mira: 3 };
const ram = readFileSync(new URL('../../../src/battle-core-ram.inc', import.meta.url), 'utf8');
const addresses = new Map();
for (const [, symbol, hex] of ram.matchAll(/^\.define\s+(\w+)\s+\$([\da-f]+)/gim)) {
  addresses.set(symbol, parseInt(hex, 16));
}

function field(symbol, bits, values, byteOffset = 0) {
  const address = addresses.get(symbol);
  if (address === undefined) throw new Error(`Unknown WRAM symbol: ${symbol}`);
  return { offset: address - 0x7f0000 + byteOffset, bits, values };
}

const fields = {
  attacker: field('btl_actor', 8, party),
  kaelHp: field('btl_hp', 16),
  lyraHp: field('btl_hp', 16, undefined, 2),
  enemyHp: field('btl_enemy', 16),
  damageRoll: field('btl_rng', 8, { normal: 1 }),
  damageDealt: field('btl_dmg', 16),
  selectedItem: field('btl_arg', 8, { Potion: 0, Herb: 1, Ether: 2 }),
  target: field('btl_victim', 8, party),
  potions: field('btl_pot', 8),
  crowns: field('btl_gold', 16),
  sharedXp: field('btl_xp', 16),
};

// The second LoROM bank contains the routine index and the initial WRAM image.
const fixtureBank = 0x8000;
const stateSize = 0x2000;
const routines = ['CoreFight', 'CoreItem', 'CoreWin'];

export function runBattleRoutine(routine, initialState) {
  const rom = readFileSync(process.env.DRAGONKIN_HARNESS_ROM || buildRom('battle-harness'));
  const index = routines.indexOf(routine);
  if (index < 0) throw new Error(`Unknown battle routine: ${routine}`);
  rom.writeUInt16LE(index, fixtureBank);
  const state = rom.subarray(fixtureBank + 2, fixtureBank + 2 + stateSize);
  for (const [name, input] of Object.entries(initialState)) {
    const { offset, bits, values } = fields[name];
    const value = values ? values[input] : input;
    if (!Number.isInteger(value)) throw new Error(`Invalid ${name}: ${input}`);
    state.writeUIntLE(value, offset, bits / 8);
  }
  const result = captureRom(rom, ['frames 5', `dump 5 wram 10000 ${stateSize} state.bin`], 'state.bin');
  return Object.fromEntries(Object.entries(fields).map(([name, { offset, bits }]) =>
    [name, result.readUIntLE(offset, bits / 8)]));
}
