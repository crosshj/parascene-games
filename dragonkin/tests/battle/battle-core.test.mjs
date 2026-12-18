import assert from 'node:assert/strict';
import test from 'node:test';
import { runBattleRoutine as run } from '../fixtures/battle/run-battle-routine.mjs';

function assertFields(actual, expected) {
  for (const [field, value] of Object.entries(expected)) {
    assert.equal(actual[field], value, field);
  }
}

test('New game loads the four personal records and initial inventory from packed data', () => {
  const r = run('CoreInit', { blank: true });
  for (const person of Object.values(r.party)) {
    assertFields(person, { level: 3, experience: 0 });
  }
  assertFields(r.party.Kael, { hp: 48, maxHp: 48, mp: 18, maxMp: 18, attack: 12 });
  assertFields(r.party.Lyra, { hp: 43, maxHp: 43, mp: 12, maxMp: 12, attack: 13 });
  assertFields(r.party.Theron, { hp: 35, maxHp: 35, mp: 28, maxMp: 28, attack: 9 });
  assertFields(r.party.Mira, { hp: 38, maxHp: 38, mp: 30, maxMp: 30, attack: 8 });
  assertFields(r, { potions: 5, herbs: 3, ethers: 2, crowns: 0 });
});

test('Fight and Status use personal attack plus weapon and socketed Might', () => {
  const starter = run(['CoreStatus', 'CoreFight'], { attacker: 'Lyra', party: { Lyra: { weapon: 'starter-weapon' } }, enemyHp: 58 });
  assert.equal(starter.statusAttack, 14);
  assert.equal(starter.damageDealt, 12);
  const sword = run(['CoreEquip', 'CoreFight'], { attacker: 'Lyra', equipment: 'wayfarer-sword', slot: 'weapon', party: { Lyra: { weapon: 'starter-weapon' } }, enemyHp: 58 });
  assert.equal(sword.statusAttack, 19);
  assert.equal(sword.damageDealt, 17);
  assert.equal(sword.statusDefense, 2);
});

test('Equip accepts Hearthfang for Kael and refuses it for Lyra without changing her record', () => {
  assert.equal(run('CoreEquip', { attacker: 'Kael', slot: 'weapon', equipment: 'hearthfang' }).outcome, 'success');
  const r = run(['CoreStatus', 'CoreEquip'], { attacker: 'Lyra', equipment: 'hearthfang', slot: 'weapon', party: { Lyra: { weapon: 'starter-weapon' } } });
  const before = run('CoreStatus', { attacker: 'Lyra', party: { Lyra: { weapon: 'starter-weapon' } } });
  assert.equal(r.outcome, 'Invalid selection');
  assert.deepEqual(r.party.Lyra, before.party.Lyra);
  assert.equal(r.statusAttack, 14);
});

test('Equip refuses armor in a weapon slot; unequipping removes its attack and Might', () => {
  assert.equal(run('CoreEquip', { attacker: 'Kael', slot: 'weapon', equipment: 'travel-clothes' }).outcome, 'Invalid selection');
  const r = run('CoreEquip', { attacker: 'Lyra', slot: 'weapon', equipment: 'none' });
  assert.equal(r.party.Lyra.weapon, 0);
  assert.equal(r.statusAttack, 13);
});

for (const [item, inventory, resource, hp, mp, expected] of [
  ['Potion', 'potions', 'hp', 14, 5, 39], ['Potion', 'potions', 'hp', 40, 5, 43],
  ['Herb', 'herbs', 'hp', 14, 5, 26], ['Ether', 'ethers', 'mp', 14, 1, 12],
]) test(`${item} restores ${resource}, caps at the RAM maximum and spends one`, () => {
  const r = run('CoreItem', { selectedItem: item, target: 'Lyra', [inventory]: 3, party: { Lyra: { hp, mp } } });
  assert.equal(r.party.Lyra[resource], expected);
  assert.equal(r[inventory], 2);
  assert.equal(r.outcome, 'success');
});

for (const [description, hp, count, outcome] of [
  ['fallen ally', 0, 3, 'Fallen ally'], ['full ally', 43, 3, 'Already full'], ['empty stock', 14, 0, 'None left'],
]) test(`Potion refuses ${description} and preserves HP and inventory`, () => {
  const r = run('CoreItem', { selectedItem: 'Potion', target: 'Lyra', potions: count, party: { Lyra: { hp } } });
  assert.equal(r.outcome, outcome);
  assert.equal(r.party.Lyra.hp, hp);
  assert.equal(r.potions, count);
});

