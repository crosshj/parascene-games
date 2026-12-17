# The Last Dragonkin — SNES development roadmap

Review snapshot from December 17, 2026 at commit `6de390e`. The status and estimates below describe that revision. The sequence of work is a recommendation.

**Next milestone — The First Awakening**

Deliver a playable SNES adventure beginning in Kael's home, introducing Veyrwood and its people, restoring the festival lanterns, preparing the party, defeating the Watchtower Warden, and awakening the Ember Wyrm. Every meaningful change must survive saving and restarting the game.

Start with persistent story state, dialogue, and Bram's lantern quest. Then connect equipment, encounter selection, and the Warden. We have enough of the underlying RPG working to prioritize playable story progression. Each new system or tool should help us finish an adventure.

## 1. What we're making

The Last Dragonkin is a native SNES JRPG based on the [browser prototype](../browser-prototype/index.html), with the presentation, pacing, exploration, and combat conventions of a classic 16-bit RPG.

The prototype serves three purposes.

- A playable game design document.
- A repository of characters, mechanics, dialogue, and narrative.
- A reference implementation for gameplay rules and their interactions.

The SNES adaptation has creative freedom to improve those things. Active-time combat, stored experience, character-specific growth, explorable interiors, and a more interactive village already distinguish this version. Preserve the emotional thread from the festival and Kael's mother's promise through the escape and the question of whether freeing the world requires destroying the memories the Genesis Engine protects.

### Three finish lines

| Target | Definition of completion |
|---|---|
| First playable release | Veyrwood, the Lantern Festival, Kael's awakening, the fall of the village, evacuation, and arrival at the Briarwild refuge. |
| Complete prototype adaptation | Everything essential in browser version 0.24 through the First Ember Memory Vault and Ilyan Vey's story. |
| Complete Dragonkin | The wider Aetheryn campaign, later eras, seven-year timeskip, expanded cast, and resolution of the Genesis Engine conflict. |

The [SNES port plan](PLAN_snes_port.md) defines the first release. The [prototype rules](PROTOTYPE_dragonkin.md) and [story walkthrough](STORY_dragonkin.md) describe the second target. The third is a longer-term creative ambition. Its geography and narrative foundations exist, but the later campaign still needs to be written and designed.

Treat each finish line as a shippable milestone so we can release, learn, and improve along the way.

## 2. Where we are today

The original port plan describes a four-bank ROM with a title screen, music, and no gameplay. At the reviewed revision, the build is a **1 MiB ROM** with multiple interconnected gameplay systems. Several older plans still describe earlier stages of implementation.

### Verification

Running `npm test` from [dragonkin/](../) exercised isolated assembly routines, data validation, and emulated gameplay.

| Measurement | Result |
|---|---:|
| Automated tests | 70 |
| Passed | 70 |
| Failed | 0 |
| Skipped | 0 |
| Runtime | 129 seconds |

This review combined documentation, source inspection, generated build artifacts, and the automated suite. It did not include an independent manual playthrough, the Windows Mesen sprite/audio regression, or physical hardware verification. Player acceptance of the rebuilt menu, victory, and rest interactions remains open in the [field menu checklist](PLAN_field_menu.md).

### Subsystem assessment

“Established” means the foundation works. Content coverage, balance, polish, and release verification remain separate work.

