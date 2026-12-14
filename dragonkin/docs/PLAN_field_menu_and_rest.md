# Field menu, victory growth, and rest

## Handoff notes

- This slice is implemented. See the checked items in [PLAN_field_menu.md](PLAN_field_menu.md); its remaining checks are the Windows Mesen `test_battle.lua` sprite/audio regression and player acceptance of the rebuilt ROM.
- The current automated coverage is `npm test` from `dragonkin/`. Rebuild both `build/dragonkin.sfc` and `build/dragonkin-dev.sfc` after any source edits.
- The unchecked battle-menu work is a separate backlog in [PLAN_battle_menu.md](PLAN_battle_menu.md), including command navigation, battle items/skills/gems/team arts/dragon actions, and run/boss behavior. Continue from that checklist only if taking on the next battle slice.
- The historical “Order of work” and “Acceptance” text below describes the original gate. The implementation status and checked lists above are the current record.

Hand this to the implementing agent. It is the design for one slice of the SNES ROM. The browser prototype in [PROTOTYPE_dragonkin.md](PROTOTYPE_dragonkin.md) is the rules reference. [dragonkin-roadmap.html](dragonkin-roadmap.html) is the priority. [dragonkin-victory.html](dragonkin-victory.html) is the victory screen. Where those three disagree, follow the rule in **Which source wins**.

## Order of work

The current fight is not in this shape yet. `HurtEnemy` subtracts hit points and then calls `DamageShow`. `LeaveFight` adds 32 experience and 45 crowns and starts the fade. [../tools/test_battle.lua](../tools/test_battle.lua) proves that whole ROM by counting frames and pressing buttons. The first job is to put today’s rules under the test, and to see the existing ROM still play, before any new rule.

1. **Bring the current core in line with the test.** Lift the current hit, item, and win writes out of [../src/battle-menu.asm](../src/battle-menu.asm) into the assembly unit. Leave the windows, the sprites, the ATB timing, and the fade where they are. The harness writes a fixture, calls one entry point, and stops. This cut keeps today’s results: a hit changes hit points, an item spends and heals, a win adds 32 experience and 45 crowns. The queued action of an ally who has already fallen still lands, because that is what the ROM does now.
2. **Test the core.** Run the test ROM. `capture.py` checks the party record the unit wrote. The run is green when those current results match.
3. **Verify the ROM still works.** Point `battle-menu.asm` at the same entry points. Run `test_battle.lua` on the game ROM. The fight, the banner, and the return to the field still happen. Frame numbers may move. The behavior those frames were checking must still hold.
4. **Stop for a manual check.** Tell the player the automated pair is green and how to boot the ROM. Ask them, with the words `Quick question`, to play the current fight and say whether it still feels right. Wait for that answer. New work starts only after they accept it.

New work starts only after step 4. Pack the data files. Add the queue drop, per-character experience, a level, equip, and rest to the unit. Update the expected bytes and run the test ROM again. Then the game ROM grows the victory window, the field menu, and the fade at Kael’s house, each one a call into that already-proven file, and `test_battle.lua` is run again for the picture.

When a fixture fails, check its expected result against the agreed rule. Fix the unit for an implementation error. Update expected bytes only for a corrected fixture or an agreed rule change. Rerun the test ROM before accepting the game ROM. A game-only patch to hit points, items, equipment, experience, or the queue is a failed step. Skills, gems, team arts, and the dragon call still write hit points beside the menu. Moving one of those into the unit is the same four steps: cut, test the core, verify the ROM, then stop for the player’s manual check.

## What this slice closes

Roadmap milestone 1, **Character progression**: attributes, a status menu, stored experience, level-ups, battle rewards, and a visible level-up. Milestone 2, **Attrition and recovery**: persistent HP and MP, and healing from the field menu. The rest beat from milestone 4, **Functional world**, without a building interior: leave the village, fight, come back, rest.

