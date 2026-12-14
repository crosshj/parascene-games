# Field menu implementation status

## Baseline fight

- [x] Extract the legacy Fight, item, and victory writes into shared assembly and verify them in the test ROM.
- [x] Verify the full playable ATB encounter through field return in headless snes9x.
- [x] Player authorizes moving past the legacy baseline and implementing the new core.
- [ ] Run the separate Mesen sprite and audio regression with `test_battle.lua` on its supported toolchain.

## Data and core

- [x] JSON entity files supply the twelve characters, fourteen equipment pieces, three items, prototype enemies, advancement rules, and named gems and materials. Unknown enemy speeds remain unspecified. Briarwolf uses the existing ROM speed.
- [x] CMake packs and validates references before either ROM is assembled. Node tests supply unresolved character, equipment, gem, and material references and require rejection.
- [x] New-game entry initializes personal level, XP, current and maximum HP/MP, attack, and equipment before field input. Battle entry snapshots the existing party and does not refill it. Loss restores that snapshot.
- [x] Fight and Status share personal attack, weapon attack, and Might from both equipment slots. Armor defense comes from the equipped armor. Equip validates slot and character restrictions before changing equipment; id zero unequips.
- [x] Queue resolution discards fallen actors before dispatch, clears their phase and gauge, and spends no resources. Fight also checks its actor at impact.
- [x] Battle and field item callers share the core item routine. Potion, Herb, and Ether use packed amounts, refuse empty stock, fallen targets, and full bars, and spend only on success. The default target is the living ally with the lowest HP or MP fraction, with party order breaking ties.
- [x] The finishing hit immediately grants 45 crowns and 32 personal XP per ally, including fallen allies, once per battle. Store pre-reward level/XP and crossing counts for presentation. A second grant call preserves rewards and display origins.
- [x] Level thresholds use the character's growth profile times current level (fast 8, medium-fast 10, medium-slow 12, slow 14), permit multiple crossings, and retain the remainder. Each level grants 3 maximum HP, 1 personal attack, and 4 current MP capped at maximum. Living HP gains 3; fallen HP remains zero. Maximum MP and armor defense do not grow.
- [x] Rest shares the HP/MP effect routines, fills all four allies including fallen allies, and preserves crowns, progression, and equipment. It has no map or display dependency.
- [x] Readable Node tests execute these rules in the same assembly used by the playable ROM. The ATB encounter test now verifies personal progression and the level-up HP increase on field return.

The persistent layout and core call arguments are in [battle-core-ram.inc](../src/battle-core-ram.inc). Shared rules are in [battle-core.asm](../src/battle-core.asm). The test cases are in [battle-core.test.mjs](../tests/battle/battle-core.test.mjs) and [data.test.mjs](../tests/battle/data.test.mjs).

## Victory presentation

- [x] Replace the banner with EXP and crowns messages, XP gauges, steady gold meters at the threshold and simultaneous level indicators, while keeping the existing battlefield and result pose.
- [x] Animate from the stored pre-reward values to the already-applied results, including repeated threshold crossings.
- [x] Victory runs through the crowns hold before returning to the field, including when the player repeatedly presses A.
- [x] Compare complete party records before and after the reward presentation. Check that a second win below threshold has no level message.
- [x] Update the victory checklist in `PLAN_battle_menu.md` when this presentation is in the ROM.

Gold arrows rise together above everyone who crosses a threshold on the same tick. Each corresponding party row shows the new level.

## Field menu and rest interaction

The [Shared Menu Foundation](PLAN_snes_port.md#shared-menu-foundation) is the visual reference. Start opens a compact quick menu over the still-visible field (Party, Inventory, Map, Journal, Config, Save). Party opens a full-screen roster with Lv/HP columns and a gold total; selecting a character opens Status, Equip, Skills, Use Item, and Switch. Commands that are not built yet stay listed and muted.

- [x] Start opens the quick menu before the first fight. Walking stops; A confirms Party, B or Start closes the quick menu.
- [x] Party opens a tile-based roster with Pokémon-style HP bars (green >50%, yellow 21-50%, red ≤20%) and restores map, tile, facing, camera, peon position, and music when backing out to the quick menu or the field.
- [x] Use Item displays counts, applies to the character who opened the command, calls the tested item routine, and displays refusal reasons.
- [x] Status cycles with left/right, shows a chevron header with sprite/name/level, and omits crowns, B Back, and silver rules.
- [x] The map packer emits Kael's house coordinates. Fresh A facing the house starts the fade, calls rest at black, and returns to the same tile.
- [x] Display the recovery message after fading in, then wait for a fresh A or B before movement resumes. Neighboring tiles do not rest.

Run these commands in `dragonkin/`. Node owns assertions, CMake packs data and builds the requested ROM with WLA DX, and Python capture boots it in the headless snes9x host on macOS.

| Command | Coverage | Build dependencies |
| --- | --- | --- |
| `npm run test:unit` | Assembly rules and data-reference validation | Data packer, 65816 assembler/linker, core, harness |
| `npm run test:game` | ATB encounter, automatic victory sequence, field menu and rest | Playable ROM, asset packers, SPC700/TAD audio tools |
| `npm run test:encounter` | ATB encounter, a second battle in the same session, and field return with cumulative rewards | Playable ROM, asset packers, SPC700/TAD audio tools |
| `npm test` | Both suites | Both sets above |

`cmake --build build/core-tests --target check-battle-core` runs the same core and data tests through CMake. The distributed playable ROM is `../build/dragonkin.sfc` relative to `dragonkin/`. Both `dragonkin.sfc` and `dragonkin-dev.sfc` include the new core and presentation. Open Start for the quick menu, then Party for the roster; face north at the opening house and press A to rest.

The game tests cover automatic victory with repeated A presses and identical complete party records, held finishing input, two threshold crossings, a win without a level, loss rollback, and two peon battles in one emulator session with cumulative rewards. Menu tests cover both root exits, all four status records, item targeting and refusal, field changes surviving first battle entry, preserved world/music state, sign input, and rest including revival and recovery-message dismissal. They run the game ROM in the same host as the core tests. Explicit fixture seeds only establish starting WRAM; all effects come from the assembly.

Screenshots reviewed in `.output/field-menu-rest/` include the root, Status, item list/target/result, victory messages and gauges, and the house fade and visible recovery message.

- [ ] Player accepts the new menu, victory sequence, and rest interaction in the rebuilt ROM.
