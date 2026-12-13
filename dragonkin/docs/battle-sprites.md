# Battle enemy sprites

## Size convention

Enemy artwork is measured in pixels, but the renderer composes it from 16×16
SNES OBJ entries. Use these authored size classes:

| Class | Canvas | OBJ entries per enemy |
| --- | ---: | ---: |
| Small | 16×16 | 1 |
| Regular | 32×32 | 4 |
| Large | 48×48 | 9 |
| Boss | 64×64 | 16 |

These are project size classes, not fixed dimensions imposed by Final Fantasy.
The SNES enemy galleries show the range: an FFIV Bomb is 32×32, the Sword Rat
is 46×32, and FFVI Atma Weapon is 128×128. FF enemy art has no single standard
size; fit the frame to the creature, then compose large frames from tiles.
[FFIV enemy dimensions](https://www.snesmaps.com/maps/FinalFantasy2/sprites/FinalFantasyIISprites.html),
[FFVI Atma Weapon](https://www.snesmaps.com/maps/FinalFantasy3/sprites/FinalFantasyIIISprites.html).
On SNES, OBSEL selects one size pair for the whole screen and each OAM
entry chooses one of the pair. Pair 0 supplies 8x8 UI objects and
16x16 actor pieces. SNES objects use 4bpp, 8×8 tiles in a 16-tile-wide name grid.
[SNESdev’s sprite reference](https://snes.nesdev.org/wiki/Sprites) documents
the tile grid, object sizes, and OAM limits.

## Formation and limits

`BATTLE_ENEMY_FORMATION` in `tools/pack_story_field.py` is a list of
`(x, y, width, height)` records, with positions relative to the enemy group
anchor. Positions use an 8-pixel grid. Width and height use 16-pixel steps up to 64. The packer expands each
record into 16×16 OBJ pieces; adding roots arranges a group. Keep the combined
formation at or below 16 pieces. That leaves room for four party sprites, the
target marker, and damage text in OAM, while each enemy row stays below the
SNES limit of 32 objects per scanline. The renderer uses 16-tile row strides
for 8×8 character names, and the graphics atlas reserves the full 64×64 area.

The current encounter uses a single 64×64 Briarwolf frame. The packer derives
the opaque artwork bounds from its pixels and positions the downward target
triangle at the visible top center under the marker footprint, leaving a two-pixel gap to the sprite. The
same bounds keep damage numbers beside the wolf instead of over its head. The
enemy stays at its formation anchor; damage triggers one four-frame white flash.
Fight resolves on the first strike pose, 12 frames after windup begins. Before attacking, the wolf
shows palette index 1 (the dark outline) as white and the other opaque pixels as black for four
frames, then restores its colors for four frames. It repeats once before impact.
See [FF6 active monster flash](https://github.com/everything8215/ff6/blob/main/src/btlgfx/gfx_cmd.asm#L1478-L1553). The current battle data still defines one
enemy's HP and target behavior; only the first root is interactive.

The digit graphics are checked at OBJ tile names 96–105 before packing. The
wolf uses 128 names with a 16-name row stride, and the target marker stays in
the unused name 508. These addresses are checked by the asset packer so the
marker and text cannot silently alias the enemy art.

## Placement and transfer

The packer centers the formation around (80, 104) on the enemy side. It caps
the front at x=136 and the bottom at y=152. A solo 64x64 frame starts at
(48, 72). For a staggered group try ((48, 8, 48, 48), (0, 0, 32, 32),
(8, 40, 16, 16)). Each frame has its own atlas cells and marker offsets.
[FF6 uses tile coordinates](https://github.com/everything8215/ff6/blob/main/src/btlgfx/monster_gfx.asm#L139-L142)
and [FF4 stores arrangement coordinates separately](https://github-wiki-see.page/m/GameHackingDotOrg/FF4Hacking/wiki/ROM-Map).

Main code prepares 24 OAM records at $7F0600. VBlank copies 96 bytes by DMA
only after the frame is complete. The marker owns slot 20 and damage owns
21-23. The size table is installed during forced blank.
