import { readFileSync } from 'node:fs';
import { seed, address } from './game-state.mjs';
import { captureRom } from './snes-runner.mjs';

// Isolated field fixtures start outside after the three real speech pages.
// Move to the inside of the door, then use the normal exit warp.
export const leaveHome = ['hold 510 2 a', 'hold 515 2 a', 'hold 520 2 a',
  ...['player_x','player_y'].map((key,i) =>
    `seed 524 ${(address(key)+1).toString(16)} u16 ${[128,170][i]}`),
  'hold 526 8 down'];

// Existing combat/formation tests exercise a specific four-hero formation.
// Source personal records from the same generated tables as recruitment.
export function fullParty(frame = 535) {
  const rules = readFileSync(new URL('../../../build/rules.inc', import.meta.url), 'utf8');
  const commands = [seed(frame,'party_count',4),seed(frame,'roster_mask',15,2)];
  for (let i=1; i<4; i++) {
    commands.push(seed(frame,'active_ids',i,1,i));
    for (const field of ['hp','mp','max_hp','max_mp','attack','level','weapon','armor']) {
      const [, type, values] = rules.split('Initial_'+field+':')[1].match(/\.(dw|db) (.+)/);
      commands.push(seed(frame,'btl_'+field.replace('_',''),Number(values.split(',')[i]),type==='dw'?2:1,i));
    }
  }
  return commands;
}

export function captureTown(rom, commands, output, sram) {
  return captureRom(rom, sram ? commands : [...leaveHome, ...commands], output, sram);
}

export function captureParty(rom, commands, output, sram) {
  return captureTown(rom, sram ? commands : [...fullParty(), ...commands], output, sram);
}

// Select a fixed formation using the scripted fight path without quest rewards.
export function briarwolfFight(frame) {
  const rules = readFileSync(new URL('../../../build/rules.inc', import.meta.url), 'utf8');
  const id = Number(rules.match(/ENCOUNTER_BRIARWOLF (\d+)/)[1]);
  return [seed(frame, 'scripted_encounter', 2), seed(frame, 'scripted_fight', id),
    seed(frame, 'battle_time', 0), seed(frame, 'battle', 8), seed(frame, 'wood_roll', 112)];
}