| Subsystem | Status | Assessment |
|---|---|---|
| Native SNES engine | Established | 65816 assembly, WLA-DX, CMake/Ninja, ROM generation and validation. |
| Boot and presentation | Established | Studio splashes, title, transitions, music, development ROM. |
| Field exploration | Established | Scrolling, movement, collision, camera, doors, stairs, transitions and interactions. |
| World geography | Partial | Extensive generated geography exists. Most locations still need meaningful gameplay. |
| Veyrwood | Established | Functional town with buildings, interiors, services and interactive objects. |
| Battle engine | Established | ATB combat, encounter transitions, damage, victory, defeat and field restoration. |
| Battle variety | Partial | One principal working encounter. Multiple enemies and bosses need integration. |
| Character progression | Established | Individual XP, levels, growth profiles, stat increases and victory presentation. |
| Field menu | Partial | Party, status, HP/MP, item usage and navigation work. Additional commands remain. |
| Equipment | Partial | Data and tested stat-changing routines exist. Player-facing equipment management remains. |
| Inventory and economy | Partial | Currency, consumables, purchases, storage and rewards exist. The broader economy remains. |
| Farming and village life | Established | Garden, growth, shipping, cooking, storage, calendar and weather foundations. |
| Saving | Partial | Three diary records, SRAM, checksums and versioning. Campaign persistence and title Continue remain. |
| Quest systems | Partial | A town board job demonstrates acceptance, delivery and one-time rewards. |
| Narrative events | Major work remaining | Need reusable scenes, objectives, choices and consequences. |
| Dragon awakening | Partial | Battle command implementation exists. Story-driven unlocking remains. |
| Music and sound | Established | TAD integration, music and effects tooling, browser sound-test harness. |
| Content authoring | Partial | Strong map, tile, data and asset tooling. Story authoring is the biggest missing piece. |
| Testing and debugging | Established | Headless emulator, WRAM inspection, screenshots, scripted gameplay and regression tests. |
| Complete campaign | Major work remaining | The main narrative still needs to become a finishable experience. |

### What already works well

**RPG progression.** Explore → encounter an enemy → fight with the party → receive XP and crowns → level up → return to town → recover, purchase supplies and manage resources → explore again.

The [shared battle core](../src/battle-core.asm) and [tests](../tests/battle/) cover equipment restrictions, healing limits, fallen party members, experience thresholds, repeated rewards, battle rollback and party state preservation. These interactions become increasingly difficult to debug as an RPG grows. Preserve that coverage when adding new commands.

**Village life.** Veyrwood has functional doors and interiors, rest, purchases, growing crops, storage and refrigeration, cooking and eating, shipping and payment, seasons and weather, a job board, and diary saves. These give the player a chance to live in the village and get to know its families before the invasion.

**Production tools.** The reviewed build contained 48 generated story map files, including 30 Veyrwood room maps. The source contains 22 [enemy definitions](../data/enemies/) and 14 [equipment definitions](../data/equipment/). These counts measure available material. Each location, enemy, and item still needs its own gameplay integration and verification.

## 3. What is holding us back?

### A. Narrative events

Locations, battles, objects, menus, resources, and a story exist. We need a reusable way to connect them. Use Bram's lantern quest as the first example.

1. Talk to Bram and learn that three lantern parts are missing.
2. Receive an objective and explore to collect the parts.
3. Return to Bram. His dialogue responds to the player's progress.
4. Turn in the parts, receive the reward once, and restore the festival decorations.
5. Unlock the village song and advance the story.

Author this sequence primarily as data. Generalize the stateful interaction already demonstrated by the [town board](../src/town-services.asm). Each new quest should require progressively less assembly work.

The following is a proposed event vocabulary. Implement the subset needed for the first quest, then add operations as scenes require them.

| Operation | Purpose |
|---|---|
| `SAY` | Display dialogue with a speaker. |
| `CHOICE` | Present a decision. |
| `IF_FLAG` | Branch based on previous events. |
| `SET_FLAG` | Record a permanent change. |
| `GIVE_ITEM` | Grant an item. |
| `TAKE_ITEM` | Consume an item. |
| `SET_OBJECTIVE` | Update the current quest. |
| `START_BATTLE` | Launch a specified encounter. |
| `MOVE_ACTOR` | Stage a character. |
| `SET_OBJECT` | Change an object or its visibility. |
| `PLAY_MUSIC` | Change the scene's music. |
| `FADE` | Control presentation. |
| `WARP` | Transfer the party. |

Use the existing Python packing workflow to validate references and compile compact SNES data.

### B. Encounter-driven battles

The [battle core](../src/battle-core.asm) uses Briarwolf-specific constants. The [battle menu](../src/battle-menu.asm) contains Briarwolf names, messages and combat values. Meanwhile, [pack_rules.py](../tools/pack_rules.py) already generates broader enemy tables. The [Watchtower Warden](../data/enemies/watchtower-warden.json) has a definition, but its speed is undefined.

