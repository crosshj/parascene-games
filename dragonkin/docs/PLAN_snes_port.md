# SNES Port Plan

## Current State
- Browser prototype is a large single-file RPG, version 0.24, with save format 22.
- Playable regions: Veyrwood, Briarwild, Old Watchtower, Ashen Coast, First Ember Memory Vault; later-era atlas entries are explicitly planned/locked.
- HTML starts with four active characters, a 7×7 tile map, location interactions, scripted quests, random encounters, and many browser-driven menus.
- Combat includes four-member turn order, Attack/Guard/Item/Technique actions, elemental and support gems, dragon forms, boss phases, rewards, growth, and retreat recovery.
- Progression includes recruitment, party selection, equipment, gem sockets/XP/fusion, crafting, shops, campfire scenes, story choices, bonds, and a lore/echo Chronicle.
- ROM currently has boot splashes, title screen, button prompt, and looping TAD music; it has no gameplay loop, gameplay assets, game state, or SRAM save.
- ROM build uses WLA-DX, LoROM, four 32 KiB banks, generated screen assets, and checksum/visual validation.

## Port Direction
- Treat the HTML as a content and mechanics reference, not a screen-by-screen specification.
- Aim for a compact, authored 16-bit JRPG campaign with a clear beginning, middle, and chapter payoff.
- Use classic Square-era conventions: tile-based exploration, character-led dialogue boxes, menu-driven turn combat, field transitions, memorable boss encounters, and concise story scenes.
- Replace browser tabs, canvas map, touch D-pad, localStorage, and free-form UI with controller-driven scenes and SNES menus.
- Preserve the emotional spine: Veyrwood festival, first attack, survivors’ escape, Kael’s awakening, and the question of preserving memory versus destroying the Engine.
- Make a coherent short game before attempting the HTML prototype’s full feature inventory or planned world map.
- Port mechanics only when they reinforce the campaign; simplify or cut systems that create menu/data burden without improving the play loop.

## Port Scope
- First unit of work is a complete playable loop, not a single-screen proof: bounded scrolling field map, a distinct town/sub-map, square-triggered encounter, battle completion, rewards and level-up, and town services.
- Use a small route map larger than one screen, with camera scrolling, collision, a specific encounter trigger square, and an exit into a compact town map; include a return route.
- Put recognizable NPC services in town: inn/rest and recovery, supply shop, equipment upgrade or weapon/armor shop, and a save point; interact through dialogue and concise menus.
- Make the loop testable from a fresh start: leave town, reach the marked encounter square, win, receive XP/currency/item, cross the level-up threshold, return to town, rest or buy/upgrade, then leave again with the change reflected in play.
- Treat this first loop as the technical and design foundation for the later Veyrwood chapter, using Dragonkin characters, setting, and one representative monster rather than generic placeholder content.
- First release target: complete Veyrwood opening through the fall of the village and escape into Briarwild.
- Opening sequence: village exploration and introductions, small errands/tutorials, first briarwolf battle, Lantern Festival scenes, mother’s promise, then the staged raid and evacuation choice.
- Include a short post-escape hub beat that demonstrates party recovery, quest tracking, and the next destination.
- Keep the first party to Kael, Lyra, Theron, and Mira; introduce Bram as an optional or story-joined reserve only if party management is ready.
- Keep one signature Kael dragon awakening as a story-linked battle command; defer additional forms until their encounter and balance hooks exist.
- Defer other regions, the seven-year timeskip, broad cast recruitment, extensive crafting, multi-family gem fusion, bond scene matrix, and full atlas.
- Define completion as a bootable ROM with title-to-game flow, a finishable authored opening chapter, battle and exploration loops, persistent progress, and a tested chapter ending.

## Core Game Loop
- Explore bounded tile maps that can span multiple screens; scroll the camera as the player moves and transition between route, town, interiors, and story sub-maps.
- Support map exits, collision, NPCs, treasure, scripted event squares, and fixed encounters; the first demonstration encounter must trigger from a specific tile.
- Use a town as a service hub with inn recovery, item supplies, equipment upgrades, and saving; shop/rest changes must update persistent party state.
- Use A to talk/interact, B to cancel, directional pad to move/menu-select, and Start for the main menu; document any alternate mappings.
- Use dialogue boxes with speaker names, paging, and explicit choice menus; keep text sized for readable SNES windows.
- Run field events as data-driven sequences: move actors, face, show dialogue, wait, set flags, fade, transfer map, and launch battle.
- Use fixed encounters for tutorial/story beats and low-frequency random encounters only in designated routes.
- Open a shared menu hub from the field for party status, items, equipment, formation, and save; town services and battle commands should use the same menu primitives.
- Make function and state correctness the early menu goal; visual polish can follow once navigation, targeting, rules, and state updates are dependable.