test('Ether cannot revive a fallen ally or spend stock on a full MP bar', () => {
  for (const [hp, mp, outcome] of [[0, 0, 'Fallen ally'], [14, 12, 'Already full']]) {
    const r = run('CoreItem', { selectedItem: 'Ether', target: 'Lyra', ethers: 2, party: { Lyra: { hp, mp } } });
    assert.deepEqual([r.party.Lyra.hp, r.party.Lyra.mp, r.ethers, r.outcome], [hp, mp, 2, outcome]);
  }
});

test('Victory grants personal XP to all four, grows only crossed thresholds, and never revives', () => {
  const r = run('CoreWin', { crowns: 240, experienceGrant: 32, crownsGrant: 45, party: { Kael: { hp: 20, mp: 3 }, Lyra: { hp: 0, mp: 0 } } });
  assert.equal(r.crowns, 285);
  // medium-fast 10 and fast 8 both cross at level 3. medium-slow 12 and slow 14 do not.
  assertFields(r.party.Kael, {
    level: 4, experience: 2, previousLevel: 3, previousExperience: 0, levelsGained: 1,
    maxHp: 51, attack: 13, hp: 23, mp: 7, maxMp: 18,
  });
  assertFields(r.party.Lyra, {
    level: 4, experience: 8, previousLevel: 3, previousExperience: 0, levelsGained: 1,
    maxHp: 46, attack: 14, hp: 0, mp: 4, maxMp: 12,
  });
  assertFields(r.party.Theron, {
    level: 3, experience: 32, previousLevel: 3, previousExperience: 0, levelsGained: 0,
    maxHp: 35, attack: 9, maxMp: 28,
  });
  assertFields(r.party.Mira, {
    level: 3, experience: 32, previousLevel: 3, previousExperience: 0, levelsGained: 0,
    maxHp: 38, attack: 8, maxMp: 30,
  });
});

test('A 72 XP grant at level 3 crosses two thresholds and keeps 2 XP', () => {
  const r = run('CoreGrantExperience', { attacker: 'Kael', experienceGrant: 72, party: { Kael: { hp: 20, mp: 1 } } });
  const p = r.party.Kael;
  assertFields(p, {
    level: 5, experience: 2, levelsGained: 2,
    maxHp: 54, hp: 26, attack: 14, mp: 9, maxMp: 18,
  });
});

test('The fast profile crosses the same 72 XP grant and keeps a different remainder', () => {
  const r = run('CoreGrantExperience', { attacker: 'Lyra', experienceGrant: 72 });
  assertFields(r.party.Lyra, { level: 5, experience: 16, levelsGained: 2, maxHp: 49, attack: 15, mp: 12 });
});

test('Status uses the same growth step as the victory threshold', () => {
  assert.equal(run('CoreStatus', { attacker: 'Lyra' }).experienceNeeded, 24);
  assert.equal(run('CoreStatus', { attacker: 'Kael' }).experienceNeeded, 30);
  assert.equal(run('CoreStatus', { attacker: 'Mira' }).experienceNeeded, 36);
  assert.equal(run('CoreStatus', { attacker: 'Theron' }).experienceNeeded, 42);
});

test('A second victory call applies no reward or growth twice and preserves display origins', () => {
  const once = run('CoreWin', { experienceGrant: 32, crownsGrant: 45 });
  const twice = run(['CoreWin', 'CoreWin'], { experienceGrant: 32, crownsGrant: 45 });
  assert.deepEqual(twice.party, once.party);
  assert.equal(twice.crowns, 45);
  assert.equal(twice.outcome, 'Rewards already applied');
});

test('A win below the next threshold keeps damage and does not grow stats', () => {
  const r = run('CoreWin', { experienceGrant: 32, crownsGrant: 45, party: { Kael: { level: 4, experience: 2, hp: 20 } } });
  assertFields(r.party.Kael, { level: 4, experience: 34, hp: 20, levelsGained: 0 });
});

