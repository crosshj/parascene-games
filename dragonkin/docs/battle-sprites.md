# Battle enemy graphics and formations

## Rendering model

Dragonkin renders all battle enemies (both wild and scripted encounters) as BG2 tilemaps. There is no OBJ enemy renderer; party members, weapons, target markers, and transient effects remain hardware sprites. Each enemy frame is a rectangular canvas composed of 8×8 tiles; a row-major occupancy stencil marks nonempty tiles, and a compact reference list points to per-species deduplicated graphics. ROM graphics use 3bpp tiles (24 bytes each) and are converted to 4bpp during upload. A frame can be up to 96×96 pixels, with dimensions divisible by 8, and targets seven visible colors plus transparency.

`assets/enemies.png` is a 384×384, 4×4 atlas of 96×96 cells. Each enemy's JSON record defines atlas bounds, canvas dimensions, and foot anchor. Following Final Fantasy IV/V, an encounter may include at most **3 distinct enemy types** (`BATTLE_MAX_ENEMY_TYPES = 3`). `UploadWood` loads only the active encounter's distinct types (each uploaded once even when multiple instances appear) into the 126-tile VRAM reserve, plus one blank stencil tile. The packer validates frame bounds, dimensions, and the 3-type / 126-tile-per-encounter limit (rather than fitting the entire atlas into VRAM at once), deduplicates each species' tile data, and emits the stencil, local references, dimensions, and three palette variants per species. Normal, hit, and attack palettes reuse the same graphics. Hit and attack palette selection runs in VBlank using the existing battle flash timing.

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

BG2 character data and the BG2 map have separate allocations. At battle boot (after `WoodInit` selects the encounter), `UploadWood` uploads the blank stencil tile and only the active encounter's distinct enemy types (up to 3) into `$5020–$57FF`, recording each loaded type's species ID and BG2 tile-index base in RAM (`wood_type_species`, `wood_type_base`). The renderer writes only active canvas cells in rows 3–19. Dead slots are cleared with the dedicated transparent tile. The menu uses its existing character data and owns rows 20–27. The victory banner owns rows 0–2 after enemies are cleared. The current 2-slot runtime core assigns per-slot enemy palettes to BG palette rows 6 and 7 during the battlefield (expanding to 3 distinct palettes awaits expanding the active enemy slot count); HDMA channel 7 restores menu palettes 6 and 7 during scanlines 160–191 (after row 19 and before menu rows 26–27) so the menu keeps its full 8-row gradient (palettes 0–7) and glyph colors. Artwork is not scaled to a shared box; the frame canvas and formation position determine its occupied screen area.

## Final Fantasy SNES patterns used in Dragonkin

Several core choices in this pipeline come directly from **Final Fantasy IV, V, and VI** on SNES. The table below captures each pattern (including the `FFIV`/`FFV`/`FFVI` notes from design discussions) alongside how Dragonkin implements it today.