Connect these pieces. An encounter ID should select enemy statistics, graphics, background, music, behavior, rewards, boss phases, and victory and defeat consequences. Validate required values such as ATB speed before enabling an encounter.

Make the forest encounter and the Warden use the same engine. Preserve the existing Briarwolf regression tests and add a boss that can be lost and retried. Use the [first battle plan](PLAN_battle.md), [battle menu plan](PLAN_battle_menu.md), [sprite constraints](battle-sprites.md), and [victory design](dragonkin-victory.html) alongside the implementation.

### C. Campaign persistence

The [diary](../src/town-save.asm) already uses three 2 KiB records within 8 KiB of SRAM, with a version and checksum. Define the complete persistent game state and extend the format deliberately.

| State | Examples |
|---|---|
| Party | HP, MP, XP, levels, equipment, membership |
| Inventory | Items, quantities, currency, equipment ownership |
| World | Open doors, collected treasures, defeated enemies |
| Story | Chapter, quest stages, decisions, awakening |
| Location | Map and safe resume point |
| Village | Crops, storage, calendar, shipments, jobs |
| Relationships | Bonds, recruited characters, completed conversations |

Add New Game and Continue at the title. Test a meaningful story decision across save, power-off, and reload. Verify that the world reflects the decision and that invalid saves are handled safely.

### D. From map editing to game authoring

The [map editor](../Readme.md) already handles terrain, tilesheets, objects, buildings and linked instances. Story maps use visual overrides while collision and warps come from the generator. An area can look correct in the editor and behave differently in play.

Extend the editor in this order, alongside scenes that need each feature.

1. Collision overlay and editing.
2. Spawn points and warp destinations.
3. Named landmarks.
4. NPC placement.
5. Interactive objects.
6. Encounter triggers.
7. Story conditions and event references.
8. Quest and scene visualization.

Eventually, selecting the Old Well should reveal its interaction, available dialogue, required story conditions, destination and connected events. Keep the generator and editor in agreement about which data owns each property. We can keep producing the game while the editor grows.

## 4. Next milestone — The First Awakening

Make the opening playable from waking up in Veyrwood through defeating the Watchtower Warden and unlocking Ember Wyrm. This gives the player a miniature RPG adventure with a beginning, a climax and a tangible transformation unique to Dragonkin.

### Player experience

1. Start a new game.
2. Meet Kael and his companions, Lyra, Theron and Mira.
3. Learn about the Lantern Festival.
4. Speak with Bram.
5. Recover the missing lantern parts.
6. Encounter and defeat a Briarwolf.
7. Return to town and receive a reward.
8. Rest, buy supplies and equip an upgrade.
9. Speak with the elder at the well.
10. Travel to the Watchtower.
11. Defeat the Watchtower Warden.
12. Return to the elder and complete the awakening.
13. Use Ember Wyrm in a subsequent battle.
14. Save, restart, and continue with the awakening preserved.

### Implementation order

| Order | Work | Completion test |
|---:|---|---|
| 1 | Consolidate documentation and state definitions | The current ROM's behavior is recorded reliably. |
| 2 | Campaign flags, save extension, New Game and Continue | A world change survives a restart. |
| 3 | Dialogue, conditions and basic event execution | Bram remembers the player's progress. |
| 4 | Lantern quest and interactive pickups | Collect three parts and receive the reward exactly once. |
| 5 | Equipment screen and one purchasable upgrade | Buying and equipping a weapon changes battle damage. |
| 6 | Encounter definitions and battle dispatch | Two different enemies can be fought through the same engine. |
| 7 | Watchtower Warden and boss behavior | A distinct boss can be won, lost and retried. |
| 8 | Awakening and dragon command | Story progression unlocks Ember Wyrm. |
| 9 | Automated opening walkthrough | The whole sequence completes from a fresh game. |
| 10 | Player testing and balancing | The opening is understandable, enjoyable and stable. |

Defer additional standalone gameplay systems until this sequence works.

## 5. How the tools fit together

The intended production workflow combines the tools we already have with story authoring and chapter testing still to come.

