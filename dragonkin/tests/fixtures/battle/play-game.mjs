import { captureParty } from './town.mjs';
import { buildRom } from './snes-runner.mjs';
import { address } from './game-state.mjs';

// Drive the actual ROM with controller input. Optional seeds establish fixtures
// before the action under test; expected results are never written to memory.
export function playGame({ actions, until = ['field_ui', 1], snapshots, seeds = [], holds = [] }) {
  const commands = ['frames 9000', ...actions,
    `until ${address(until[0]).toString(16)} u${until[2] || 8} ${until[1]}`,
    ...seeds, ...holds];
  const files = [];
  for (const [name, offset] of Object.entries(snapshots)) {
    const file = `${name}.bin`;
    commands.push(`dump until+${offset} wram 0 131072 ${file}`);
    files.push(file);
  }
  const result = captureParty(buildRom('dragonkin'), commands, files);
  return Object.fromEntries(Object.keys(snapshots).map(name => [name, result[`${name}.bin`]]));
}
