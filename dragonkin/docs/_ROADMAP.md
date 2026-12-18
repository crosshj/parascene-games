# The Last Dragonkin — SNES development roadmap

See [working status](STATUS.md) for implemented features and verification notes.

**Next milestone — The First Awakening**

Start with Kael’s solo search for the lantern parts in the forest outside Veyrwood. Give players time to get to know him and learn combat before Theron joins. The Watchtower and Ember Wyrm awakening follow the village song. The player should be able to save, restart and use the unlocked ability in battle.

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

## 2. Remaining work

### A. Narrative events

Extend [spoken scenes](../src/scenes.asm) so new quests can be authored primarily as data. Use the [festival](../src/festival.asm) and [village song](../src/village-song.asm) as references for dialogue, choices, objectives and consequences.

Add operations as scenes need them, including encounter selection, actor movement, object changes, music, fades and warps. Validate references and compile compact SNES data with the existing Python packers.

### B. Encounter-driven battles

The [battle core](../src/battle-core.asm) uses Briarwolf-specific constants. The [battle menu](../src/battle-menu.asm) contains Briarwolf names, messages and combat values. Meanwhile, [pack_rules.py](../tools/pack_rules.py) already generates broader enemy tables. The [Watchtower Warden](../data/enemies/watchtower-warden.json) has a definition, but its speed is undefined.

Connect these pieces. An encounter ID should select enemy statistics, graphics, background, music, behavior, rewards, boss phases, and victory and defeat consequences. Validate required values such as ATB speed before enabling an encounter.

Make the forest encounter and the Warden use the same engine. Preserve the existing Briarwolf regression tests and add a boss that can be lost and retried. Use the [first battle plan](PLAN_battle.md), [battle menu plan](PLAN_battle_menu.md), [sprite constraints](battle-sprites.md), and [victory design](dragonkin-victory.html) alongside the implementation.

### C. Campaign persistence

Extend the [v4 diary](../src/town-save.asm) to record boss victories, the awakening, later chapter decisions and persistent world changes such as collected treasures. Define safe resume points beyond Kael's home. Preserve older saves and test invalid records, defeat, retry and reload after victory.

### D. From map editing to game authoring

The [map editor](../Readme.md) already handles terrain, tilesheets, objects, buildings and linked instances. Story maps use visual overrides while collision and warps come from the generator. An area can look correct in the editor and behave differently in play.

Extend the editor in this order, alongside scenes that need each feature.

1. Collision overlay and editing.
2. Spawn points and warp destinations.
3. Extend Veyrwood's landmark, NPC and interactive object placement to other maps.
4. Encounter triggers.
5. Story conditions and event references.
6. Quest and scene visualization.

Eventually, selecting the Old Well should reveal its interaction, available dialogue, required story conditions, destination and connected events. Keep the generator and editor in agreement about which data owns each property. We can keep producing the game while the editor grows.

## 3. Next milestone — The First Awakening

### First priority — Kael alone in the forest

The current town pickups and scripted Briarwolf fight let players finish *A Festival Mended* without leaving Veyrwood. The [first morning plan](veyrwood-morning-maps.html) sends Kael through the gate alone. The [prototype search rules](PROTOTYPE_dragonkin.md) place the parts at North Clearing, Lantern Grove and South Trail (tiles 6, 12 and 35).

