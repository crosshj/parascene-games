# Field actors and speech

Use the elder for a permanent resident and Lyra or the wolf for a conditional one.
The well is fixed terrain. The packer stamps it on BG1 and marks its cell solid.

## Add a campaign interaction

Give the existing story entry a cell and one subject. The following fragments show three independent entries.

```json
[
  {"id": "exile", "at": [2, 13, 8], "actor": "rhydan"},
  {"id": "note", "at": [2, 21, 16], "object": "sanctuary-note"},
  {"id": "rim", "at": [0, 18, 21], "terrain": "old-well"}
]
```

- **Actor** blocks movement. When someone appears on the player's feet, collision starts once the player steps clear.
- **Object** allows walking over the cell. Press A facing it or standing on it.
- **Terrain** uses the existing map art and collision. The name documents what the cell represents. No sprite file is loaded.

For each actor or object, put a 16×16 transparent PNG with that name in [assets/field-subjects](../assets/field-subjects/). Use lowercase names with hyphens. Give each identity its own file even when copying a placeholder. Reuse that file when the same character returns. Track temporary copies in the [art checklist](field-art-backlog.md). Rebuild with `cmake --build build --target dragonkin`. Alpha below 128 becomes transparent. Other pixels use the nearest of the 15 visible colors in OBJ palette 6. Identical encoded images share a single 128-byte ROM frame.

### Reusing the slot in another game

[pack_field_subjects.py](../tools/pack_field_subjects.py) takes entries, an art folder and one 32-byte SNES palette. It returns bindings by entry ID and a single bank of graphics. [pack_regions.py](../tools/pack_regions.py) and [regions.asm](../src/regions.asm) connect these to Dragonkin progression. Another game can supply its own selection logic. Only one subject is active at a time.

[Field subject rendering](../src/field-subject.asm) reads the projected map, cell, CHR address and solidity. Supply a zero address to hide it. Clear `subject_blocking` on selection and invalidate `subject_loaded` on graphics reload. Call `DrawSubject` in the resident pass before `resident_end`, `SubjectSolid` during open-cell collision and `FlushFieldSubject` during VBlank. Capturing residents keeps the sprite in Mode 7 transitions. Reserve nine extra capture tiles and one large OBJ. Dragonkin dedicates OBJ 66 to the elder on map 0 and to tower art on map 1, so the regional packer rejects sprites there.

## Add a resident

1. Choose a map and cell. Define its coordinates once. For Veyrwood, the packer
   exports the elder's coordinates and `plateau-wolf.asm` defines the plateau cells.
2. Write one presence predicate that checks the map and persistent quest flags.
   Use it for drawing, interaction and collision. Permanent obstacles can use
   the packed collision map. Check conditional ones in `StoryColOpen`.
3. Allocate a 16×16 OBJ name and palette for the map. Its four 8×8 pieces use
   names n, n+1, n+16 and n+17 in the same OBJ page. Upload the two strips
   during forced blank in `LoadStoryMap`. Check the field return after battle.
4. In the map's drawing routine, use `FieldActor x, y, name, attributes`.
   It accepts tile coordinates, projects through the camera, clips all four
   edges and updates both OAM tables. Call with A8 and X/Y16. It clobbers
   A, X, Y and scratch $82–$8A. The caller selects visibility and facing.
5. Open speech with `SceneOpen`. A resident stays in its world slot.
   Reserve `SceneEntrance` for someone actually walking into the scene.
6. Capture the new scene with the heaviest nearby overlay and markers. Check
   both dialogue positions, camera edges, victory, returning and reloading.
   Run `node --test tests/battle/field-actors.test.mjs` from dragonkin.

## Field resource ownership

Mode 3 uses BG1 for the scrolling 8bpp field. Its map occupies VRAM words
$0000–$0FFF, graphics $1000–$5FFF, and OBJ starts at $6000. Speech uses
the existing OBJ font. The battle display reloads its own graphics.

| Field OBJ names | Owner |
| --- | --- |
| 0–31 | Walker |
| 32–63 | Region lettering and marker glyphs |
| 64, 66, 68 plus their three companion tiles each | Wolf, elder, Lyra on map 0. Tower art on map 1. Active subject at 66 elsewhere |
| 70–77 and 86–93 | Paired speech borders and left corners |
| 78–79 and 94–95 | Scripted guest |
| 96 onward | Digits, window art, text, dissolve frames and marker backdrop |

The forest reserves CGRAM $90–$9F for party sprites. The packer permutes
shared indices and colors together, including animation and Mode 7 pixels.
It checks the forest terrain, crates and water against that reservation.
Other maps can use those colors for terrain. Extend the packer's checked
set before assigning OBJ palette 1 on another map. Palettes 2–5 belong
to windows, 6 to the wolf and elder (colors 1–9 and 10–15), and 7 to Kael.

OAM slots 0 and 1 hold the walker and guest. Speech consumes 94 more,
leaving 32. A 28×4 sign leaves 14. Pairing the repeated border cells
saves 28 slots. Transparent halves face away from the text rows.
`ClaimFieldOam` rejects excess actors and markers are admitted in pairs.
This prevents memory corruption but a crowded scanline can still drop
sprites. Check 32 sprites and 34 tile columns per line in the emulator.
The scanline test covers its captured scenes only.

## The Song Before Dawn

The story order is in [CANONICAL_path.md](CANONICAL_path.md).

Kael gathers three parts outside town. Bram lights the square and Theron
joins. Lio sends them to the plateau. Lyra joins before combat. Victory
sets WOLF_BEATEN, removing only the wolf. Closing the well conversation
sets VERSE_LYRA and WOLF_DONE, removing the resident Lyra and unlocking
the elder. Mira joins at the well. Return to Lio and choose in his
conversation. Older saves with VERSE_LYRA already set skip the plateau.

## Mode 7 encounters

The field builder records the half-open resident range from `overlay_end` to
`resident_end` before adding boss markers. `CaptureFieldActors` draws that
range back to front, then slot 0 (Kael). Keep dialogue, guest entrances,
toasts and markers outside the resident range.

The capture reads live OBJ tiles 0–95 into $7E:B000–BBFF in VBlank. Keep
all four pieces of each field actor inside that range. The compositor
duplicates the affected terrain cells before writing opaque pixels, so
a shared grass tile elsewhere stays unchanged. The transformed image
uses field CGRAM directly. Hardware OBJ stays off during the swirl.

Mode 7 has 255 usable tile names after the blank tile. Allow nine private
tiles per actor for a 16×16 sprite crossing both cell boundaries. When
adding residents, update the worst-case count in `pack_story_field.py`.
The runtime skips a whole actor if a snapshot runs out of tile names.
The field actor tests compare the visible sprites' 4bpp pixels against
the actual Mode 7 VRAM for both the plateau and the well.

### Town battles

All field battles use `CaptureField`. The map’s `StoryGfx` entry selects its
capture source. Shared terrain retains the water animation path. Town
exteriors and rooms use packed pixels derived from their own 8bpp tiles.
Veyrwood also selects a lit copy of the tilemap after the lantern handoff.

A town capture keeps a two-tile margin around the 33×29 visible cells.
The packer checks each 37×33 window for at most 246 distinct tiles,
reserving nine for Kael. Adjust that reservation if a town gains resident
OBJ actors. Run the Veyrwood swirl test in `tests/battle/campaign.test.mjs`
to compare captured pixels against the town graphics.
