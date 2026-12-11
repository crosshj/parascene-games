# Dragonkin Art Sources

## Source Packs
- Keep upstream files unchanged under `dragonkin/assets/`; generated SNES data belongs in `dragonkin/build/`.
- Puny World overworld tileset by Shade: `assets/punyworld-overworld-tileset.png`; CC0, source page: https://opengameart.org/content/16x16-puny-world-tileset
- Puny Dungeon tileset and Tiled samples by Shade: `assets/PUNY_DUNGEON_v1/`; CC0, source page: https://opengameart.org/content/16x16-puny-dungeon-tileset
- Puny Characters by Shade: `assets/Puny-Characters/`; CC0, source page: https://opengameart.org/content/puny-characters
- Kenney Roguelike pack: `assets/Kenney/`; CC0 terms are included in `assets/Kenney/License.txt`.
- Puny World atlas is 432×1040 pixels, arranged as 27×65 cells of 16×16 pixels.
- Puny Dungeon atlas is 416×320 pixels, arranged as 26×20 cells of 16×16 pixels; animation frame groups are described in `PUNY_DUNGEON_v1/Tiled/puny-dungeon-tiles.tsx`.
- Puny Characters sheets contain source-specific animation layouts; use their included sample metadata and do not assume every sheet shares one frame order.

## SNES Conversion Rules
- Convert 16×16 source cells to four 8×8 SNES character tiles; keep logical metatile IDs separate from generated character IDs.
- Use 4bpp planar characters and BGR555 palettes; tile data, palette data, metatile composition, and collision properties are separate outputs.
- Treat alpha below 128 as transparent and opaque pixels as candidates for the scene's color banks; report any source cell that needs color reduction.
- Deduplicate 8×8 character tiles after palette quantization; preserve horizontal/vertical flip flags in metatile references where they reduce duplicates.
- Keep the runtime set to the palettes and characters a scene needs; do not pack the full asset library into VRAM at once.
- Validate per-character color limits, palette-bank count, character count, metatile references, map bounds, and final bank usage during generation/build.
- Keep the originals as the replaceable source of truth; regenerate all derived CHR, palettes, maps, and preview images from the packer.

## Current Field Slice
- `assets/puny_example_usage/g1-map.json` stores a 30Ã—30 map of Puny World atlas cell IDs and horizontal/vertical flips, matched against frame 0 of `g1.gif`.
- `tools/pack_field_assets.py` rebuilds the map from those atlas cells, compositing transparent pixels over the grass base; it does not use Kenney field art.
- The current field uses 8bpp BG1 data, one scene palette, and a 64Ã—64 hardware tilemap; the player moves on a bounded 30Ã—30 map with a center-follow camera clamped at map edges.
- The field currently uses CGRAM colors 0-180; the player uses OBJ palette 7 at $F0-$FF. Keep this range separate or reduce the BG palette before adding more colors.
- The ROM currently embeds this field in bank 3. The 8bpp pack is a functional prototype; later art work can switch to 4bpp/metatiles and tighter scene palettes.
- Review `dragonkin/build/field-preview.png` and `dragonkin/build/field-assets.json` after each build for the composed scene, source atlas, tile counts, palette size, and data budget.