| Pattern | Source | Why it helps | How Dragonkin implements it |
| --- | --- | --- | --- |
| **BG tilemap enemies (not OBJ)** | FFIV–FFVI | Bypasses hardware sprite size limits, the 128-object cap, and the 32-sprite / 34-tile-per-scanline limits. Keeps OBJ free for party, weapons, and effects. | Renders **all** enemies (wild and scripted) on **BG2** (FFIV uses BG1; Dragonkin reserves Mode 3 BG1 for the 8bpp backdrop). OBJ holds party members, target marker, damage digits, and effects. |
| **3bpp bit depth for enemies** | FFIV–FFVI | 3bpp stores 24 bytes per 8×8 tile instead of 32 bytes for 4bpp — a **25% ROM savings** — giving 7 visible colors plus transparency. | `tools/pack_battle.py` (`encode_3bpp`) packs `WoodChr.bin` at 3bpp (≤7 visible colors + alpha 0). `WoodUploadTiles` (`src/woodland.asm`) expands tiles to 4bpp into VRAM by writing planes 0–1 and zero-filling plane 3 (`stz $2119`). |
| **Bitmask stencil (sparse tiles)** | FFV–FFVI | Avoids storing empty 8×8 tiles in large or irregular silhouettes. A 128×128 canvas (256 tiles) needs only **32 bytes** for its mask. | `pack_battle.py` emits compact row-major, LSB-first occupancy bitmasks (`WoodMasks.bin`) and 1-byte per-species local tile references (`WoodRefs.bin`, one per set bit). `WoodBgDraw` writes the blank stencil tile (`$5020` / `$0102`) for `0` bits and dead slots, consuming `WoodRefs` only on `1` bits. |
| **Variable 8×8-tile dimensions** | FFIV | Avoids wasting pixels or restricting art to power-of-two boxes while keeping tile addressing uniform. | Any width/height divisible by 8 up to `96×96` inside each cell of `assets/enemies.png`, stored per species in `data/enemies/*.json` with a `foot_anchor` snapped down to its 8×8 tile. |
| **Static art & tile reuse** | FFIV–FFVI | Eliminates costly animation frames for every monster; duplicate enemies and palette variants share the same tiles. | One static frame per species in ROM. Duplicate instances share the same uploaded VRAM tiles. Three 16-color palettes per species (`WoodPal.bin`) drive normal, hit flash, and attack flash in VBlank (index 1 flashes white on attack). |
| **3-layer separation & stored formations** | FFIV | Decouples monster identity from screen layout so layouts can be reused across encounters with compatible sizes and counts (FFIV used **146** layouts across **512** encounters) instead of placing enemies ad hoc or exhaustively. | `data/battle-formations.json` separates enemy definitions, reusable `layouts`, and `encounters`. Each layout packs up to **8** positions into **8 bytes** (one byte per slot: 4-bit X in the low nibble, 4-bit Y in the high nibble on an 8px grid) in `FormationLayoutPositions`. `pack_rules.py` validates bounds and rejects canvas overlap at build time. |
| **Max 3 distinct enemy types per encounter** | FFIV | Caps distinct enemy dimensions and active VRAM graphics for any single battle to 3 species (across up to 8 total monsters). | Enforced by `BATTLE_MAX_ENEMY_TYPES = 3` (`FormationEncounterTypes`, 3 bytes/encounter, 0-padded). `UploadWood` loads only the active encounter's 1–3 distinct types into VRAM `$5020–$57FF` (validated per encounter to fit `1 + sum(unique_tiles) <= 126`). |

### Dragonkin-specific additions & current runtime gaps

- **Per-species tile deduplication:** Beyond skipping empty tiles via the stencil, `pack_battle.py` deduplicates identical non-empty 8×8 tiles within each species and stores `WoodChr` in a `superfree` 32 KB bank with 16-bit byte offsets (`WoodSpeciesChrOffset`).
- **HDMA menu palette split:** Because Dragonkin shares BG2 between enemies and the 8-row blue menu gradient, HDMA channel 7 restores BG palettes 6–7 on scanlines 160–191 so enemies can reuse those two palettes on rows 3–19 without banding rows 26–27.
- **Current 2-slot runtime core:** The data schema, packer, and `UploadWood` already support up to 3 distinct types and 8 total positions per encounter, while the current combat runtime owns **2** active enemy slots and **2** enemy BG palettes (rows 6–7). Expanding to 3+ simultaneous enemies will require expanding those runtime slots and palette assignment.
- **Not yet implemented from notes:** Recolor/species palette-swap variants sharing a single sprite frame, and BG2 death-dissolve animation (dead slots currently clear directly to the transparent tile).

## Reference

The local [FFIV enemy gallery](reference/SNES%20-%20Final%20Fantasy%20IV%20-%20Enemies%20%26%20Bosses%20-%20Enemies.png) is a visual catalogue, not the game's packed graphics atlas. SNES background tilemaps select character tiles by index, while BG tile data is stored separately in VRAM. See [SNESdev tiles](https://snes.nesdev.org/wiki/Tiles) and [SNESdev PPU registers](https://snes.nesdev.org/wiki/PPU_registers).
