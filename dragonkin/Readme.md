### The Last Dragonkin

### Map and tilesheet editor

Run the usual dev server with `npm --prefix web start` from the repository root. Open **Map editor** on the local Dragonkin page, or visit `/dragonkin/map-editor/` on the same port. Saves use Python 3 and the game’s packers.

Choose **Veyrwood town**, **Overworld field**, or **Veyrwood farm and garden**, select artwork in the left pane, then paint on the map. Veyrwood opens on the shared **FF1** atlas in 16×16 mode. Its cells preserve the original terrain and building arrangements. Switch to 8×8 to select individual quarters. Paint, pick, or erase individual 8×8 cells. Editing pixels in an atlas tile updates every placement of its ID. The town JSON stores the FF1 tile grid in drawing order with the Puny stamps. The packer derives building footprints and doors from the placed houses. On the Puny sheet, drag to select a rectangular stamp. **Pick** copies an existing stamp or field tile, including field flips. **Erase** removes the top town stamp or restores field tile zero. Undo and redo operate on whole strokes.

**Save map** runs the map packer checks and writes directly to `assets/veyrwood-town.json`, `assets/puny_example_usage/g1-map.json`, or `assets/veyrwood-farm.json`. A failed check leaves the edited map open for correction. Map dimensions and scripted town landmarks are fixed by the game.

**Edit pixels** opens the selected region of any listed sheet. Alt-click samples a color. **Save sheet** writes the source PNG immediately, independently of map undo. A sheet marked **browse** belongs to another asset set and can be inspected or pixel-edited.

**Build object** opens a layout grid for the selected sheet. Choose its dimensions, pick source tiles, and paint the cells. Empty cells leave the underlying map visible. Name and save the object to add it to that sheet’s object list, then click the map to place a copy. **Edit object** updates the shared definition in `assets/tile-objects.json` and every linked instance.

Veyrwood opens in **Move** mode. Drag a house to move it or Alt/Option-drag to clone it. Each town instance stores a definition ID and position. Undo reverses an entire drag. Veyrwood accepts objects from every sheet and supports picking or erasing a whole placement. The overworld field and farm also open in Move mode and save linked instances over a terrain grid. Farm plot positions drive planting, collision, and growth graphics. Leave a walkable cell beside each bed and keep the entrance clear. The eight-byte farm save area supports up to 32 growing plots.

The map picker includes the story regions, dungeons, and Veyrwood interiors emitted by the ROM build. **Overworld field** is the separate Puny World sample. In **Tile** mode, choose **8×8** or **16×16**, drag across a tilesheet, and choose **Make object from selection**. To capture an arrangement from a map, choose **Select**, drag over tiles from one sheet, then make the object. Name it and save it to the library. **Object** mode places, picks, moves, and clones complete instances.

Story sections and interiors use visual edits saved in `assets/story-map-edits.json`. Their palettes and tilesheets come from the game build. Gameplay collision and warps in these generated sections come from the story generator. Town, farm, and field use their native editable sources.