Shops, crafting, formation, and saving stay later milestones. Equipping is in this slice as data and as an assembly routine, because a weapon changes the next Fight. The field menu does not grow an equip screen. The test ROM equips by calling that routine.

## Which source wins

- **Experience is stored, and a win does not level the whole party.** The prototype’s win ([PROTOTYPE_dragonkin.md](PROTOTYPE_dragonkin.md), “A win”) announces 32 experience, does not store it, then gives every active character a level, a full heal, +3 max HP, +1 attack, and +4 MP. [PLAN_snes_port.md](PLAN_snes_port.md) (“Combat and Progression”) and [PLAN_battle_menu.md](PLAN_battle_menu.md) (“Run, loss, and victory”) reject that. Keep the 32 experience and 45 crowns. Apply a level only when that character’s own experience crosses the next threshold.
- **The victory screen is the HTML mock, not the current banner.** [dragonkin-victory.html](dragonkin-victory.html) (“Victory sequence”, “HUD behavior”, “Implementation considerations”): keep the battlefield and the party panel, close the command menu, turn the right-hand gauges into experience gauges, and step through messages in the top window. Rewards are applied once, before the animation. The animation is not the source of truth. The reward presentation plays through automatically. Attribute detail stays on the field status screen. The numbers in that mock (120 EXP, gauge lengths, timing) are illustrative. Use the amounts in this plan.
- **Items still cannot revive.** Prototype “Gems, equipment, crafting, and items”: Potion 25 HP, Herb 12 HP, Ether 12 MP, on a chosen living ally. Field use refuses 0 HP and refuses a full bar. One item is spent only on a successful use. Revive is rest, not an item.
- **Rest at Kael’s home is free and includes the fallen.** The prototype’s only rest is Hunter’s Rest in Briarwild, 20 crowns, active party HP and MP, no mention of a revive. That place is unchanged. Kael’s home is the village recovery for this slice: no fee, full HP and MP, fallen allies stand back up.
- **Personal defense stays unused in a fight.** Prototype “People”: armor defense is what a hit uses. The status screen shows the armor defense from the equipped armor file.
- **A fallen ally never acts.** Prototype “Combat”: the active party skips anyone at 0 HP. That includes a command already waiting in the queue. The ROM fills ATB only for the living (`AtbTick` calls `ActorAlive`), then `Dequeue` runs the stored action with no second check. If the ally falls before that action is taken, the action still lands. Discard it.

## What the ROM does today

- Party HP, MP, Potion, Herb, Ether, and crowns persist in high WRAM (`btl_hp` through `btl_gold` in [../src/main.asm](../src/main.asm)). `InitParty` in [../src/battle-menu.asm](../src/battle-menu.asm) fills them once, when `btl_init` is clear. `EnterStory` clears that flag. A later fight must not refill HP.
- Max HP, max MP, and attack are ROM tables (`MaxHp`, `MaxMp`, `AtkTab`), so a level cannot change them yet. Starting values match the prototype: Kael 48/18/12, Lyra 43/12/13, Theron 35/28/9, Mira 38/30/8. All four start at level 3.
- One shared `btl_xp` word starts at 0. `LeaveFight` on a win adds 45 crowns and 32 experience and does not change level, max HP, or current HP. A loss restores the pre-fight snapshot of HP, MP, and item counts.
- A win already dissolves the enemy, plays `PartyResultPose` in [../src/battle.asm](../src/battle.asm), and draws one top banner, `45 crowns` and `32 xp`, from `DrawBanner`. That banner is what this slice replaces.
- There is no field menu. Start is unused on the field. A or B in front of a sign opens it (`StoryTalk`).
- Veyrwood town is `build_veyrwood_town` in [../tools/pack_story_field.py](../tools/pack_story_field.py). Kael’s house is the solid `kael` cell at the north end of the north path. The opening spawn is the path tile one step south of it. The house has no warp and no sign. The south gate returns to the forest. The forest cottage enters the village. Do not add an interior map. [veyrwood-town-plan.html](veyrwood-town-plan.html) is the layout: “Kael’s house ends the north path.”

