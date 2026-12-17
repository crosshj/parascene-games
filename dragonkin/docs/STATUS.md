# Dragonkin working status

Updated December 17, 2026. Use the [roadmap](_ROADMAP.md) for the larger plan. Its opening assessment describes the earlier baseline.

## Playable now

**A Festival Mended** connects Bram, three pickups, the Journal, a scripted Briarwolf fight, a one-time payout and three restored lanterns. See the [play instructions](../Readme.md). This is the first playable quest on the way to The First Awakening. The village song, Warden and awakening remain ahead.

* [Festival logic](../src/festival.asm) uses the field window and town menu. Positions live in [the town layout](../assets/veyrwood-town.json). The editor's Move tool and town packer share the same icons and coordinates. Dialogue and reward logic are still assembly.
* The south crate offers a scripted battle. The temporary forest enemy remains a repeatable combat fixture. Its victories do not advance this quest. Walking into enemies is optional for future designs. Town uses a fade because the Mode 7 transition has a 255-tile limit.
* The diary's former zero-filled byte at `$7F084F` holds wick, glass, frame, accepted, mended and guard victory in bits 0 through 5. Keep those meanings stable. The v1 record size and CRC coverage are unchanged. The standard ROM offers Continue when any slot validates. Loading from the title resumes outside Kael's home.
* The [capture tool](captures.md) can pass SRAM between emulator processes. From `dragonkin`, run `node --test tests/battle/festival.test.mjs` for the quest or `npm test` for all suites. Tests position the player at landmarks and use controller input for interactions. Cold-boot fixtures seed quest progress before writing a real diary slot.

## Next session

1. Play from the house without position shortcuts. Check navigation, Journal clues, controller feel, battle audio and lantern appearance. Verify diary persistence on another emulator or hardware.
2. Use Lio's Song Before Dawn as the second quest. Derive its availability from the mended bit. Extract shared dialogue, condition and reward data from these two quests as needed.
3. Generalize encounter selection before adding the Warden. Keep battle identity separate from how an encounter starts. Connect equipment and shop preparation, then award Ember Wyrm from the Warden victory.
