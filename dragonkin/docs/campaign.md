# Campaign and scene authoring

Edit [campaign.json](../data/story/campaign.json), [scenes.json](../data/story/scenes.json) and [dialogue.json](../data/story/dialogue.json). CMake runs [pack_story.py](../tools/pack_story.py) to build ROM tables. The [director](../src/campaign.asm) uses the existing speech, party sprite, battle and title card routines.

## Adding a story beat

1. Give the next milestone a permanent number in a gap. Higher numbers mean further progress. Keep existing numbers stable when adding content.
2. Pick the trigger. An interaction matches the map, faced tile and minimum position. Use `exact` for a one-time scene. Put the repeat interaction after it. The first match wins. Use a named landmark such as `FOREST_ELDER` or `FESTIVAL_BRAM` to follow map edits. Routes gate destinations. The active story entry owns the field sprite and the encounter.
3. Write dialogue pages. A page holds two lines of 26 cells separated by `|`. Prefix a page with `@MIRA ` to bring Mira out beside Kael and return her on dismissal. The speaker must have field art and be recruited. Active formation stays unchanged.
4. Write the scene. For example, the Warden victory runs the following commands.

```json
[{"milestone":"summit"}, {"say":"WardenVictoryText"}]
```

5. Add a journal entry and chart marker with matching end milestones. End bounds are exclusive. Veyrwood retains its two painted pages. For regional steps the Map menu marks the active objective or the first exit toward it. Left and right cycle through local maps and World Routes. The build generates local maps from field collision and warps. Add new outdoor regions to WORLD in tools/pack_atlas.py and add non-warp connections in routes(). Routes show connectivity and do not check story gates.
6. Rebuild and test before and after the trigger, including a repeat visit and a cold boot. Run `node --test tests/battle/campaign.test.mjs` from the Dragonkin directory.

## Commands

| Command | Effect |
| --- | --- |
| `say`, `card` | Play named speech or a sequence in [cards.json](../data/story/cards.json). Use cards between fades. |
| `choice` | End with two [prompt page, destination scene] pairs. A accepts, B cancels. |
| `reward` | Give gold and bonds to a hero or the active party. A full purse redirects to the specified scene before any payout. Place this before recording the decision. |
| `milestone` | Advance and clear local objectives. Equal or earlier milestones preserve progress. |
| `decision`, `objective` | Set a permanent or local bit by zero-based index. |
| `ifDecision`, `ifObjective`, `goto` | Branch on [bit, scene] or jump to a scene by name. Avoid loops without an input or wait. |
| `stage` | Animate the current field subject with `meet`, `inspect`, `challenge` or `join`. Skips if the active map has no projected sprite. |
| `walkTo` | Walk across a clear path to [x, y], horizontal first, then turn north. An `approach` boss starts a scene when moving north into the specified row or beyond. |
| `move`, `camera` | Set player or camera origin to [x, y] in tiles. These are instant placements. |
| `pauseMusic`, `sound`, `wait`, `resumeMusic` | Cue an effect or hold field input for a timed beat. Wait values fit one byte. |
| `fadeOut`, `fadeIn` | Use the field fades. |
| `travel` | Fade to [map, x, y] on an outdoor map and resume the scene there. Use a clear landing tile. This scripted transfer bypasses walking gates. |
| `rest` | Restore HP and MP for the active party. |
| `battle` | Start a named formation such as `"watchtower-warden"`. Resume after victory or stop on other outcomes. Boss victory scenes take precedence. |

## Raid staging

- At 1400, talking to Bram starts `alarm`. Vanguard victory advances to 1420. Canceling the evacuation prompt leaves it available at Bram.
- Either choice moves the party to the near bank at 1450. The forest exit has a `challenge` with an exact milestone and scene. It intercepts the normal warp, backs Kael away and runs `commander`. Defeat leaves the challenge available.
- Victory advances to 1500. The scene recalls decision bit 1 at Thornpath. The north road requires `keyComplete`.
- Edit dialogue and pacing in the story JSON. The party recovers before fighting the `ashen-vanguard` and `ashen-commander` formations.

## Regional story and villages

[regions.json](../data/story/regions.json) lists objectives in play order. Each permanent `position` names the objective currently available. Its `at` value is [map, tile X, tile Y]. The same row drives the visible actor or object, A interaction, journal title and directions. A row with no target ends the route. Preserve existing positions when inserting new events.