## Party record

Give each of the four characters their own level, experience, current HP, max HP, current MP, max MP, and attack, in the same high WRAM that already survives a field reload. Battle, the field menu, and rest all read that record.

- After the baseline playtest, move party initialization to new-game entry in `EnterStory`, before the first field input. Fill the four records from packed character data and set the initial inventory and crowns there. Battle entry takes the rollback snapshot of that existing party. Field reloads preserve it.
- Experience to reach the next level is `level * profile`. The opening profiles are fast 8 (Lyra), medium-fast 10 (Kael), medium-slow 12 (Mira), and slow 14 (Theron). At level 3 a 32-point win levels the fast and medium-fast profiles and leaves the other two short, with different remainders. These steps are the first-loop curves so the meters diverge on screen. They are not a final campaign curve.
- On a level: max HP +3, attack +1, current MP +4 up to max MP. Max MP does not grow. Defense does not grow. A living character’s current HP rises by 3, capped at the new max. A character at 0 HP stays at 0 HP. A level-up does not revive and does not fill the bar.
- More than one threshold in a single grant is legal. Apply each level, then keep the remainder.
- Fallen allies still receive the 32 experience. Reserve members do not exist in this ROM.

Battle damage, heals, and the hit formula must use the RAM max HP and the RAM attack. Fight and Status use the same attack calculation. Add the equipped weapon’s attack and 2 per Might level across the equipped weapon and armor sockets to personal attack. Read the fixed socket contents from packed equipment data.

## Victory sequence

When the enemy reaches 0 HP, retain each ally’s pre-reward level and experience for display, then apply crowns, experience, and any resulting levels immediately, once. Then present them.

```mermaid
flowchart TD
  win[Enemy HP reaches 0]
  apply[Add 45 crowns and 32 XP per ally]
  levels[Level each ally whose XP crossed]
  show[Top window and XP gauges]
  field[Fade back to the field]
  win --> apply --> levels --> show --> field
```

Follow the victory document’s order and HUD table:

1. The enemy is already gone. Close the command window. The lower left stays empty.
2. Keep `PartyResultPose` for the living party. Do not draw new celebration art.
3. The top window says `Earned 32 EXP!`
4. The right-hand gauges, which were ATB, now show each character’s experience toward the next level. They animate from the pre-reward value to the new value. Reuse the existing gauge drawing. A full gauge means the next level, not a ready turn.
5. Advance the whole party's XP meters together. When one or more reach a threshold on the same tick, hold those meters gold, show their new levels and raise an icon above each affected sprite. Wrap those meters together, then continue the remaining XP. The EXP banner stays visible until crowns.
6. The top window then says `Earned 45 crowns!`
7. After the crowns line has been readable for a timed hold, return automatically. All victory messages run to completion even under repeated button presses. Rewards are already applied on entry. The field restore is the one already in `LeaveFight` / `BattleRestore`. The peon still steps away and can be fought again.

No drop line in this slice. The current win does not grant an item, and this work does not add a drop table.

## Field menu

Start on the field opens it. The walk stops. A confirms. B backs up one level, and from the root list B or Start closes the menu and the walk resumes. Start does nothing while a sign is open, during battle, or during the rest fade.

The field picture is 8bpp mode 3 (`$2105` in [../src/main.asm](../src/main.asm)). Battle text is a BG2 tilemap because sprite letters blow the sprites-per-scanline limit ([PLAN_battle_menu.md](PLAN_battle_menu.md), “Where the ROM is”). Do not draw this menu with sprites. Open it as its own screen using the battle window tiles. On close, restore the field graphics, camera and player display. Extract the needed display work from `BattleReload`. Keep peon placement, encounter latch changes and field-song restart in the battle return path. Opening and closing the menu preserves the party, map, player position, facing, camera, peon position and music playback.

