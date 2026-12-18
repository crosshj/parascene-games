import { captureParty } from './town.mjs';
import { buildRom } from './snes-runner.mjs';

// These are read-only observations of the game ROM, relative to battle initialization.
const memory = {
  kaelHp: '7f0200 u16', enemyHp: '7f022a u16', kaelGauge: '7f04d0 u16',
  kaelPhase: '7f0501 u8', actor: '7f04ff u8', menu: '7f0220 u8',
  crowns: '7f0210 u16', kaelExperience: '7f0704 u16', kaelLevel: '7f0700 u8', kaelMaxHp: '7f070c u16', battle: '7e0120 u8', map: '7e0042 u8',
};

export function walkToPeon() {
  const inputs = ['pause 120'];
  // The rebuilt village has cottages along its north lane. Follow the open
  // path around them to the south gate instead of the old straight column.
  inputs.push('goto 3 4');
  for (let x = 4; x <= 15; x++) inputs.push(`goto ${x} 4`);
  for (let y = 5; y <= 28; y++) inputs.push(`goto 15 ${y}`);
  inputs.push('press 30 down', 'warp 0', 'pause 200');
  // Walk from the cottage around the trees to the peon.
  for (const [x, y] of [[7, 16], [7, 17], [7, 18], [11, 18], [11, 23], [14, 23]]) {
    inputs.push(`goto ${x} ${y}`);
  }
  inputs.push('press 80 right', 'pause 120');
  return inputs;
}

export function playPeonEncounter(checkpoints) {
  const inputs = ['frames 6000', ...walkToPeon()];
  for (let i = 0; i < 40; i++) inputs.push('press 3 a', 'pause 15');
  inputs.push('pause 500', 'until 7f022a u16 58');

  for (const { frames, fields } of Object.values(checkpoints)) {
    for (const field of fields) inputs.push(`watch until+${frames} ${field} ${memory[field]}`);
  }

  const report = JSON.parse(captureParty(buildRom('dragonkin'), inputs));
  return Object.fromEntries(Object.entries(checkpoints).map(([name, { frames }]) => {
    const frame = report.until_frame + frames;
    const sample = report.samples.find(sample => sample.frame === frame);
    return [name, sample.watches];
  }));
}
