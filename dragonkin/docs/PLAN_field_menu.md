# Field menu implementation status

## Baseline fight

- [x] The game and fixture ROMs share the Fight impact, queued item use, and victory reward routines. The game still handles the command windows, ATB timing, damage display, and fade.
- [x] Node tests check Fight at impact, Potion use, and shared victory rewards against WRAM from the emulated assembly. [Battle core tests](../tests/battle/battle-core.test.mjs)
- [x] The full-game test walks from town to the peon and checks ATB charging, readiness, queueing, party and enemy turns, the victory banner state, and the return to the forest with 45 crowns and 32 shared XP. [ATB encounter test](../tests/battle/encounter.test.mjs)
- [ ] Run the full Mesen battle regression with `test_battle.lua`.
- [ ] Player accepts the fight timing and feel.

Run the following commands in `dragonkin/`. Node owns the assertions. CMake builds the requested ROM with WLA DX. Both suites boot their ROM through the same Python capture tool and headless snes9x host on macOS.

| Command | Coverage | Build dependencies |
| --- | --- | --- |
| `npm run test:unit` | Three battle rules in isolation | 65816 assembler, linker, battle core, and test harness |
| `npm run test:encounter` | Full ATB encounter and field return | Playable ROM, including the asset packers and SPC700/TAD audio tools |
| `npm test` | Both suites | Both sets above |

The separate Mesen Lua regression checks sprite and audio timing on the Windows toolchain. For a manual playtest, open `build/dragonkin.sfc` from the repository root in a SNES emulator.

## After the baseline playtest

- [ ] The new-game party record holds each ally’s level, experience, HP, MP, maxima, attack, and equipment. Battle and field read the same record.
- [ ] A fallen actor’s queued action is discarded. Equipping a weapon changes Fight damage.
- [ ] A win grants crowns and personal experience once. The victory window shows EXP, gauge wraps and level messages, then crowns. A fresh A press skips to the same field return.
- [ ] Start opens Item and Status. Item spends one on a successful heal. Status shows the selected character’s progression and equipment. B and Start close the root menu and restore the field.
- [ ] A at Kael’s house fades the field, refills HP and MP including fallen allies, and shows the recovery line on return.