Two commands, in this order:

- **Item.** Potion, Herb, and Ether with counts. A count of zero stays on the list and cannot be spent. Confirming one moves the cursor onto the four characters. A Potion or Herb starts on the lowest HP fraction. An Ether starts on the lowest MP fraction. Refusing a fallen ally, a full ally, or a count of zero prints one reason and leaves the menu open: `None left`, `Already full`, or a fallen-ally line. A legal use spends one item and changes that character’s HP or MP. The amounts are the ones in the item files, which match the prototype: 25, 12, and 12.
- **Status.** One character at a time. Left and Right change character. Show the name, level, current and max HP, current and max MP, attack (personal attack plus the equipped weapon’s attack plus Might, the number Fight uses), armor defense from the equipped armor, experience as `current/needed`, the weapon name, the armor name, and the party’s crowns. Those names and numbers come from the character and equipment files. This screen does not change equipment.

Healing from a battle item, a field item, and rest should be one routine. The roadmap’s Effect row is that rule: the same HP and MP write, three callers. It is not a new status-effect system.

## Rest at Kael’s home

On the town map, facing the solid `kael` tile and pressing A starts rest. Have the map packer emit the coordinates of the town’s `kael` cell. On a fresh A press in town, call `FrontTile` and compare with that location before `StoryTalk` checks the sign count. Town has an empty sign list. Leave A/B sign handling intact elsewhere. Standing on the spawn tile and facing north is the case that must work. Walking onto the house is impossible. Do not add a warp, a sign, or an interior.

The screen fades out. At black, restore every active character to max HP and MP, including fallen allies. Fade back to the same tile, show the recovery message on the visible field, then dismiss it on a fresh A or B press before resuming movement. No crowns change. Resting at full health is allowed and still plays the fade and the line.

## Facts the build reads

When adding human-readable data files, make a best effort to capture every game object the reference mentions, including objects the current ROM never uses. Check prose as well as tables. If the reference only names an object, record what it gives and leave unknown details open. Gameplay implementation still follows the current milestone.

Handwritten stat tables in the ROM are not the source. The source is one UTF-8 JSON file per entity, pretty-printed, with words for keys. A person can read a file without a legend. The pack step loads those files and emits the tables the assembly reads. The game ROM and the test ROM include the same tables. A character, weapon, or enemy named in one file and missing from the folder fails the pack.

```text
dragonkin/data/characters/kael.json
dragonkin/data/equipment/hearthfang.json
dragonkin/data/items/potion.json
dragonkin/data/enemies/briarwolf.json
dragonkin/data/rules/advancement.json
```

**Characters.** One file for each companion in the prototype’s People table: Kael, Lyra, Theron, Mira, Bram, Oren, Seris, Rhydan, Pella, Nyx, Tavi, and Vesper. The file carries the id, name, race, role, the line the prototype uses for them, level, experience, current and max HP, current and max MP, personal attack, personal defense, the equipped weapon id, and the equipped armor id. The opening four use the starting row in that table. Bram and the seven who are not yet in the party use Starter Weapon and Travel Clothes, which is the prototype’s rule for a recruit who has nothing forged. The ROM still instances only Kael, Lyra, Theron, and Mira. The other files are data for the same loader.

**Equipment.** One file for each piece the prototype names: the eight starting pieces, Starter Weapon, Travel Clothes, Ironbound Blade, Wardenbreaker, Trailguard Mail, and Sanctuary Scale. The file carries the id, name, kind (weapon or armor), attack or defense bonus, socket count, the socket contents, the craft cost when the prototype lists one, and `usable_by`. `usable_by` is a list of character ids. A named starting weapon or armor lists only the character who starts with it. Hearthfang is Kael’s. Shared pieces list every character id, because the prototype never says otherwise. The field is how a later restriction is written down. It is not a guess filled in by code. Equipping a piece that does not list that character is refused and changes nothing.