```text
                   Browser prototype
             Story, mechanics, characters
                           |
                    Authored game data
          Characters, enemies, gear, quests
                           |
          +----------------+----------------+
          |                |                |
      Map editor       Story data       Audio tools
      Tilesheets       NPCs, flags      MML and SFX
      Buildings        Encounters       Sound test
      Collision        Objectives       TAD harness
          |                |                |
          +----------------+----------------+
                           |
                  Python asset packers
               Validation and compilation
                           |
                    CMake / WLA-DX
                           |
                +----------+----------+
                |                     |
            Release ROM             Dev ROM
                |                     |
                +----------+----------+
                           |
                 Automated game tests
            Headless emulator, WRAM, captures
                    and walkthroughs
                           |
                    Human playtesting
                           |
                   Release and feedback
```

| Tool | Current role | Future role |
|---|---|---|
| [Browser prototype](../browser-prototype/index.html) | Design and gameplay reference | Adapt each chapter and check intended story outcomes. |
| [Map editor](../tools/map_editor/) | Paint maps and manipulate shared artwork | Author playable locations and interactions. |
| [Tile object library](../assets/tile-objects.json) | Reusable structures and objects | Build towns, interiors, dungeons and regional architecture quickly. |
| [pack_story_field.py](../tools/pack_story_field.py) | Generate story maps and transitions | Compile validated locations, landmarks, events and encounter placements. |
| [pack_rules.py](../tools/pack_rules.py) | Compile RPG statistics and rules | Compile the complete gameplay database. |
| [Battle test harness](../tests/battle/) | Isolate and test combat calculations | Validate new enemies, equipment, abilities and balance. |
| [capture.py](../tools/capture.py) | Headless gameplay, screenshots and memory inspection | Automate chapter progression and regression tests. |
| [walkthrough.py](../tools/walkthrough.py) | Scripted exploration and showcase captures | Reproduce chapter walkthroughs and produce release footage. |
| [Mesen Lua](../tools/test_battle.lua) | Independent emulator verification | Check sprite, audio, timing and compatibility regressions. |
| [Browser sound test](PLAN_audio_player.md) | Audition songs and effects through the real driver | Develop and approve regional themes, battle music and story cues. |
| [World maps](aetheryn-fields.md) and [chapter PDFs](chapter-fields.pdf) | Geography and spatial planning | Plan chapter routes, progression gates and regional expansion. |
| [Browser emulator](../../web/game-pages.js) | Convenient ROM distribution | Playtest and release the same native game publicly. |

Maintain two kinds of walkthrough.

- **Showcase walkthroughs** produce attractive footage and can jump between interesting locations. The existing showcase uses shortcuts for this purpose.
- **Acceptance walkthroughs** start from power-on and use ordinary controller inputs to prove the player can reach everything and finish the game. Keep fixture writes, map jumps and other shortcuts out of these runs.

See the [macOS setup](development-macos.md), [capture commands](captures.md), [Windows and MesenCE workflow](development-windows.md), and [release instructions](releases.md). Rebuild both ROMs after source changes and exercise the full boot sequence on the release ROM.

## 6. Roadmap through completion

The [original roadmap](dragonkin-roadmap.html) identifies six useful milestones. Implementation has progressed in several of them at once.

| Original milestone | Assessment |
|---|---|
| Character progression | Substantially established. |
| Attrition and recovery | Core implemented. Encounter variety remains. |
| Economy and equipment | Partially implemented. |
| Functional world | Substantial progress beyond the original plan. |
| Narrative progression | Early foundations. |
| Mechanical depth | Some systems already implemented ahead of schedule. |

Organize future development around playable chapters. Build the supporting systems as each chapter needs them.

### Phase 1 — The First Awakening

Establish the complete gameplay and authoring foundation described in section 4. Connect campaign state, saving and Continue, dialogue and event commands, the lantern quest, equipment and upgrades, multiple encounter types, the Warden and Ember Wyrm.

**Exit condition.** A player can complete the opening adventure, become stronger, unlock a dragon ability and retain that progress.

### Phase 2 — Before the Ashes

Give the player reasons to care about Veyrwood.