test('Victory awards the caller-supplied experienceGrant and crownsGrant rather than fixed amounts', () => {
  const small = run('CoreWin', { experienceGrant: 6, crownsGrant: 8 });
  assert.equal(small.crowns, 8);
  for (const person of Object.values(small.party)) {
    assertFields(person, { level: 3, experience: 6, levelsGained: 0 });
  }
  const mid = run('CoreWin', { crowns: 100, experienceGrant: 24, crownsGrant: 22 });
  assert.equal(mid.crowns, 122);
  assertFields(mid.party.Kael, { level: 3, experience: 24, levelsGained: 0 });
  assertFields(mid.party.Lyra, { level: 4, experience: 0, levelsGained: 1 });
  const zero = run('CoreWin', { crowns: 10, experienceGrant: 0, crownsGrant: 0 });
  assert.equal(zero.crowns, 10);
  for (const person of Object.values(zero.party)) {
    assertFields(person, { level: 3, experience: 0, levelsGained: 0 });
  }
  const capped = run('CoreWin', { crowns: 65500, experienceGrant: 0, crownsGrant: 100 });
  assert.equal(capped.crowns, 65535);
});

for (const action of ['Fight', 'Skill', 'Defend', 'Item', 'Gem']) test(`Queue drops fallen Kael's ${action} without damage or spending`, () => {
  const r = run('CoreDequeue', { enemyHp: 58, potions: 3, party: { Kael: { hp: 0, mp: 8, phase: 2, gauge: 65535 } }, queue: [{ actor: 'Kael', action, item: 'Potion', target: 'Lyra' }] });
  assertFields(r, { enemyHp: 58, potions: 3, queueTail: 1, busy: 255 });
  assertFields(r.party.Kael, { mp: 8, phase: 0, gauge: 0 });
  assert.equal(r.outcome, 'Fallen ally');
});

test('Queue proceeds to the living actor after dropping a fallen entry', () => {
  const r = run(['CoreDequeue', 'CoreDequeue'], { party: { Kael: { hp: 0 } }, queue: [{ actor: 'Kael', action: 'Fight' }, { actor: 'Lyra', action: 'Fight' }] });
  assert.deepEqual([r.queueTail, r.busy, r.party.Lyra.phase, r.outcome], [2, 1, 3, 'success']);
});

test('Battle entry preserves the party and rollback restores damage, resources and inventory', () => {
  const r = run(['CoreBeginBattle', 'CoreItem', 'CoreRollback'], { party: { Lyra: { hp: 14, mp: 2 } }, potions: 3, selectedItem: 'Potion', target: 'Lyra', crowns: 90 });
  assert.deepEqual([r.party.Lyra.hp, r.party.Lyra.mp, r.potions, r.crowns], [14, 2, 3, 90]);
  assert.deepEqual(Object.values(r.party).map(p => p.experience), [0, 0, 0, 0]);
});

test('Rest fills HP and MP, revives fallen allies and preserves crowns, XP and equipment', () => {
  const fixture = { crowns: 90, party: { Kael: { hp: 0, mp: 0, experience: 7, maxHp: 51 }, Lyra: { hp: 14, mp: 1 } } };
  const before = run('CoreStatus', fixture);
  const r = run('CoreRest', fixture);
  for (const [name, p] of Object.entries(r.party)) {
    assert.equal(p.hp, p.maxHp);
    assert.equal(p.mp, p.maxMp);
    assert.deepEqual([p.experience, p.weapon, p.armor, p.level], [before.party[name].experience, before.party[name].weapon, before.party[name].armor, before.party[name].level]);
  }
  assert.equal(r.crowns, 90);
});

test('Item targeting compares HP fractions, skips fallen allies, and uses party order for ties', () => {
  const r = run('CoreChooseTarget', { selectedItem: 'Potion', party: { Kael: { hp: 0 }, Lyra: { hp: 20 }, Theron: { hp: 18 }, Mira: { hp: 19 } } });
  assert.equal(r.target, 1); // 20/43 < 18/35 < 19/38
  assert.equal(run('CoreChooseTarget', { selectedItem: 'Herb' }).target, 0);
});

test('Ether targeting compares MP fractions while excluding a fallen ally with empty MP', () => {
  const r = run('CoreChooseTarget', { selectedItem: 'Ether', party: { Kael: { hp: 0, mp: 0 }, Lyra: { mp: 4 }, Theron: { mp: 8 }, Mira: { mp: 12 } } });
  assert.equal(r.target, 2); // 8/28 < 4/12 < 12/30
});

