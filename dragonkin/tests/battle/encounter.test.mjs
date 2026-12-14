import assert from 'node:assert/strict';
import test from 'node:test';
import { playPeonEncounter, walkToPeon } from '../fixtures/battle/play-peon-encounter.mjs';
import { playGame } from '../fixtures/battle/play-game.mjs';
import { party, value } from '../fixtures/battle/game-state.mjs';

const phase = { charging: 0, ready: 1, queued: 2, executing: 3 };

test('ATB encounter runs from forest contact through victory and field return', () => {
  const { start, charging, ready, queued, enemyTurn, kaelTurn, recovery, victory, field } =
    playPeonEncounter({
      start:    { frames: 0,   fields: ['kaelHp', 'enemyHp', 'kaelGauge', 'kaelPhase'] },
      charging: { frames: 40,  fields: ['kaelGauge'] },
      ready:    { frames: 100, fields: ['kaelGauge', 'kaelPhase', 'menu'] },
      queued:   { frames: 160, fields: ['kaelPhase', 'enemyHp'] },
      enemyTurn: { frames: 190, fields: ['actor', 'kaelHp'] },
      kaelTurn: { frames: 220, fields: ['actor', 'kaelPhase', 'enemyHp'] },
      recovery: { frames: 260, fields: ['kaelPhase', 'kaelGauge', 'enemyHp'] },
      victory:  { frames: 520, fields: ['enemyHp', 'menu'] },
      field:    { frames: 1200, fields: ['battle', 'map', 'kaelHp', 'crowns', 'kaelExperience', 'kaelLevel', 'kaelMaxHp'] },
    });

  assert.equal(start.enemyHp, 58);
  assert.equal(start.kaelPhase, phase.charging);
  assert.ok(start.kaelGauge < charging.kaelGauge && charging.kaelGauge < ready.kaelGauge);
  assert.equal(ready.kaelGauge, 0xffff);
  assert.equal(ready.kaelPhase, phase.ready);
  assert.equal(ready.menu, 0); // Command menu
  assert.equal(queued.kaelPhase, phase.queued);
  assert.ok(queued.enemyHp < start.enemyHp);

  assert.equal(enemyTurn.actor, 4); // Wolf
  assert.ok(enemyTurn.kaelHp < start.kaelHp);
  assert.equal(kaelTurn.actor, 0); // Kael
  assert.equal(kaelTurn.kaelPhase, phase.executing);
  assert.ok(recovery.enemyHp < kaelTurn.enemyHp);
  assert.equal(recovery.kaelPhase, phase.charging);
  assert.ok(recovery.kaelGauge > 0 && recovery.kaelGauge < ready.kaelGauge);

  assert.equal(victory.enemyHp, 0);
  assert.equal(victory.menu, 7); // Victory banner
  assert.equal(field.battle, 0);
  assert.equal(field.map, 0); // Veyrwood forest
  assert.equal(field.kaelHp, enemyTurn.kaelHp + 3);
  assert.equal(field.crowns, 45);
  assert.equal(field.kaelExperience, 2);
  assert.equal(field.kaelLevel, 4);
  assert.equal(field.kaelMaxHp, 51);
});

test('A second peon battle starts and returns normally with cumulative rewards', () => {
  const attack = count => Array.from({ length: count }, () => ['press 3 a', 'pause 15']).flat();
  const approachMovedPeon = [[14, 23], [13, 23], [13, 22], [13, 21], [13, 20]]
    .map(([x, y]) => `goto ${x} ${y}`);
  const r = playGame({
    actions: [
      ...walkToPeon(), ...attack(20), 'pause 1500',
      ...approachMovedPeon, 'press 20 up', ...attack(100), 'pause 1800',
    ],
    until: ['btl_enemy', 58, 16],
    snapshots: { firstReturn: 1500, secondReturn: 3500 },
  });

  assert.equal(value(r.firstReturn, 'battle'), 0);
  assert.equal(party(r.firstReturn).crowns, 45);
  assert.equal(value(r.secondReturn, 'battle'), 0);
  assert.equal(value(r.secondReturn, 'btl_enemy', 2), 0);
  assert.equal(party(r.secondReturn).crowns, 90);
  assert.deepEqual(party(r.secondReturn).members.map(member => [member.level, member.experience]), [
    [4, 34], [5, 8], [4, 22], [4, 28],
  ]);
});