- Give villagers names, routines and relationships.
- Integrate existing village services into the opening.
- Complete the Lantern Festival.
- Introduce Lio and the village song.
- Let the player choose whether the keepers carry the melody or the whole village learns it.
- Recover the sanctuary seal.
- Defeat the Sanctuary Sentinel.
- Reveal Kael's mother's message.
- Introduce festival music and evening presentation.

Use farming, cooking, jobs, the calendar and home life in the story. Let the player help a baker, grow ingredients, deliver food, repair lanterns and learn about the families who live there. When the invasion comes, the player understands what is being lost.

**Keep story time and calendar time separate.** The prototype depicts a specific festival morning and subsequent attack. The SNES game has a recurring calendar with seasons and weather. Let the player rest, farm and explore freely. A deliberate story action should advance the festival and raid so an ordinary night of rest cannot skip the festival or destroy the village prematurely.

### Phase 3 — The fall of Veyrwood

Complete the first public-facing chapter using the [First Road plan](first-road.pdf).

1. Interrupt the festival and sound the northern alarm.
2. Hold the square against the Ashen Vanguard.
3. Choose the sanctuary evacuation with Mira or the river path with Lyra.
4. Preserve that decision so the companion remembers it.
5. Fight the Ashen Commander at the bridge.
6. Escape across the ridge.
7. Arrive at Thornpath, recover and introduce the refuge.
8. Show the next objective, close the chapter and allow a save.

Reuse Veyrwood's geography with different world states.

| State | Presentation |
|---|---|
| Morning | Ordinary village life |
| Festival | Decorations, music, gatherings |
| Alarm | Soldiers, evacuation, blocked paths |
| Burning | Damage, altered lighting, fleeing villagers |
| Aftermath | Ruins, abandoned homes, surviving landmarks |

Coordinate these changes through the editor, object library, event system, audio system and map generation pipeline. Test both evacuation choices through the refuge and a reload.

**Release the first complete chapter here.** Verify a power-on playthrough, defeat and retry paths, readable visuals, stable audio, saved progress, and a clear ending without softlocks.

### Phase 4 — The First Road

Expand the opening into a sustained adventure.

1. Establish the Briarwild refuge and collect survivor testimonies.
2. Choose when to reveal Kael's mother's preparations.
3. Defeat the Ashen Tracker and recover Vaelor's field order.
4. Discover the First Ember Key.
5. Face the Severance Envoy and decide who keeps the key.
6. Open the First Ember Memory Vault.
7. Restore Memory, Mercy and Freedom, then defeat the Aethernal Memory Warden.
8. Complete Ilyan Vey's story, “The Witness Who Stayed,” and decide whether to publish or protect his testimony.

Bring the village systems into the refuge. Survivors need food, storage, shelter, jobs, supplies and recovery. Reuse the systems from Veyrwood to let the player help rebuild a community after the village falls.

### Phase 5 — Complete the prototype's breadth

Finish the remaining meaningful version 0.24 content.

- Ashen Coast, Drowned Memory, Tide Observatory and the Root-Crowned Gate.
- Optional quests and additional companions.
- Formation and reserve management.
- Expanded equipment, gem socketing and progression, and crafting.
- Character bonds, campfire scenes and Team Arts.
- Additional dragon forms.
- Chronicle and lore.

This is production order. Some side paths can be available before the raid in the finished game, as in the prototype. Bring features forward when the story benefits from them. Keep the first Veyrwood release achievable without requiring the whole feature inventory.

**Release the complete playable prototype adaptation here.**

### Phase 6 — Wider Aetheryn

Move into original campaign development beyond the playable prototype. Use the [Aetheryn fields document](aetheryn-fields.md), [geography](aetheryn-geography.pdf), and [wider world plan](wider-aetheryn.pdf) as the framework. Use the [world posters](world-posters.md) for visual direction. Their geography and labels conflict.

The seven-year timeskip creates opportunities for adult character designs, changed towns and environments, new political conflicts, expanded relationships, new travel methods, additional dragon abilities and consequences from earlier decisions.

By this stage, most work on a new region should involve authoring content. If every region still requires extensive engine changes, revisit the production tools before expanding further.

### Phase 7 — Completion and release