**Items.** Potion, Herb, and Ether, with the field and battle amounts from the prototype (25, 12, and 12) and the rule that they cannot revive. The battle item command and the field menu read these amounts from the packed tables.

**Enemies.** One file for each enemy in the prototype’s combat tables, with name, HP, attack, defense, and speed. Boss phase lines can sit on the file as text. This slice’s test fight does not have to play those phases. The ROM’s peon fight is the Briarwolf file. Its HP, attack, and defense replace the numbers now baked into the battle code.

**Advancement.** `dragonkin/data/rules/advancement.json` holds the shared rule and the named growth profiles. Experience to the next level is the character's profile step times current level. A win grants 32 experience and 45 crowns. A level adds 3 max HP and 1 attack and 4 current MP up to max MP, and max MP and defense do not grow. Character files name a profile and hold the current level and experience. They do not each repeat the formula.

A Python pack step, beside `pack_story_field.py` in [../CMakeLists.txt](../CMakeLists.txt), writes the `.inc` tables the assembler includes, and it fails when an id does not resolve. That script only turns the JSON into bytes. It does not resolve a fight. Delete the handwritten copies of those numbers from `MaxHp`, `MaxMp`, `AtkTab`, `WpnTab`, and `MightTab` once the generated file is what the battle reads. The existing Python packers stay what they are: they pack pictures and maps.

## One battle implementation

The fight is already 65816. The test has to run that code. A second copy in C or Python would be a different game that happens to use the same numbers.

Put the rules in their own assembly unit: resolve the queue, apply a hit, use an item, equip and unequip, grant a win, apply a level, and rest the party. No BG, no sprites, no joypad, and no map in that unit. The game ROM includes that file only after the test ROM has passed it. The battle picture, the windows, and the ATB timing stay in `battle.asm` and `battle-menu.asm` and call the same entry points.

CMake also links a test ROM from that same unit plus a short harness. The harness has three jobs: write a fixture into the party record and the queue, call one core entry point, and stop. The core entry point is what changes HP, MP, items, equipment, experience, level, and the queue. The harness leaves those bytes alone after the call. [../tools/capture.py](../tools/capture.py) boots that ROM in the headless snes9x host and `--expect`s the party record the core wrote. The expected bytes live in the test. The checker compares them. It does not run a second damage formula, a second level rule, or a second equip check. A miss is a failed test. The test ROM has no field, no village, and no menu tiles.

A fallen ally never attacks, casts, defends, or spends an item. Before `Dequeue` runs a party slot, if that ally’s HP is 0, the core drops the action, clears that slot’s phase and gauge, and spends nothing. The command window stays closed and the gauge stays empty. The fixture puts Fight in the queue and sets that ally’s HP to 0. The core is what leaves the enemy’s HP unchanged.

## Out of this slice

Buying and selling, gems, fusion, crafting, formation, reserves, save and continue, Hunter’s Rest, an equip screen, and any new map. The menu has no rows for those. Magic and skills stay battle commands. The test ROM can still equip, by calling the same routine the game will call. Boss phase behavior stays data on the enemy file and is not a required fight in this slice.

## Documents

Write one status file while implementing, in the checkbox style of [PLAN_battle_menu.md](PLAN_battle_menu.md): `PLAN_field_menu.md`. It records the commands, the party record, the victory steps, and the rest interaction, and a box is checked only when it is true in the ROM. This plan is the design. Do not write a second design.

When the victory sequence replaces the banner, update the victory boxes in [PLAN_battle_menu.md](PLAN_battle_menu.md) so they describe stored experience, the gauge sequence, and a level only on a crossed threshold. Leave [PROTOTYPE_dragonkin.md](PROTOTYPE_dragonkin.md) as the description of the browser game.

The character, equipment, item, and enemy files are the facts. Do not copy them into another prose document.

Do not write these yet. They are the next docs, after this slice:

