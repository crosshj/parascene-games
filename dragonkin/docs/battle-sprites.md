# Battle enemy graphics and formations

## Rendering model

Dragonkin renders wild enemies as BG2 tilemaps. Party members, weapons, and transient effects remain hardware sprites. Each enemy frame is a rectangular canvas composed of 8×8 tiles; a row-major occupancy stencil marks nonempty tiles, and a compact reference list points to deduplicated graphics. ROM graphics use 3bpp tiles (24 bytes each) and are converted to 4bpp during upload. A frame can be up to 96×96 pixels, with dimensions divisible by 8, and targets seven visible colors plus transparency.

`assets/enemies.png` is a 384×384, 4×4 atlas of 96×96 cells. The four current entries are deliberately simple text-and-shape placeholders. Their JSON records define atlas bounds, canvas dimensions, and foot anchors. The packer validates frame bounds and dimensions, limits the enemy graphics reserve to 126 tiles, deduplicates tile data, and emits the stencil, references, dimensions, and three palette variants per species. Normal, hit, and attack palettes reuse the same graphics. Hit and attack palette selection runs in VBlank using the existing battle flash timing.

## Enemy identity, formation, encounter

These are separate data layers:

1. Enemy JSON records define identity, battle stats, atlas frame, and anchor.
2. `data/battle-formations.json` defines reusable position layouts and encounter membership. Positions mark the foot-anchor location on an 8px grid, packed with X in the low nibble and Y in the high nibble. The renderer snaps each pixel foot anchor down to its containing tile to derive the canvas origin. The packer checks battlefield bounds and rejects overlap using each enemy's full canvas rectangle.
3. Runtime enemy instances hold HP, target/alive state, and palette effect. They refer to species IDs; tile indices do not represent enemy identity.

The formation schema validates up to three species types and eight total members, so future supported capacities can use the same data model. The current battle core has two enemy state slots, and the active wild encounter pool uses singles and pairs. The pool includes mixed-species pairs as well as single enemies. Layouts are reusable across identities when the member canvas dimensions fit without overlap; entries are authored for combinations the game currently uses rather than generated exhaustively.

## Current size guidelines

Canvas dimensions are multiples of 8 pixels. These are art and formation guidelines inspired by SNES-era JRPGs, not claims about FFIV's exact ROM size table.

| Enemy type | Canvas (pixels) | 8×8 tile positions |
| --- | ---: | ---: |
| Tiny creature | 16×16 | 4 |
| Small creature | 24×24 | 9 |
| Small humanoid | 32×48 | 24 |
| Standard monster | 48×48 | 36 |
| Tall monster | 48×64 | 48 |
| Large beast | 64×48 | 48 |
| Large monster | 64×64 | 64 |
| Giant serpent | 48×96 | 72 |
| Giant dragon | 96×64 | 96 |

Sparse frames store graphics only for occupied tile positions. The 128×128 maximum stencil would take 32 bytes; the current smaller frames use the corresponding compact row-major bit count. Static art is stored once. Palette variants provide battle flashes without authored animation frames.

## Battle background ownership

Battle remains Mode 3: BG1 is the 8bpp backdrop, BG2 contains the 4bpp enemy, menu, and victory-banner tilemaps, and OBJ contains actors and effects. The BG2 map has explicit row ownership so one renderer cannot clear another renderer's content:

| BG2 map rows | Owner | Use |
| --- | --- | --- |
| 0–2 | Victory banner | Reserved during encounters; written after the defeated enemy canvases are cleared |
| 3–19 | Enemy formations | Enemy canvases only; formation validation keeps all canvases in this region |
| 20–27 | Battle menu | Command and party windows |
| 28–31 | Unused | No battle renderer writes here |

VRAM is allocated in words:

| Range | Use |
| --- | --- |
| `$0000–$501F` | BG1 8bpp battle picture characters |
| `$5020–$57FF` | BG2 4bpp enemy characters (transparent tile and up to 125 graphic tiles) |
| `$5800–$5BFF` | BG2 tilemap; rows are partitioned above |
| `$5C00–$5FFF` | BG1 tilemap |
| `$6000–$7FFF` | Existing BG2 menu characters and OBJ graphics |

BG2 character data and the BG2 map have separate allocations. The enemy renderer uploads its blank stencil tile and deduplicated art into `$5020–$57FF`, and writes only active canvas cells in rows 3–19. Dead slots are cleared with the dedicated transparent tile. The menu uses its existing character data and owns rows 20–27. The victory banner owns rows 0–2 after enemies are cleared. Enemy palettes use BG palette rows 6 and 7 during the battlefield; HDMA channel 7 restores menu palettes 6 and 7 during scanlines 160–191 (after row 19 and before menu rows 26–27) so the menu keeps its full 8-row gradient (palettes 0–7) and glyph colors. Artwork is not scaled to a shared box; the frame canvas and formation position determine its occupied screen area.

## Reference

The local [FFIV enemy gallery](reference/SNES%20-%20Final%20Fantasy%20IV%20-%20Enemies%20%26%20Bosses%20-%20Enemies.png) is a visual catalogue, not the game's packed graphics atlas. SNES background tilemaps select character tiles by index, while BG tile data is stored separately in VRAM. See [SNESdev tiles](https://snes.nesdev.org/wiki/Tiles) and [SNESdev PPU registers](https://snes.nesdev.org/wiki/PPU_registers).