- Finish the Genesis Engine storyline.
- Resolve companion and faction arcs.
- Deliver meaningful consequences for major choices.
- Complete the ending and credits.
- Balance the entire game.
- Replace inconsistent temporary artwork.
- Verify asset licensing and provenance.
- Complete the soundtrack and sound effects.
- Validate save compatibility.
- Test complete playthroughs.
- Verify across emulators and physical hardware where available.
- Finalize distribution and release documentation.

## 7. What to defer

| Feature | Recommendation |
|---|---|
| Online Aetheryn | Defer until the single-player game has a complete chapter. |
| Additional continents | Keep the plans and generated foundations. Develop them when their stories are ready. |
| More farming complexity | Use the existing systems in authored quests first. |
| Full crafting economy | Introduce a meaningful upgrade path first. |
| Extensive gem fusion | Wait until equipment and basic gems work together. |
| Large recruitable cast | Establish the original four characters and their identities first. |
| Comprehensive editor rewrite | Extend the current editor as production demands. |
| Final artwork everywhere | Establish the chapter's gameplay and visual direction first. |
| Additional standalone tools | Prioritize tools that remove demonstrated content-production bottlenecks. |

Preserve the [online plan](PLAN_online.md) as an optional enhancement independent of the native single-player game. The browser emulator and shared-memory experiments give us a way to explore presence later.

## 8. Technical risks to address early

### ROM and hardware budgets

The ROM has already grown substantially beyond the original four-bank plan. Add a generated build report to track the cost of each chapter.

- Used and free space by ROM bank.
- Graphics and music storage.
- Map and event data.
- WRAM and SRAM allocation.
- VRAM and palette usage per scene.
- Sprite usage.
- Maximum frame and VBlank workload.

Follow the [asset strategy](PLAN_assets_strategy.md) and [conversion rules](assets.md) as content grows. Keep native hardware constraints visible during production.

### Prototype bugs becoming permanent game rules

The [prototype documentation](PROTOTYPE_dragonkin.md) identifies bosses that become impossible to retry after a loss because the quest state changes before victory. Commit permanent progression on victory and preserve a retry path after defeat.

Test every authored SNES boss for victory, defeat, retry, saving before the encounter, loading after victory and preventing duplicate rewards.

### Gameplay data and graphics becoming coupled

Give characters, enemies, buildings and quests stable identities independent of their current tile or sprite. Replacing artwork should leave gameplay logic, maps and event references intact.

### Documentation drift

Several plans describe systems that have since been substantially implemented. Keep the existing plans as design history and subsystem references, including the [field menu and rest handoff](PLAN_field_menu_and_rest.md). Maintain three small living documents as the project grows.

| Proposed document | Purpose |
|---|---|
| `STATUS.md` | What works, what is partial, what comes next and what has been verified. |
| `CAMPAIGN.md` | Required story beats, optional content, dependencies and chapter completion criteria. |
| `SYSTEMS.md` | Runtime architecture, state ownership, data formats, tools and hardware budgets. |

Update the relevant status and acceptance evidence with each completed system so future sessions have an accurate starting point.

## 9. How far along are we?

These are rough engineering judgments at the review revision. They are independent estimates of maturity, with no exhaustive task inventory or schedule behind them. Content production, writing, balancing, art and integration still account for a substantial amount of work.

| Area | Estimated maturity |
|---|---:|
| Underlying SNES technology | 75–85% |
| Development and testing infrastructure | 70–80% |
| Core RPG gameplay systems | 50–65% |
| World and content authoring tools | 45–60% |
| First complete playable chapter | 25–35% |
| Full playable prototype adaptation | 10–20% |
| Entire envisioned campaign | Too early to estimate reliably |

## 10. Immediate recommendation

Prioritize **The First Awakening**. Begin with persistent story state, dialogue, and Bram's lantern quest. Let a player accept the quest, collect a part, save, restart, and hear Bram acknowledge the progress. Complete the turn-in once, restore the decorations, and verify the change survives another reload.

Then connect the equipment upgrade, encounter selection, the Watchtower Warden, and the Ember Wyrm unlock. Prove the full experience through ordinary controller play.

We've built enough machinery to develop Dragonkin through its adventures, characters and consequences. Veyrwood already has a life of its own. Give the player a home worth remembering before we take it away.
