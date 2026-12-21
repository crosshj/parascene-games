# Dragonkin working status

Updated December 20, 2026. See the [roadmap](_ROADMAP.md) for the larger plan and the [play instructions](../Readme.md) for controls and locations. The story order for the SNES version, with a mark for each part that is in the game, is [CANONICAL_path.md](CANONICAL_path.md).

## Playable now

**Opening & dialogue** start a new game with Kael alone beside his bed inside his house, stepping through a three-page spoken scene before handing over movement. Spoken dialogue (`src/scenes.asm`, `DrawSpeech` in `src/window.asm`) uses a full-width 32×4 classic blue gradient box flush to the left/right edges (placed at bottom or top away from Kael), with speaker names, a downward continuation triangle (`▼`), and fresh button-press dismissal (no walk-away). Regular signs and the post-sleep notice keep the smaller 28×4 brown/gold popup with walk-away fade.

**A Festival Mended** connects Bram, three forest pickups, the Journal, a one-time payout and restored lanterns.

**Regional encounters** cover maps 0–15. Walking starts a fight from that map’s pool, and the battle picture follows the painted zone. Towns, interiors, Hunter’s Rest on Briarwild, and the Salt Yard on the Ashen Coast stay safe. Face a boss tile and press **A** or **B** to start an available fight. Later-era maps reuse earlier chapter enemies so their backgrounds can be playtested. Start → Map opens the [village](../assets/village-chart.png) or [forest](../assets/forest-chart.png) with a party pin outdoors and quest rings driven by the festival and song flags. The lantern parts are in the forest outside town.

**The Song Before Dawn** follows the order in [CANONICAL_path.md](CANONICAL_path.md). Lio’s conversation offers the choice between the keepers and the village. Both pay 90 crowns. Lyra gains two bond points for the keepers or each active hero gains one for the village.

**The Old Watchtower** opens after either song choice. The Warden guards the sigil that awakens Ember Wyrm. The answering song leads back to the elder and the request to find Bram.

**The Night the Lanterns Fell** plays from Bram through the escape to Thornpath. Two solo fights frame the evacuation choice. Mira or Lyra recalls it at the ridge. Dialogue, companion animations and cards carry the raid. Collecting all eight pieces opens the ridge. The village gate then leads to a separate ruined map.

**The regional path** runs from Thornpath through the Celestial Dragon awakening in the Silent Kingdom. Nine settlements use Veyrwood’s walls, a short main street and four services. Use the [journal and field markers](campaign.md) to follow the route. The maps, quest staging and encounter balance are a first pass.

## Party and saves

* **Story-driven party progression** follows [CANONICAL_path.md](CANONICAL_path.md): Kael starts solo (`party_count = 1`). Theron joins on lantern turn-in, Lyra joins on the north plateau before the wolf fight, and Mira joins after the elder's verse at the well (each sliding in beside Kael as he turns to face them). Bram joins the reserve after the bridge request. Battle ATB, targeting, victory XP, field menus, gear, and saves all handle 1–4 active heroes.
* [Switch](../src/formation.asm) exchanges the reserve with any companion from Party, preserves gear and progression, and checks for a conscious fighter. Status shows bonds. Only active fighters receive battle XP.
* [pack_rules.py](../tools/pack_rules.py) fixes twelve permanent character IDs. Five have playable combat data. Four active IDs map slot-based stats to portraits, battle poses, ATB speed, growth, skills, gear permissions and team partners. One reserve record holds the inactive hero.
* [Door signs](TILES.md) select inn, item and gear counters per building. Simple counters (inn, potion, herb) use the full-width blue speech prompt (`A Stay/Buy`, `B Leave`); [Equip](../src/gear.asm) and gear shops stay full-screen menus.
* [Diary v6](../src/town-save.asm) saves the map, facing and exact field coordinates and adds eight bytes for [campaign progress](campaign.md). CRC lengths are 107, 126, 139, 154, 162 and 170 bytes. Saves before v4 start with zero spares. Version 1 diaries call `LegacyCampaignInit` to preserve their pre-recruitment four-hero party. Versions 2–3 initialize the reserve and keep their saved `roster_mask`. Loading recounts `party_count` and restores the saved position. Versions 1–4 retain the current position, which is Kael’s home on title Continue. The standard ROM offers Continue when a slot validates.
* [Festival interactions](../src/festival.asm) and [song dialogue](../src/village-song.asm) share town input and [scenes.asm](../src/scenes.asm). The [town layout](../assets/veyrwood-town.json) drives locations, collision, editor icons and lantern placement. Check directional hints after moving landmarks.
* From dragonkin, run `node --test --test-concurrency=1 tests/battle/festival.test.mjs tests/battle/formation.test.mjs` or `npm test`. Fixtures position the player at landmarks. They exercise controller input, the bedside scene, both endings, cold boots, v1 through v3 migration and reserve exclusion from rewards.

## Next session

1. The [controller-only walkthrough](captures.md#walk-both-festival-quests-from-a-new-game) covers both quests from home through the village ending. Check pacing, audio, navigation and diary persistence by hand on a second emulator or hardware.
2. Balance shop prices against the opening quests. Playtest the regional route for walking distance, encounter pacing and dialogue.
3. Expand the single combat reserve record and add selection for the seven later recruits saved in the roster mask. Add their art, gear permissions, speed and skills. Keep stable IDs and migrate v4 saves. Check linker space before adding code to banks 0 and 1. Bank 26 holds formation and town logic.
4. Battle backgrounds to revisit:
   - Tower yard: keep the ruins. Redo the fighting-floor texture. Add sky detail such as clouds.
   - Tower archive: redo the fighting-floor texture.
   - Tower summit: none of the current options work. The floor is a raised dais with a dark front face in the play area. Need a flat floor that reaches the bottom of the playable area.