## Shared Menu Foundation
- Use a classic Square-era SNES RPG menu as the primary interaction and visual reference: compact framed windows, dark patterned/solid window fills, bright text, a distinct pointer cursor, nested command lists, and party/status panels arranged for quick scanning.
- Match the familiar flow and information hierarchy of games such as Final Fantasy IV–VI and Chrono Trigger: field command menu, party status at a glance, item list with quantities, equipment slot selection with before/after stats, and battle command windows beside party/enemy status.
- Copy established conventions heavily, but use Dragonkin names, iconography, colors, and typography; avoid browser-style tabs, cards, modern dashboard layouts, and oversized explanatory copy.
- Treat screenshots and observed interaction from selected Square SNES references as concrete acceptance references for menu spacing, cursor movement, window stacking, command order, confirmation, and cancel behavior.
- Build the menu controller, cursor, list window, detail window, confirm/cancel rules, and context stack before adding many services or battle commands.
- Reuse menu primitives in field, town, and battle while exposing only actions legal in the current context.
- Support party status views for every active and reserve member: current/max HP and MP, level and XP to next level, combat stats, equipment, and status ailments when introduced.
- Support item inventory with counts, usable-item filtering, target selection, and clear feedback for no stock, invalid target, full HP/MP, or effect applied.
- Allow out-of-battle consumables on eligible party members; define whether dead members can be revived and whether an item can be used while menus are open in each context.
- Support equipment inspection, equip, replace, unequip, and comparison of changed stats; prevent invalid slots and resolve replaced gear cleanly.
- Support party formation and active/reserve placement when reserve members are introduced; prevent an empty active party and define battle participation limits.
- Provide context-sensitive access: field Start menu for status/items/equipment/formation/save; town NPC menus for buying, selling or recovery; battle menu for combat actions and battle-legal items/equipment if allowed.
- Keep a consistent input contract: directional navigation, A confirm, B back/cancel, Start close where safe; prevent accidental menu closure during an unresolved choice or transaction.
- Define behavior for empty lists, insufficient funds, full inventory, invalid save data, and cancel at every submenu; all paths return to a valid parent state without losing cursor/state unexpectedly.
- Make purchases, use, equipment changes, formation changes, and saves atomic state updates with visible results and no partial deduction on failure.
- Keep item/equipment/character data separate from menu rendering so later crafting and additional gear rules plug into the same flows.

## Combat and Progression
- Implement party-versus-enemy turn-based combat with four active slots, clear actor/enemy status, target selection, damage feedback, and victory/defeat transitions. The menu design and the order of work are in PLAN_battle_menu.md. PLAN_battle.md is the first fight, and it stays in front of that menu.
- Start with Attack, Guard, Item, and one character-specific Technique command; add MP costs and elemental spell actions after the base turn loop is stable.
- Preserve character identity with a small, distinct command set rather than porting every browser technique verbatim.
- Use deterministic encounter and reward data; retain authored boss phases and one or two readable party-wide attacks.
- Tune HP, damage, recovery, XP, and currency around the short chapter; remove browser prototype’s arbitrary global level-up-on-every-win behavior.
- Use straightforward equipment slots and consumable inventory first; introduce gems as a focused relic/socket mechanic only after menus and persistence work.
- Make the first dragon awakening a battle-state change with visible duration/effect and a clear story unlock.

## Data and State Design
- Separate runtime state, authored content, and hardware/rendering code.
- Define compact tables for characters, enemies, attacks, items, equipment, maps, NPCs, dialogue, events, and encounter groups.
- Represent story progress with named byte flags and small enums; avoid carrying HTML’s nested object/save schema directly into 65816 memory.
- Store map collision and event triggers separately from tile art; give important landmarks stable IDs.
- Make event commands composable so story beats do not become giant assembly routines.
- Set explicit limits for party size, inventory stack counts, text length, event steps, map dimensions, and save payload.
- Keep future content data-compatible where useful, but do not reserve code and ROM space for uncommitted systems.