- Give each location exactly one `actor`, `object` or `terrain`. For example, `"actor": "rhydan"` puts [Rhydan](../assets/field-subjects/rhydan.png) at the active cell. See [field actors](field-actors.md) for authoring and the [art checklist](field-art-backlog.md) for temporary copies.
- Use `pages` for dialogue and `card` for a named title. An `enemy` selects the complete [battle formation](../data/battle-formations.json) by name. The director restores the active party before the fight and runs `after` on victory.
- A `choice` holds a bit index and two prompt/reply pairs. Canceling keeps the current interaction available. Put choices on a separate step after combat.
- Completing a row advances to the next position. The packer derives key count, recruited hero bits and unlocked forms from completed rows. The journal displays totals. New members have no combat records yet.
- Declare travel requirements in [campaign.json](../data/story/campaign.json). Use the first position **after** the required event. At 4800 the ridge opens and the old village gate redirects to map 91. Visiting the square and examining the well unlock the chamber.

### Automatic staging

Press A as before. The build infers movement from the existing entry. A recruit can use the following fields alongside its journal and dialogue.

```json
{"id":"exile", "at":[2,13,8], "actor":"rhydan", "recruit":"rhydan"}
```

| Entry | Before speech | After speech |
| --- | --- | --- |
| `actor` | Kael lines up and the resident nods | The resident stays until progress changes |
| `object` | Kael lines up and the object rises briefly | Returns to its map cell |
| `actor` with `enemy` | Normal greeting | The opponent lunges and returns before the battle swirl |
| `recruit` | Normal greeting | The recruit steps behind Kael before the milestone updates the roster |
| `terrain` | Existing map behavior | Existing map behavior |

Override the opening with `"stage":"meet"` or `"stage":"inspect"`. Use `"stage":"none"` to disable all automatic movement for a row. Existing companion speech tags still handle party entrances and exits. A choice only runs the exit motion after an answer. The [regional compiler](../tools/pack_regions.py) owns these defaults. Other scripts can order the four director motions explicitly.

[Staging](../src/staging.asm) only moves the player for the first 16 frames, one collision-checked pixel at a time. It aims for a 20-pixel separation on the approach side. Obstructions leave Kael at the closest point reached. Use `walkTo` for longer authored paths. The sprite offsets are temporary and use the resident's existing graphics. The camera, input and saves need no scene-specific configuration.

### Village layout

[villages.json](../data/story/villages.json) defines the regional entrance and optional door positions for each village. Source coordinates refer to the upper left of a three-tile-wide facade in Veyrwood. The third value selects the shared counter interior. Door values are X positions on row 23. The inn uses the FF1 sign from `assets/town-signs.json` above its door. The walls, 32×30 footprint and south gate stay fixed. Exterior IDs are 46–54. The four service rooms per village have stable IDs 55–90 with independent returns. Never renumber saved maps.

After building the ROM, run `python3 tools/regional_walk.py` from dragonkin. It starts from a real post-raid diary, places Kael near objectives and exits, uses controller inputs for transitions and fights, and saves and reloads between batches. It checks progress, decisions, recruits, forms and the visible subject before each interaction and sprite positions during movement. Captures and intermediate diaries land in `build/regional-walk/`. Pass a checkpoint SRAM path to resume.

## Diary v6

The 170-byte payload appends eight little-endian bytes to the old 162. The CRC covers all 170. Each slot is still 2 KiB. The last successful slot is remembered separately. Reading a diary leaves its record untouched until an explicit save.

| Payload offset | Meaning |
| --- | --- |
| 162 | 16-bit position. The current endpoint is 5600, Celestial Dragon awakened. |
| 164 | 32 decision bits. Bit 0 means village. After teaching, zero means keepers. Bit 1 selects Lyra at the river, 2 delays telling the refuge, 3 protects Ilyan, 4 leaves the words with the families, and 5 entrusts Mira with the key. Interpret each bit only after its choice. |
| 168 | 16 local objective bits. During parts, bits 0–2 mean wick, glass and frame. |

The opening table projects position and bits into the original festival and song flags for rendering and gameplay. Keep those rows in ascending order. Future milestones go in the milestone list and scene data. Leave the opening table capped at teaching the song. The deprecated v1–v5 importer reads it in reverse and cannot infer Warden, sigil or well progress. Native v6 loads use the saved position directly.

The six [v5 fixtures](../tests/fixtures/campaign-v5/) came from the pre-change ROM through the game’s save confirmation routine. Tests position the player near landmarks and drive interactions with controller inputs. They compare the previous payload, both rewards, all three slots and the new quest milestones.

## Village signs

The village template centers the job-board graphic above the crossroads,
across columns 15 and 16 on row 22. Face either half and press A. The
story compiler inserts the name from `villages.json` into the greeting.
The sign is independent of the current quest and requires no milestone.
