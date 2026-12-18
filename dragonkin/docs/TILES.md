# Painting Veyrwood and larger maps

Start with **Fit** in the map editor. The whole width of the source sheet stays visible. Switch to 1× through 3× for details. Drag across adjacent cells to grab a rectangle. The readout gives the first tile ID, selection dimensions and sheet dimensions at the selected grid size. Picking the same pixels at 8 and 16 gives different IDs.

## Turn a house into a business

Place a linked FF1 cottage, choose a sign brush, then paint the square immediately above its door. The brush selects a native 16×16 FF1 tile. Picking that tile directly from the sheet works too. A sign belongs to one instance, so moving or cloning the cottage carries its service. Erase the sign in Tile mode to reveal the original building and restore its prior role. Keep Kael's starting house clear. Save the map and rebuild the ROM to play the change.

| Sign | FF1 ID | Service | Starting door approach |
| --- | --- | --- | --- |
| Sword | 67 or 28 | Ironbound Blade, 60 crowns | 8, 8 |
| Shield | 66 or 29 | Trailguard Mail, 45 crowns | 25, 8 |
| Orb | 56 | Herbs | 9, 13 |
| Bottle | 68 | Potions | 22, 13 |
| INN | 53 | Rest | — (unassigned) |

[Sign definitions](../assets/town-signs.json) bind art to roles. The [town packer](../tools/pack_veyrwood_town.py) draws the sign over the facade and emits the door role. The [interior builder](../tools/pack_town_interiors.py) furnishes the room. The [field packer](../tools/pack_story_field.py) emits the service for each map ID. Multiple buildings can offer the same service. A raw pasted picture of a house has no entrance. Use the linked building definitions.

## Tile review

| Source | Use | Watch for |
| --- | --- | --- |
| Puny World overworld | 27 × 65 cells at 16 px. The sample field stores tile ID and flips in a grid. | This is the best existing model for continuous terrain. The playable story regions use a separate pipeline. |
| Puny World town variant | Same dimensions. Town details also use a 54 × 130 grid at 8 px. | The two PNGs differ in pixel content. Keep the variant explicit until the changed cells are reconciled. |
| FF1 | 16 × 8 cells at 16 px. Assemble reusable buildings from 8 px parts. | Keep doors, footprints and signs on the placement. Editing shared art affects every use. |
| Generated region sheets | Inspect and patch packed 8 px art for existing story maps. | Packing can change the indices. Keep the revision check and regenerate after source edits. |

The town previously stored 800 separate terrain stamps and a blank FF1 grid. A sparse layer now stores those terrain cells once. Empty cells use -1. The ground image, ordered detail stamps, linked buildings, signs and festival overlays still compose in layers. New overlapping strokes can still accumulate. Repeated terrain painting and long undo histories are the next scaling risks. The editor currently snapshots the map for each stroke.

## Path to larger maps

1. Pick a canonical source sheet per environment. Keep its cell positions stable. Record exceptions as named variants. Separate collision, triggers and actors from the art so a palette edit cannot change a path.
2. Move repeated terrain edits into fixed-size grid chunks. Store changed cells for undo and keep sparse overlays for details. Draw visible chunks and invalidate only the changed ones. Prove this on adjoining sections with the same terrain brush across the boundary.
3. Convert source IDs to local graphics at build time. Report unique characters, palette occupancy and bank space per section in the editor. Veyrwood is 32 × 30 gameplay cells with 8 bpp graphics, up to 640 background characters and 160 background colors. Its current single-bank graphics transfer imposes a tighter limit. A 512-byte palette leaves room for at most 504 characters in an otherwise empty 32 KiB bank. Mode 7 transitions have their own 255-tile budget.
4. Start with existing map transitions. Test walking, returning, resuming a diary and entering battle on both sides of every seam. Add streaming only where continuous scrolling matters and the transfer fits the frame budget.

A large source sheet improves authoring immediately. Only the artwork needed for the current area has to reach the SNES.
