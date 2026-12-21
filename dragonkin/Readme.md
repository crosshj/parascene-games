### The Last Dragonkin

### Forest encounters and map

Open **Start → Map**. Left or right switches between Veyrwood and the forest trails. A blue diamond marks your position outdoors on the current page. Gold rings pulse around quest destinations and disappear as you collect parts. **B** or **Start** returns to the menu.

Walk south through the village gate to encounter woodland enemies. Every overworld and dungeon map through the Architect’s Dominion uses its own wild pool and battle background. Towns, interiors, Hunter’s Rest, and the Salt Yard stay safe. Standing still and browsing the map are safe. Face a boss tile and press **A** or **B** to start that fight. Choose **Fight**, use the D-pad to change targets, then press **A** to attack. See the [enemy sheet guide](docs/battle-sprites.md) for art and formation dimensions.

### A Festival Mended

Find Bram beside the job board in Veyrwood. Face him and press **A** to talk. Accept with **A** or leave with **B**. Open **Start → Journal** to see the parts still missing. Collect the wick in Lantern Grove, the glass at the east lookout and the frame on the south trail outside town. Return to Bram for 90 crowns and two potions.

Use **Start → Save** to write a diary. The standard ROM offers **Continue** after the title when a valid slot exists. Choose a slot and confirm the load, or select **New Game** to leave existing saves untouched. The development ROM skips the title.

See [current status](docs/STATUS.md) and the [long-term roadmap](docs/_ROADMAP.md).

### Party switching

When a reserve is available, open **Start → Party** and select a companion. Check the incoming hero's level and HP, press **A** to exchange or **B** to cancel. Use the same command to bring the resting hero back into any companion slot. Kael leads the party. The last conscious fighter cannot leave the field for a fallen reserve.

The reserve keeps their HP, MP, level, XP and equipment. Active fighters earn battle XP. Each hero keeps their own bonds. Bram starts at level 2 with Hammer Blow. Team attacks require both partners in the active party.

### The Song Before Dawn

Talk to Lio in the square. Help Lyra fight the wolf on the north plateau, then speak to the elder at the old well in the forest. Return to Lio and choose who learns the song. Select with the D-pad, press **A** to commit or **B** to wait. Entrusting the song to the keepers earns Lyra two bond points. Teaching the village earns each active hero one. Both endings pay 90 crowns once. **Party → Status** shows the selected character's bond.

### The Old Watchtower

After teaching the song, take the northeast forest path. Approach the armored Warden to start the fight. After victory, walk through the arch to the summit and press **A** near the pulsing teal star. Kael gains Ember Wyrm. Follow the answering song south to the elder at the well. Return to Veyrwood and ask Bram about the bridge to recruit him into the reserve.

Save and prepare, then speak to Bram again to start **The Night the Lanterns Fell**. Defeat the Vanguard, choose Mira or Lyra with **Up/Down** and confirm with **A**. If you cancel, talk to Bram to choose again. Walk south across the bridge to face the Commander. Victory takes you to Thornpath in Briarwild. The road back stays closed until you have all eight key pieces.

### From Thornpath to the Silent Kingdom

Follow the **!** south of the Thornpath sign. Stand on the mark or face it and press **A**. Open **Start → Journal** for directions, key pieces, roster size and earned forms. In regional villages the buildings just inside the south gate are the weapon shop, inn, apothecary and armor shop, from left to right.

The first pass covers the eight key pieces, the return to ruined Veyrwood, the vault, Aetherion and the Dominion. The last event is the Celestial Dragon awakening. The opening five heroes remain the playable fighters. Later recruits and forms are recorded for future combat and loadout work.

### Shops and equipment

Enter a sword or shield house and face the counter. Press **A** to review and **A** again to buy. The Ironbound Blade costs 60 crowns and Trailguard Mail costs 45. Open **Start → Party → hero → Equip**. Use left/right for weapon or armor and up/down for spare items. Press **A** to apply, or choose **None** to remove gear. **B** returns. Worn items stay with their hero when switching. Spare items are shared.

The diary loads versions 1 through 6. All new saves use [v6](docs/campaign.md), including exact field position and campaign progress. Earlier ROMs cannot read v6.

### Map and tilesheet editor

Run the usual dev server with `npm --prefix web start` from the repository root. Open **Map editor** on the local Dragonkin page, or visit `/dragonkin/map-editor/` on the same port. Saves use Python 3 and the game’s packers.

Choose **Veyrwood town**, **Overworld field**, or **Veyrwood farm and garden**, select artwork in the left pane, then paint on the map. Veyrwood opens on the shared **FF1** atlas in 16×16 mode. Its cells preserve the original terrain and building arrangements. Switch to 8×8 to select individual quarters. Paint, pick, or erase individual 8×8 cells. Editing pixels in an atlas tile updates every placement of its ID. The town stores a sparse Puny terrain grid, detail stamps and linked buildings. The packer derives building footprints and doors from the placed houses. On the Puny sheet, drag to select a rectangular stamp. **Pick** copies an existing stamp or field tile, including field flips. **Erase** removes the top town stamp or restores field tile zero. Undo and redo operate on whole strokes.

Choose a sign brush and paint directly above a linked cottage door to set its service. See the [tile review and building guide](docs/TILES.md) for IDs, sources and scaling plans.

**Save map** runs the map packer checks and writes directly to `assets/veyrwood-town.json`, `assets/puny_example_usage/g1-map.json`, or `assets/veyrwood-farm.json`. A failed check leaves the edited map open for correction. Map dimensions and scripted town landmarks are fixed by the game.

**Edit pixels** opens the selected region of any listed sheet. Alt-click samples a color. **Save sheet** writes the source PNG immediately, independently of map undo. A sheet marked **browse** belongs to another asset set and can be inspected or pixel-edited.

**Build object** opens a layout grid for the selected sheet. Choose its dimensions, pick source tiles, and paint the cells. Empty cells leave the underlying map visible. Name and save the object to add it to that sheet’s object list, then click the map to place a copy. **Edit object** updates the shared definition in `assets/tile-objects.json` and every linked instance.

In Veyrwood, use **Move** to drag Bram, Lio, the elder, the training dummy or any festival crate. Each snaps to the 16-pixel grid and has a single placement. Keep the tile directly below each open. The packer checks reachability and generates interaction coordinates and lantern positions. Update Journal directions in `src/festival.asm` and `src/village-song.asm` if a prop moves to another landmark.

Veyrwood opens in **Move** mode. Drag a house to move it or Alt/Option-drag to clone it. Each town instance stores a definition ID and position. Undo reverses an entire drag. Veyrwood accepts objects from every sheet and supports picking or erasing a whole placement. The overworld field and farm also open in Move mode and save linked instances over a terrain grid. Farm plot positions drive planting, collision, and growth graphics. Leave a walkable cell beside each bed and keep the entrance clear. The eight-byte farm save area supports up to 32 growing plots.

The map picker includes the story regions, dungeons, and Veyrwood interiors emitted by the ROM build. **Overworld field** is the separate Puny World sample. In **Tile** mode, choose **8×8** or **16×16**, drag across a tilesheet, and choose **Make object from selection**. To capture an arrangement from a map, choose **Select**, drag over tiles from one sheet, then make the object. Name it and save it to the library. **Object** mode places, picks, moves, and clones complete instances.

Story sections and interiors use visual edits saved in `assets/story-map-edits.json`. Their palettes and tilesheets come from the game build. Gameplay collision and warps in these generated sections come from the story generator. Town, farm, and field use their native editable sources.
