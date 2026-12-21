# Campaign and scene authoring

Edit [campaign.json](../data/story/campaign.json), [scenes.json](../data/story/scenes.json) and [dialogue.json](../data/story/dialogue.json). CMake runs [pack_story.py](../tools/pack_story.py) to build ROM tables. The [director](../src/campaign.asm) uses the existing speech, party sprite, battle and title card routines.

## Adding a story beat

1. Give the next milestone a permanent number in a gap. Higher numbers mean further progress. Keep existing numbers stable when adding content.
2. Pick the trigger. An interaction matches the map, faced tile and minimum position. Use `exact` for a one-time scene. Put the repeat interaction after it. The first match wins. Use a named landmark such as `FOREST_ELDER` or `FESTIVAL_BRAM` to follow map edits. Routes gate destinations. Boss rules gate the marker and encounter together.
3. Write dialogue pages. A page holds two lines of 26 cells separated by `|`. Prefix a page with `@MIRA ` to bring Mira out beside Kael and return her on dismissal. The speaker must have field art and be recruited. Active formation stays unchanged.
4. Write the scene. For example, the Warden victory runs the following commands.

```json
[{"milestone":"summit"}, {"say":"WardenVictoryText"}]
```

5. Add a journal entry and chart marker with matching end milestones. End bounds are exclusive. The chart has village and forest pages. Dungeon objectives point to the entrance.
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
| `walkTo` | Walk across a clear path to [x, y], horizontal first, then turn north. An `approach` boss replaces the manual marker and starts a scene when moving north into the specified row or beyond. |
| `move`, `camera` | Set player or camera origin to [x, y] in tiles. These are instant placements. |
| `pauseMusic`, `sound`, `wait`, `resumeMusic` | Cue an effect or hold field input for a timed beat. Wait values fit one byte. |
| `fadeOut`, `fadeIn` | Use the field fades. |
| `battle` | Start an encounter by ID. Resume after victory or stop on other outcomes. Boss victory scenes take precedence. |

## Diary v6

The 170-byte payload appends eight little-endian bytes to the old 162. The CRC covers all 170. Each slot is still 2 KiB. The last successful slot is remembered separately. Reading a diary leaves its record untouched until an explicit save.

| Payload offset | Meaning |
| --- | --- |
| 162 | 16-bit position. The current endpoint is 1400, Bram enlisted. |
| 164 | 32 decision bits. Bit 0 means village. After teaching, zero means keepers. |
| 168 | 16 local objective bits. During parts, bits 0–2 mean wick, glass and frame. |

The opening table projects position and bits into the original festival and song flags for rendering and gameplay. Keep those rows in ascending order. Future milestones go in the milestone list and scene data. Leave the opening table capped at teaching the song. The deprecated v1–v5 importer reads it in reverse and cannot infer Warden, sigil or well progress. Native v6 loads use the saved position directly.

The six [v5 fixtures](../tests/fixtures/campaign-v5/) came from the pre-change ROM through the game’s save confirmation routine. Tests position the player near landmarks and drive interactions with controller inputs. They compare the previous payload, both rewards, all three slots and the new quest milestones.
