import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { buildRom, captureRom } from './snes-runner.mjs';

const source = new URL('../../../', import.meta.url);
const names = ['Kael', 'Lyra', 'Theron', 'Mira'];
const ram = readFileSync(new URL('src/battle-core-ram.inc', source), 'utf8');
const addresses = new Map([...ram.matchAll(/^\.define\s+(\w+)\s+\$([\da-f]+)/gim)]
  .map(([, symbol, hex]) => [symbol, parseInt(hex, 16) - 0x7f0000]));
const harness = readFileSync(new URL('harness.asm', import.meta.url), 'utf8');
const routines = harness.split('BattleRoutines:')[1].split('.include')[0].match(/Core\w+/g);
const partyFields = {
  hp: ['btl_hp', 2], mp: ['btl_mp', 1], level: ['btl_level', 1],
  experience: ['btl_exp', 2], maxHp: ['btl_maxhp', 2], maxMp: ['btl_maxmp', 1],
  attack: ['btl_attack', 1], weapon: ['btl_weapon', 1], armor: ['btl_armor', 1],
  gauge: ['btl_atb', 2], phase: ['btl_phase', 1],
  previousLevel: ['core_oldlevel', 1], previousExperience: ['core_oldexp', 2],
  levelsGained: ['core_levels', 1],
};
const fields = {
  enemyHp: ['btl_enemy', 2], enemyDefense: ['core_enemydef', 1],
  damageRoll: ['btl_rng', 1], damageDealt: ['btl_dmg', 2],
  crowns: ['btl_gold', 2], potions: ['btl_pot', 1], herbs: ['btl_herb', 1], ethers: ['btl_ether', 1],
  attacker: ['btl_actor', 1], target: ['btl_victim', 1], selectedItem: ['btl_arg', 1],
  equipment: ['core_equipment', 1], slot: ['core_slot', 1], experienceGrant: ['core_grant', 2],
  crownsGrant: ['core_crowns', 2],
  resultCode: ['core_result', 1], statusAttack: ['core_attack', 2], statusDefense: ['core_defense', 2],
  experienceNeeded: ['core_needed', 2], rewardsApplied: ['core_rewarded', 1],
  queueHead: ['btl_qhead', 1], queueTail: ['btl_qtail', 1], busy: ['btl_busy', 1],
  action: ['btl_action', 1],
};
const outcomes = ['success', 'None left', 'Already full', 'Fallen ally', 'Invalid selection', 'Queue empty', 'Rewards already applied'];
const actions = { Fight: 1, Skill: 2, Defend: 3, Item: 7, Gem: 6 };

// Defaults are entity data, not a second implementation of any game rule.
export function runBattleRoutine(routine, fixture = {}) {
  const path = process.env.DRAGONKIN_HARNESS_ROM || buildRom('battle-harness');
  const rom = readFileSync(path);
  const equipmentIds = Object.fromEntries([...readFileSync(join(dirname(path), 'rules.inc'), 'utf8')
    .matchAll(/^\.define EQUIP_(\w+) (\d+)$/gm)].map(([, id, number]) => [id.toLowerCase().replaceAll('_', '-'), +number]));
  equipmentIds.none = 0;
  const state = rom.subarray(0x8020, 0xa020);
  const put = (symbol, size, value, index = 0) => {
    if (!addresses.has(symbol)) throw new Error(`Unknown RAM symbol ${symbol}`);
    if (!Number.isInteger(value)) throw new Error(`Invalid value for ${symbol}: ${value}`);
    state.writeUIntLE(value, addresses.get(symbol) + size * index, size);
  };
  const get = (symbol, size, index = 0) => result.readUIntLE(addresses.get(symbol) + size * index, size);
  for (const [i, name] of names.entries()) {
    if (!fixture.blank) put('active_ids', 1, fixture.heroIds?.[i] ?? i, i);
    const data = JSON.parse(readFileSync(new URL(`data/characters/${name.toLowerCase()}.json`, source)));
    const defaults = fixture.blank ? {} : {
      hp: data.hp, maxHp: data.max_hp, mp: data.mp, maxMp: data.max_mp,
      level: data.level, experience: data.experience, attack: data.attack,
      weapon: data.weapon, armor: data.armor,
    };
    for (const [key, value] of Object.entries({ ...defaults, ...fixture.party?.[name] })) {
      if (!partyFields[key]) throw new Error(`Unknown party field ${key}`);
      put(...partyFields[key], ['weapon', 'armor'].includes(key) ? equipmentIds[value] : value, i);
    }
  }
  const selections = { attacker: names, target: names, selectedItem: ['Potion', 'Herb', 'Ether'], slot: ['weapon', 'armor'] };
  const defaults = fixture.blank ? {} : { enemyDefense: 2, damageRoll: 1 };
  for (const [key, value] of Object.entries({ ...defaults, ...fixture })) {
    if (['party', 'queue', 'blank', 'heroIds'].includes(key)) continue;
    if (!fields[key]) throw new Error(`Unknown fixture field ${key}`);
    const encoded = selections[key] ? selections[key].indexOf(value) : key === 'equipment' ? equipmentIds[value] : value;
    put(...fields[key], encoded);
  }
  if (fixture.queue) {
    for (const [i, entry] of fixture.queue.entries()) {
      put('btl_qwho', 1, entry.actor === 'Enemy' ? 4 : names.indexOf(entry.actor), i);
      put('btl_qact', 1, actions[entry.action], i);
      put('btl_qarg', 1, entry.item ? selections.selectedItem.indexOf(entry.item) : 0, i);
      put('btl_qtgt', 1, entry.target ? names.indexOf(entry.target) : 0, i);
    }
    put('btl_qhead', 1, fixture.queue.length);
  }
  const calls = Array.isArray(routine) ? routine : [routine];
  if (calls.length > 31) throw new Error('Too many core calls');
  rom.fill(0xff, 0x8000, 0x8020);
  calls.forEach((call, index) => {
    const id = routines.indexOf(call);
    if (id < 0) throw new Error(`Unknown routine ${call}`);
    rom[0x8000 + index] = id;
  });
  const result = captureRom(rom, ['frames 5', 'dump 5 wram 10000 8192 state.bin'], 'state.bin');
  const decoded = Object.fromEntries(Object.entries(fields).map(([key, spec]) => [key, get(...spec)]));
  decoded.party = Object.fromEntries(names.map((name, i) => [name,
    Object.fromEntries(Object.entries(partyFields).map(([key, spec]) => [key, get(...spec, i)]))]));
  decoded.outcome = outcomes[decoded.resultCode];
  return decoded;
}