## SNES Architecture
- Replace the title-only main loop with scene states for title, field, dialogue, menu, battle, transition, and ending.
- Keep NMI work bounded: read controller state at frame cadence, update palettes/scroll/sprites, and transfer queued VRAM data safely during VBlank.
- Establish reusable field and battle tilemaps, font/window rendering, sprite animation, palette/fade routines, and map transition handling.
- Budget each scene against the actual four-bank LoROM layout; track code, graphics, maps, and music usage as content grows.
- Plan SRAM-backed save slots, checksum/version validation, new-game initialization, continue, and safe save points; configure header SRAM size and test emulator persistence.
- Keep TAD music integrated; add short scene-specific cues and sound effects after the basic event/audio interface is in place.
- Keep generated assets in the existing CMake pipeline and validate packed data sizes before link time.

## Production Order
- Define the first loop’s map footprints, camera bounds, tile size, encounter square, monster, XP threshold, drops, town layout, NPC dialogue, prices, and service effects.
- Implement scrolling map loading/rendering, player movement, collision, map exits, and controller interaction; verify route and town transitions.
- Add event-square dispatch and the fixed monster encounter; entering battle must suspend field state and returning must restore position, map, and camera.
- Implement the shared menu foundation early: navigation stack, status, item targeting/use, equipment comparison/change, formation rules, context filtering, and safe cancel/error paths.
- Use shared menu flows in field, town, and battle; stub missing services with minimal data rather than building separate one-off menus.
- Implement battle commands through the same menu primitives, then complete victory/defeat, rewards, XP accumulation, level-up stats/feedback, and recovery/retreat.
- Add inn, supply shop, equipment upgrade, and save/load as context-specific services on the shared menu foundation.
- Run the full fresh-start loop repeatedly in an emulator; tune its map readability, encounter difficulty, reward pacing, shop prices, and level-up timing.
- Use the finished loop to freeze conventions for map/event data, combat data, service menus, SRAM schema, and asset generation.
- Then audit and freeze the chapter-one story source; convert its required scenes, NPCs, raid beats, choices, and endpoint into an event flow and content inventory.
- Author the Veyrwood opening with the proven systems; add festival scenes and the staged raid as data-driven events and battles.
- Replace first-loop placeholder art with consistent Dragonkin tiles, sprites, portraits, and UI; prioritize legibility and expression.
- Add chapter music/SFX and polish transitions once the chapter can be completed; expand into Briarwild after the chapter workflow is repeatable.

## Productivity Workflow
- Keep the current HTML playable as the design reference until the ROM slice establishes what survives adaptation.
- For each feature, record its source behavior, SNES version, dependencies, memory cost, and acceptance condition in concise notes.
- Build one end-to-end slice at a time; avoid parallel development of disconnected menus and content.
- Use generated content tables and validators for maps, event references, dialogue bounds, IDs, and asset sizes.
- Add emulator screenshots or captures for field, dialogue, menus, battle, and transitions; inspect them at native resolution and enlarged pixels.
- Verify controller behavior, timing, audio, SRAM persistence, reset/continue, and edge cases in at least one accurate SNES emulator; test hardware if available.
- Keep each increment buildable and bootable; add a small check or ROM inspection for every new data format and state transition.
- Update Dragonkin docs and the port checklist with every completed system; do not treat a successful ROM link as a playable feature.

## Acceptance Milestones
- From a fresh start, player can move across a scrolling multi-screen route, collide with obstacles, trigger a monster encounter on its designated square, and enter a separate town map.
- Player can complete battle, return to the correct field position, receive currency/items/XP, cross a level threshold, and see the resulting stat increase.
- Town NPCs provide inn recovery, item purchases, equipment upgrades, and saving; paid services check affordability and persist their effects.
- Player can repeat the loop after returning to the route, and the chosen upgrade or supplies affect the next encounter.
- Shared menus can open in field, town, and battle contexts, display party status, use a potion on a valid target, equip or replace gear with correct stat changes, and return cleanly through every cancel path.
- Menu edge cases are handled consistently: empty inventory, no valid target, full HP/MP, insufficient funds, invalid equipment, and attempts to remove the last active party member.
- Title can start a new game and continue a valid save.
- Player can explore Veyrwood, collide with scenery, talk to key NPCs, and advance authored flags.
- Dialogue and choices render correctly with controller paging and cancellation rules.
- Tutorial battle can be won or lost, returns cleanly to the field, and applies the intended reward/progression.
- Chapter events can trigger the raid, play both required battles and evacuation choice, then reach the Briarwild endpoint.
- Save/load preserves chapter, map location or checkpoint, party stats, inventory, equipment, and story flags without corrupting invalid saves.
- Chapter is completable in an emulator from power-on with readable visuals, stable audio, and no softlocks.
- ROM, source data, generated assets, and build instructions agree on the playable scope and version.
