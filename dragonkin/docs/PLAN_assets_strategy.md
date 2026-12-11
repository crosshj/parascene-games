## SNES RPG Asset Integration and Development Plan

The free RPG assets have already been downloaded. Focus on integrating them into the existing native 65816 assembly project using WLA-DX and CMake/Ninja.

### 1. Asset integration

- Inspect the downloaded assets and existing asset packers.
- Categorize assets into overworld, towns, interiors, forests, dungeons, castles, caves, characters, enemies, items and effects.
- Verify licensing and preserve original source assets.
- Convert graphics into native SNES 4bpp tiles and BGR555 palettes.
- Use 16×16 logical metatiles composed of four 8×8 hardware tiles.
- Implement tile deduplication, palette assignment and flip optimization.
- Organize graphics into environment-specific banks.
- Generate metatile definitions, collision metadata, sprite animation tables and assembly-compatible binary data.
- Automate conversion through the existing CMake/Ninja build pipeline.
- Validate palette limits, VRAM allocations and ROM bank constraints.

### 2. Establish a playable test environment

Create a representative RPG test map using the available assets, including:

- Terrain and terrain transitions
- Buildings and interiors
- Trees, vegetation and environmental objects
- Water and bridges
- Player character and NPCs
- Doors, treasure chests and interactive objects
- Collision boundaries and map transitions

Use this environment to validate rendering, scrolling, animation and asset loading.

### 3. Gameplay development priorities

Implement incrementally in the following order:

1. Metatile renderer
2. Smooth multidirectional scrolling
3. Player movement and sprite animation
4. Collision and terrain properties
5. Map transitions and warps
6. NPC interaction
7. Dialogue and text rendering
8. Event scripting
9. Inventory and equipment
10. Battle system
11. Shops and quests
12. SRAM save/load
13. Environmental animations
14. TAD music and sound integration

### 4. Architectural requirements

- Preserve the existing native 65816, WLA-DX, CMake/Ninja and TAD architecture.
- Reuse existing working systems rather than unnecessarily rewriting them.
- Keep gameplay IDs independent of graphics IDs.
- Make assets replaceable without modifying gameplay logic, maps or event scripts.
- Load graphics banks as needed instead of attempting to fit the entire asset library into VRAM.
- Maintain compatibility with actual SNES hardware.
- Test incremental changes and keep the ROM buildable throughout development.

Inspect the repository before adopting any proposed memory layouts or data formats. Adapt the implementation to existing systems and hardware constraints.

**The primary objective is to build a functional RPG using the assets already available. Avoid unnecessary asset creation, engine rewrites and overengineering. Prioritize practical implementation and playable progress.**