1. Move the three pickups out of town. Use the existing Lantern Grove and establish North Clearing and South Trail as distinct, reachable sites. Update Bram’s directions and the Journal.
2. Give Kael brief reactions at familiar landmarks that reveal what the festival and the people back home mean to him.
3. Provide a simple field map showing the village gate, Kael’s position and broad search areas for missing parts. Leave the exact spots for the player to discover. Clear each hint as its part is found.
4. Introduce weaker enemies through [low-frequency random encounters on designated routes](PLAN_snes_port.md). Let solo Kael practice attacking, defending and healing between stretches of exploration. Keep town safe and remove the town battle requirement from Bram’s turn-in.
5. Update the [controller-only walkthrough](captures.md#walk-both-festival-quests-from-a-new-game). Verify that a mid-search save preserves collected parts and map hints, that all three parts can be found in any order, and that returning to Bram pays once, recruits Theron and opens the song quest.

**Playtest goal.** A new player can find the clearings using the map, learn combat without grinding and return home with a sense of who Kael is.

### After the solo search — The Watchtower and awakening

| Order | Work | Completion test |
|---:|---|---|
| 1 | Balance shop prices | Quest rewards give players a meaningful choice between supplies and upgrades. |
| 2 | Extend forest encounter selection to bosses | The same engine runs forest enemies and the Warden independently of the trigger. |
| 3 | Connect the Watchtower route and boss | The player can reach the Warden, lose, retry and win. Only victory advances the story. |
| 4 | Return to the elder and awaken Ember Wyrm | The player can use the newly unlocked command in a subsequent battle. |
| 5 | Extend the diary and automated walkthrough | A fresh game reaches the awakening through ordinary inputs. Continue preserves the unlock and prevents duplicate rewards. |
| 6 | Playtest the opening on a second emulator or hardware | Check pacing, navigation, audio, menu and rest interactions, difficulty and diary persistence. |

Defer additional standalone gameplay systems until this sequence works.

## 4. How the tools fit together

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

## 5. Roadmap through completion

Organize development around playable chapters. Build the supporting systems as each chapter needs them.

### Phase 1 — The First Awakening

Complete Kael’s solo forest search, the Watchtower route, Warden battle and persistent awakening described in section 3.

**Exit condition.** A player can complete the opening adventure, become stronger, unlock a dragon ability and retain that progress.

### Phase 2 — Before the Ashes

Give the player reasons to care about Veyrwood.

- Give villagers names, routines and relationships.
- Integrate existing village services into the opening.
- Complete the Lantern Festival.
- Recover the sanctuary seal.
- Defeat the Sanctuary Sentinel.
- Reveal Kael's mother's message.
- Introduce festival music and evening presentation.

Use farming, cooking, jobs, the calendar and home life in the story. Let the player help a baker, grow ingredients, deliver food and learn about the families who live there. When the invasion comes, the player understands what is being lost.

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
- Support multiple reserves and reserve selection before recruiting a sixth hero. Migrate existing party records.
- Expanded equipment, gem socketing and progression, and crafting.
- Expand bond consequences and Team Arts, and add campfire scenes.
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

## 6. What to defer

| Feature | Recommendation |
|---|---|
| Online Aetheryn | Defer until the single-player game has a complete chapter. |
| Additional continents | Keep the plans and generated foundations. Develop them when their stories are ready. |
| More farming complexity | Use the existing systems in authored quests first. |
| Full crafting economy | Balance the existing gear shops first. |
| Extensive gem fusion | Wait until equipment and basic gems work together. |
| Large recruitable cast | Establish the original four characters and their identities first. |
| Comprehensive editor rewrite | Extend the current editor as production demands. |
| Final artwork everywhere | Establish the chapter's gameplay and visual direction first. |
| Additional standalone tools | Prioritize tools that remove demonstrated content-production bottlenecks. |

Preserve the [online plan](PLAN_online.md) as an optional enhancement independent of the native single-player game. The browser emulator and shared-memory experiments give us a way to explore presence later.

## 7. Technical risks to address early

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

Several plans describe systems that have since been substantially implemented. Keep the existing plans as design history and subsystem references, including the [field menu and rest handoff](PLAN_field_menu_and_rest.md). Keep [STATUS.md](STATUS.md) current and add two references as the project grows.

| Proposed document | Purpose |
|---|---|
| `CAMPAIGN.md` | Required story beats, optional content, dependencies and chapter completion criteria. |
| `SYSTEMS.md` | Runtime architecture, state ownership, data formats, tools and hardware budgets. |

Update the relevant status and acceptance evidence with each completed system so future sessions have an accurate starting point.
