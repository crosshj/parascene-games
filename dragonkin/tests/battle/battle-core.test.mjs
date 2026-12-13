import assert from 'node:assert/strict';
import test from 'node:test';
import { runBattleRoutine } from '../fixtures/battle/run-battle-routine.mjs';

test('Fight baseline: a selected swing still lands when Kael has fallen by impact', () => {
  const result = runBattleRoutine('CoreFight', {
    attacker: 'Kael',
    kaelHp: 0,
    enemyHp: 40,
    damageRoll: 'normal',
  });

  assert.strictEqual(result.damageDealt, 14);
  assert.strictEqual(result.enemyHp, 26);
  assert.strictEqual(result.kaelHp, 0);
});

test('Potion restores 25 HP to Lyra and spends one Potion', () => {
  const result = runBattleRoutine('CoreItem', {
    lyraHp: 14,
    potions: 3,
    selectedItem: 'Potion',
    target: 'Lyra',
  });

  assert.strictEqual(result.lyraHp, 39);
  assert.strictEqual(result.potions, 2);
});

test('Victory adds 45 crowns and 32 shared XP to the existing totals', () => {
  const result = runBattleRoutine('CoreWin', {
    crowns: 240,
    sharedXp: 240,
  });

  assert.strictEqual(result.crowns, 285);
  assert.strictEqual(result.sharedXp, 272);
});