test('A target search with everyone fallen refuses instead of selecting a corpse', () => {
  const r = run('CoreChooseTarget', { selectedItem: 'Potion', party: Object.fromEntries(['Kael', 'Lyra', 'Theron', 'Mira'].map(name => [name, { hp: 0 }])) });
  assert.equal(r.outcome, 'Fallen ally');
  assert.equal(r.target, 255);
});

test('Fight also refuses a fallen attacker at impact', () => {
  const r = run('CoreFight', { attacker: 'Kael', party: { Kael: { hp: 0 } }, enemyHp: 58 });
  assert.deepEqual([r.enemyHp, r.damageDealt], [58, 0]);
});

test('Fight uses changed RAM attack and never subtracts past zero HP', () => {
  const r = run('CoreFight', { attacker: 'Kael', party: { Kael: { attack: 22 } }, enemyHp: 10 });
  assert.deepEqual([r.enemyHp, r.damageDealt], [0, 10]);
  const min = run('CoreFight', { attacker: 'Kael', enemyDefense: 100, enemyHp: 58 });
  assert.deepEqual([min.enemyHp, min.damageDealt], [56, 2]);
});

test('Potion heals toward a grown RAM maximum rather than the starting character maximum', () => {
  const r = run('CoreItem', { selectedItem: 'Potion', target: 'Kael', potions: 2, party: { Kael: { hp: 40, maxHp: 60 } } });
  assert.deepEqual([r.party.Kael.hp, r.potions], [60, 1]);
});

test('Status reads the equipped armor defense and unequipping armor clears that defense', () => {
  assert.equal(run('CoreStatus', { attacker: 'Kael' }).statusDefense, 3);
  const r = run('CoreEquip', { attacker: 'Kael', slot: 'armor', equipment: 'sanctuary-scale' });
  assert.deepEqual([r.statusDefense, r.statusAttack], [10, 16]);
  assert.equal(run('CoreEquip', { attacker: 'Kael', slot: 'armor', equipment: 'none' }).statusDefense, 0);
});

test('Item targeting keeps word-sized HP fractions accurate when cross products exceed 65535', () => {
  const r = run('CoreChooseTarget', { selectedItem: 'Potion', party: {
    Kael: { hp: 10000, maxHp: 50000 }, Lyra: { hp: 10000, maxHp: 60000 },
    Theron: { hp: 9000, maxHp: 50000 }, Mira: { hp: 20000, maxHp: 60000 },
  } });
  assert.equal(r.target, 1);
});

test('Starting another battle permits its own reward without resetting existing growth', () => {
  const r = run(['CoreWin', 'CoreBeginBattle', 'CoreWin'], { experienceGrant: 32, crownsGrant: 45 });
  assert.equal(r.crowns, 90);
  assertFields(r.party.Kael, { level: 4, experience: 34, previousLevel: 4, previousExperience: 2, levelsGained: 0 });
  assertFields(r.party.Lyra, { level: 5, experience: 8, previousLevel: 4, previousExperience: 8, levelsGained: 1 });
  assertFields(r.party.Theron, { level: 4, experience: 22, previousLevel: 3, previousExperience: 32, levelsGained: 1 });
  assertFields(r.party.Mira, { level: 4, experience: 28, previousLevel: 3, previousExperience: 32, levelsGained: 1 });
});

test('An empty queue changes no actor resources; the enemy may still dequeue', () => {
  assert.equal(run('CoreDequeue').outcome, 'Queue empty');
  const r = run('CoreDequeue', { enemyHp: 58, queue: [{ actor: 'Enemy', action: 'Fight' }] });
  assert.deepEqual([r.busy, r.action, r.enemyHp, r.outcome], [4, 1, 58, 'success']);
});

test('Gear permissions and growth belong to the hero occupying a slot', () => {
  const fixture = { heroIds: [0, 4, 2, 3], attacker: 'Lyra', slot: 'weapon',
    party: { Lyra: { level: 2, weapon: 'starter-weapon', attack: 12 } } };
  const bram = run('CoreEquip', { ...fixture, equipment: 'ironbound-blade' });
  assert.equal(bram.outcome, 'success');
  assert.equal(bram.experienceNeeded, 20);
  assert.equal(run('CoreEquip', { ...fixture, equipment: 'wayfarer-sword' }).outcome, 'Invalid selection');
});