- A shop note for roadmap milestone 3: crowns already accumulate, and the prototype’s buy table is Potion 35, Herb 15, Ether 55.
- An equip-screen note for the field menu. The assembly routine already equips. The screen only has to call it and list `usable_by`.
- A save note for the SRAM slot in [PLAN_snes_port.md](PLAN_snes_port.md). The party record above is what that slot will have to keep.
- A formation note for the prototype’s four-active, reserve-swap rules. This ROM has no reserves.

## Acceptance

The first proof is today’s fight, cut into the unit. `capture.py` checks that the test ROM still applies a hit, an item, and 32 experience with 45 crowns. Then `test_battle.lua` checks that the game ROM still fights, shows the banner, and returns to the field. Then stop. The player plays that fight and accepts it before anything new is written. The lines below that add a queue drop, a level, equip, the menu, and rest are checked only after that acceptance. A later edit to the unit reopens the test ROM lines, and they are run again before the game ROM is accepted. Do not drive the desktop.

Build and test ROM:

- The build checks references before assembling either ROM. A packer test supplies an unknown id and expects the pack to fail.
- Kael can equip Hearthfang. Start Lyra with Starter Weapon and Leather Coat. Refusing Hearthfang preserves both her equipped weapon and her attack. Against Briarwolf (2 defense), with a noncritical hit each time, Lyra’s Fight deals 12 damage with Starter Weapon and 17 after equipping Wayfarer Sword with its level-1 Might.
- A Potion on a damaged living ally spends one and restores 25, capped at max. A fallen ally, a full ally, and a zero count each refuse without spending. The amounts come from the item files.
- A win adds 45 crowns and 32 experience to each of the four, including one at 0 HP. Fast and medium-fast allies at level 3 reach level 4. Medium-slow and slow allies stay at level 3 with 32 experience. A crossed level adds 3 max HP, 1 attack, and 4 current MP up to max. The ally at 0 HP stays at 0 HP.
- Exercise the level routine with medium-fast Kael at level 3 and 0 XP and a 72 XP grant. Expect level 5 with 2 XP remaining and two growth increments. The same grant on fast Lyra keeps 16 XP. Keep the standard victory grant at 32.
- A Fight already in the queue is dropped when that ally’s HP is set to 0 before it resolves. The enemy’s HP does not change. No MP and no item is spent.
- Calling rest sets every ally, including one at 0 HP, to full HP and full MP. No map is loaded.

ROM:

- Before the first fight, Start shows Item and Status. Exercise both root exits, B and Start. Check the same map, tile, facing, camera and peon position, with field music continuing. Check that first battle entry preserves the field party and inventory.
- Status shows level 3, the starting HP and MP, attack, armor defense, experience `0/24`, `0/30`, `0/42`, and `0/36` for Lyra, Kael, Theron, and Mira, the four weapon and armor names, and 0 crowns.
- Using a Potion on a damaged living ally spends one and restores 25, capped at max. A fallen ally, a full ally, and a zero count each refuse without spending.
- Win the peon fight. Crowns are 45. Lyra finishes at level 4 with 8 experience and Kael at level 4 with 2. Theron and Mira stay level 3 with 32 experience. A crossed level adds 3 max HP, 1 attack, and 4 current MP up to max. A character who fell in the fight is still at 0 HP.
- Run the first win twice from identical starting state. Let one sequence finish on its own and verify the EXP line, the meters advancing together, a level indicator only for a character who crosses on that tick, and the crowns line. In the other run, press A repeatedly and verify each message still plays. Compare the complete party and crown totals after returning to the field.
- A second win without a level-up still shows the experience and the crowns, and no level line.
- A loss does not add experience or crowns and does not keep the damage from that fight.
- From the forest, enter the village, face Kael’s house, press A. The screen fades, the rest line shows, and every character, including a fallen one, is at full HP and full MP. The recovery line is visible after the fade. Dismiss it and confirm the player is still on the same tile. Facing a neighboring tile and pressing A leaves HP and MP unchanged and plays no rest sequence.
